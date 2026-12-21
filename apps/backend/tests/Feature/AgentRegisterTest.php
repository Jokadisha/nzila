<?php

namespace Tests\Feature; // Recette du registre terrain.

use Illuminate\Foundation\Testing\DatabaseTransactions; // Isoler les écritures.
use Illuminate\Support\Facades\Artisan; // Provisionner les identités.
use Illuminate\Support\Str; // Produire des clés uniques.
use Tests\TestCase; // Charger le serveur Laravel.

// Vérifier les appels du téléphone avec PostgreSQL.
final class AgentRegisterTest extends TestCase
{
    // Annuler les écritures après vérification.
    use DatabaseTransactions;

    // Traverser authentification, contrôle et émission.
    public function test_agent_register(): void
    {
        // Activer le registre isolé.
        config(['nzila.demo' => true]);
        // Créer les comptes de test.
        $this->assertSame(0, Artisan::call('nzila:exercise', ['--agent-test' => true]));
        // Lire uniquement les paramètres de connexion agent.
        $agent = json_decode(Artisan::output(), true, flags: JSON_THROW_ON_ERROR)['accounts']['agent'];
        // Vérifier le nombre de dossiers.
        $this->assertDatabaseCount('demo_drivers', 10);
        // Authentifier le terminal individuel.
        $this->withHeader('X-Demo-POS', $agent['pos']);
        // Obtenir un jeton pour le registre.
        $token = $this->postJson('/api/v1/demo/agent/session', array_diff_key($agent, ['pos' => true]))->assertOk()->json('token');
        // Présenter ce jeton à chaque appel.
        $this->withToken($token);
        // Désigner la base des routes agent.
        $root = '/api/v1/demo/exercise/';
        // Vérifier le barème complet.
        $this->getJson($root.'offenses')->assertOk()->assertJsonCount(7, 'data.items');
        // Sélectionner un dossier connu.
        $pair = ['license' => 'CD0000000001', 'plate' => '0001 ZZ 01'];
        // Refuser le mélange de deux dossiers.
        $this->postJson($root.'controls', ['plate' => '0002 ZZ 01'] + $pair)->assertNotFound();
        // Vérifier que le dossier est vierge.
        $this->postJson($root.'controls', $pair)->assertOk()->assertJsonPath('data.previous', 0);
        // Renseigner le lieu.
        $body = $pair + ['location' => 'Gombe'];
        // Interdire un panier comportant une ligne soumise à validation.
        $this->postJson($root.'fines', $body + ['codes' => ['INF-001', 'INF-003']], ['Idempotency-Key' => (string) Str::uuid()])->assertForbidden();
        // Ne rien émettre en cas de refus.
        $this->assertDatabaseCount('demo_fines', 0);
        // Sélectionner deux infractions autorisées.
        $body['codes'] = ['INF-001', 'INF-002'];
        // Préparer une reprise réseau.
        $this->withHeader('Idempotency-Key', (string) Str::uuid());
        // Émettre et récupérer la référence.
        $id = $this->postJson($root.'fines', $body)->assertOk()->json('data.reference');
        // Retenter sans nouvel avis.
        $this->postJson($root.'fines', $body)->assertOk()->assertJsonPath('data.reference', $id);
        // Vérifier le reçu figé et le total.
        $this->getJson($root.'fines/'.$id)->assertOk()->assertJsonPath('data.total', 90000)->assertJsonPath('data.location', 'Gombe')->assertJsonCount(2, 'data.items');
        // Contrôler le nombre final d’avis.
        $this->assertDatabaseCount('demo_fines', 1);
    }
}
