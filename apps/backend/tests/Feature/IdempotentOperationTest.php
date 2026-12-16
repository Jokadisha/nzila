<?php

namespace Tests\Feature; // Regroupement des classes du module Feature.

use App\Models\User; // Compte Laravel propriétaire des jetons Sanctum.
use App\Support\IdempotentOperation; // Exécution unique d’une écriture PostgreSQL malgré les reprises réseau.
use Illuminate\Foundation\Testing\DatabaseTransactions; // Annulation des écritures à la fin de chaque test.
use Illuminate\Support\Facades\Context; // Métadonnées partagées avec les journaux.
use Illuminate\Support\Str; // Utilitaires de génération et de validation des chaînes.
use RuntimeException; // Simulation d’une erreur pendant le traitement.
use Symfony\Component\HttpKernel\Exception\ConflictHttpException; // Refus HTTP 409 des reprises incompatibles.
use Tests\TestCase; // Socle qui démarre Laravel pour les tests NZILA.

// Tests des opérations rejouables sur PostgreSQL.
final class IdempotentOperationTest extends TestCase
{
    use DatabaseTransactions; // Isoler les écritures de chaque scénario.

    // Vérifier le résultat après une nouvelle tentative.
    public function test_retry_returns_original_reference_without_repeating_write(): void
    {
        // Créer le compte propriétaire.
        $actor = User::factory()->create();
        // Instancier le service transactionnel.
        $service = new IdempotentOperation;
        // Générer la clé client.
        $key = (string) Str::uuid();
        // Fixer la référence de la requête initiale.
        Context::add('request_id', $request = (string) Str::uuid());
        // Enregistrer la référence dans une écriture témoin.
        $first = $service->run($actor->id, 'test.save', $key, 'a', fn ($id) => $actor->update(['name' => $id]));
        // Changer de requête pour simuler une reprise réseau.
        Context::add('request_id', (string) Str::uuid());
        // Modifier la casse de la clé et interdire une seconde écriture.
        $second = $service->run($actor->id, 'test.save', strtoupper($key), 'a', fn () => self::fail());
        // Comparer les deux références.
        $this->assertSame($first, $second);
        // Vérifier l’effet initial en base.
        $this->assertSame($first, $actor->refresh()->name);
        // Conserver la première trace malgré la reprise.
        $this->assertDatabaseHas('operation_receipts', ['reference' => $first, 'request_id' => $request]);
    }

    // Détecter un changement de données.
    public function test_changed_payload_conflicts(): void
    {
        // Créer le compte de test.
        $actor = User::factory()->create();
        // Partager la clé entre deux contenus.
        $key = (string) Str::uuid();
        // Préparer le service.
        $service = new IdempotentOperation;
        // Enregistrer le premier contenu.
        $service->run($actor->id, 'test.save', $key, 'a', fn () => null);
        // Exiger un conflit HTTP.
        $this->expectException(ConflictHttpException::class);
        // Changer le contenu sans changer la clé.
        $service->run($actor->id, 'test.save', $key, 'b', fn () => self::fail());
    }

    // Séparer les opérations de comptes distincts.
    public function test_key_is_scoped_to_actor_and_operation(): void
    {
        // Créer le premier utilisateur.
        $actor = User::factory()->create();
        // Créer un second utilisateur indépendant.
        $other = User::factory()->create();
        // Utiliser une clé commune.
        $key = (string) Str::uuid();
        // Préparer le service.
        $service = new IdempotentOperation;
        // Collecter les résultats.
        $ids = [];
        // Faire varier le compte puis le type d’action.
        foreach ([[$actor, 'test.save'], [$other, 'test.save'], [$actor, 'test.cancel']] as [$user, $action]) {
            // Enregistrer chaque référence obtenue.
            $ids[] = $service->run($user->id, $action, $key, 'a', fn () => null);
        }
        // Exiger trois opérations indépendantes.
        $this->assertCount(3, array_unique($ids));
    }

    // Tester l’annulation et la récupération après erreur.
    public function test_failure_rolls_back_receipt_and_write_and_allows_retry(): void
    {
        // Préparer le compte à modifier.
        $actor = User::factory()->create();
        // Conserver son état initial.
        $name = $actor->name;
        // Fixer la clé à réessayer.
        $key = (string) Str::uuid();
        // Préparer le service.
        $service = new IdempotentOperation;
        // Déclencher une erreur contrôlée.
        try {
            // Ouvrir l’écriture transactionnelle.
            $service->run($actor->id, 'test.save', $key, 'a', function () use ($actor) {
                // Modifier temporairement le compte.
                $actor->update(['name' => 'temporary']);
                // Provoquer l’annulation après modification.
                throw new RuntimeException('rollback');
            });
            // Échouer si le traitement continue.
            self::fail();
        } catch (RuntimeException $e) {
            // Intercepter l’erreur attendue.
            // Vérifier la cause de l’annulation.
            $this->assertSame('rollback', $e->getMessage());
        }
        // Relire le compte pour confirmer le retour à l’état initial.
        $this->assertSame($name, $actor->refresh()->name);
        // Vérifier que la clé n’est plus réservée.
        $this->assertDatabaseMissing('operation_receipts', ['actor_id' => $actor->id]);
        // Confirmer que la reprise peut réussir.
        $this->assertTrue(Str::isUuid($service->run($actor->id, 'test.save', $key, 'a', fn () => null)));
    }
}
