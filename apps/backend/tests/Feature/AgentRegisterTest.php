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
        // Contrôler le titulaire sans renvoyer la plaque.
        $this->postJson($root.'controls/permit', ['license' => $pair['license']])->assertOk()->assertJsonPath('data.identity.firstname', 'Ana')->assertJsonMissingPath('data.plate');
        // Refuser un permis inconnu.
        $this->postJson($root.'controls/permit', ['license' => 'CD9999999999'])->assertNotFound();
        // Vérifier le propriétaire tiers et les documents.
        $this->postJson($root.'controls', ['license' => 'CD0000000002', 'plate' => '0002 ZZ 01'])->assertOk()->assertJsonPath('data.profile.vehicle.relationship', 'Conducteur autorisé')->assertJsonCount(4, 'data.profile.vehicle.documents');
        // Refuser le mélange de deux dossiers.
        $this->postJson($root.'controls', ['plate' => '0002 ZZ 01'] + $pair)->assertNotFound();
        // Vérifier que le dossier est vierge.
        $this->postJson($root.'controls', $pair)->assertOk()->assertJsonPath('data.previous', 0);
        // Renseigner le lieu.
        $location = 'Gombe · Carrefour du 30 Juin · avenue de la Libération';
        // Interdire la modification du poste depuis le mobile.
        $this->postJson($root.'fines', $pair + ['location' => 'Autre lieu', 'codes' => ['INF-001']], ['Idempotency-Key' => (string) Str::uuid()])->assertConflict();
        // Reprendre le poste réel de cette recette.
        $body = $pair + ['location' => $location];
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
        $this->getJson($root.'fines/'.$id)->assertOk()->assertJsonPath('data.total', 90000)->assertJsonPath('data.location', $location)->assertJsonCount(2, 'data.items');
        // Distinguer un avis et ses deux lignes dans le bilan.
        $this->postJson($root.'controls', $pair)->assertOk()->assertJsonPath('data.previous', 1)->assertJsonPath('data.offenses_year', 2)->assertJsonPath('data.due', 90000)->assertJsonPath('data.unpaid', 1)->assertJsonCount(2, 'data.history.0.items');
        // Changer de poste sans réécrire le ticket existant.
        $this->assertSame(0, Artisan::call('nzila:poste', ['matricule' => $agent['matricule'], 'lieu' => 'Limete', 'precision' => 'Septième rue']));
        // Montrer le nouveau poste au prochain contrôle.
        $this->postJson($root.'controls', $pair)->assertOk()->assertJsonPath('data.assignment.place', 'Limete')->assertJsonPath('data.assignment.detail', 'Septième rue');
        // Refuser une nouvelle émission avec le lieu précédent.
        $this->withHeader('Idempotency-Key', (string) Str::uuid())->postJson($root.'fines', $body)->assertConflict();
        // Conserver le lieu du premier avis à la réimpression.
        $this->getJson($root.'fines/'.$id)->assertOk()->assertJsonPath('data.location', $location);
        // Contrôler le nombre final d’avis.
        $this->assertDatabaseCount('demo_fines', 1);
    }
}
