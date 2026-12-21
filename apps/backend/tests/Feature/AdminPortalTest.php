<?php

namespace Tests\Feature; // Vérifications du portail.

use Illuminate\Foundation\Testing\DatabaseTransactions; // Isoler le registre.
use Illuminate\Support\Facades\Artisan; // Utiliser la console locale.
use Tests\TestCase; // Monter les routes Laravel.

// Tester le portail sur une unité neuve.
final class AdminPortalTest extends TestCase
{
    // Annuler chaque opération de recette après exécution.
    use DatabaseTransactions;

    // Exiger le second facteur et limiter les agrégats à l’unité.
    public function test_admin_session_and_summary(): void
    {
        // Fermer la vue hors recette.
        config(['nzila.demo' => false]);
        // Refuser toute tentative d’accès hors du mode de test.
        $this->get('/admin')->assertNotFound();
        // Activer la recette.
        config(['nzila.demo' => true]);
        // Initialiser une seule unité.
        $this->assertSame(0, Artisan::call('nzila:exercise', ['--agent-test' => true]));
        // Ne pas modifier les terminaux.
        $this->assertSame(1, Artisan::call('nzila:admin-reset', ['role' => 'agent']));
        // Sélectionner le superviseur du même registre.
        $this->assertSame(0, Artisan::call('nzila:admin-reset', ['role' => 'supervisor']));
        // Capturer les preuves sans les consigner.
        $account = json_decode(Artisan::output(), true, flags: JSON_THROW_ON_ERROR);
        // Définir le périmètre des routes.
        $root = '/api/v1/demo/exercise/';
        // Refuser la connexion incomplète.
        $this->postJson($root.'session', $account)->assertUnprocessable();
        // Générer le second facteur.
        $this->assertSame(0, Artisan::call('nzila:otp', ['email' => $account['email']]));
        // Obtenir le jeton.
        $token = $this->postJson($root.'session', $account + ['otp' => trim(Artisan::output())])->assertOk()->json('data.token');
        // Vérifier le graphique même sans avis.
        $this->withToken($token)->getJson($root.'summary')->assertOk()->assertJsonCount(7, 'data.activity')->assertJsonPath('data.count', 0);
        // Refuser le journal au superviseur.
        $this->getJson($root.'audit')->assertForbidden();
    }
}
