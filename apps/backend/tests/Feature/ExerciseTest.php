<?php

namespace Tests\Feature; // Recette des accès de démonstration.

use Illuminate\Foundation\Testing\DatabaseTransactions; // Annuler les données fictives en fin de test.
use Illuminate\Support\Facades\Artisan; // Appeler la vraie console de provisionnement.
use Illuminate\Support\Facades\Auth; // Isoler les requêtes successives.
use Illuminate\Support\Facades\DB; // Simuler une suspension par l’institution.
use Tests\TestCase; // Charger Laravel et les routes.

// Vérifier le second facteur, la durée de vie et les refus.
final class ExerciseTest extends TestCase
{
    // Garder les identités dans la transaction de test.
    use DatabaseTransactions;

    // Préfixe commun à toutes les vérifications.
    private const ROOT = '/api/v1/demo/exercise/';

    /** @return array<string,string> */
    private function account(string $role): array
    {
        // Activer seulement pendant le test.
        config(['nzila.demo' => true]);
        // Créer les comptes via le chemin réel.
        $this->assertSame(0, Artisan::call('nzila:exercise'));
        // Sélectionner une identité et ignorer les autres.
        $account = json_decode(Artisan::output(), true, flags: JSON_THROW_ON_ERROR)['accounts'][$role];
        // Demander le second facteur par un canal indépendant.
        $this->assertSame(0, Artisan::call('nzila:otp', ['email' => $account['email']]));

        // Garder le code en mémoire seulement.
        return $account + ['otp' => trim(Artisan::output())];
    }

    // Empêcher une activation accidentelle dans l’environnement de production.
    public function test_production_blocks_commands_and_http(): void
    {
        // Tenter une activation invalide.
        config(['nzila.demo' => true]);
        // Reproduire la configuration de déploiement.
        $this->app['env'] = 'production';
        // Vérifier les deux chemins de connexion.
        $this->postJson(self::ROOT.'session')->assertNotFound();
        // Fermer aussi les routes protégées avant authentification.
        $this->getJson(self::ROOT.'audit')->assertNotFound();
        // Refuser le chargement des données fictives.
        $this->assertSame(1, Artisan::call('nzila:exercise'));
        // Refuser le canal local de confirmation.
        $this->assertSame(1, Artisan::call('nzila:simulate-payment', ['id' => 'invalid']));
    }

    // Une administration exige les deux preuves à chaque nouvelle session.
    public function test_two_factors_replay_and_suspension(): void
    {
        // Obtenir une identité restreinte aux comptes et au journal.
        $data = $this->account('super_admin');
        // Un code seul ne suffit pas.
        $this->postJson(self::ROOT.'session', array_diff_key($data, ['password' => 1]))->assertUnauthorized();
        // Un mot de passe seul ne suffit pas.
        $this->postJson(self::ROOT.'session', array_diff_key($data, ['otp' => 1]))->assertUnprocessable();
        // Accepter le couple valide.
        $token = $this->postJson(self::ROOT.'session', $data)->assertOk()->json('data.token');
        // Refuser la réutilisation du même code.
        $this->postJson(self::ROOT.'session', $data)->assertUnauthorized();
        // Le profil privilégié ne doit pas consulter les dossiers des usagers.
        $this->withToken($token)->getJson(self::ROOT.'fines')->assertForbidden();
        // Relire le compte à la requête suivante.
        Auth::forgetGuards();
        // Révoquer l’accès fonctionnel pendant la session.
        DB::table('demo_members')->where('role', 'super_admin')->update(['active' => false]);
        // Vérifier le refus malgré le jeton valide.
        $this->withToken($token)->getJson(self::ROOT.'audit')->assertForbidden();
    }

    // Vérifier les échéances du canal local et de la session.
    public function test_expired_code_and_token(): void
    {
        // Préparer un code de citoyen sans mot de passe.
        $data = $this->account('citizen');
        // Dépasser la durée de validité du code.
        $this->travel(4)->minutes();
        // Interdire la connexion tardive.
        $this->postJson(self::ROOT.'session', $data)->assertUnauthorized();
        // Émettre un code neuf.
        Artisan::call('nzila:otp', ['email' => $data['email']]);
        // Utiliser le dernier code délivré.
        $data['otp'] = trim(Artisan::output());
        // Ouvrir une session limitée à ce compte.
        $token = $this->postJson(self::ROOT.'session', $data)->assertOk()->json('data.token');
        // Dépasser la durée de la session.
        $this->travel(31)->minutes();
        // Interdire la lecture après expiration.
        $this->withToken($token)->getJson(self::ROOT.'profile')->assertUnauthorized();
    }
}
