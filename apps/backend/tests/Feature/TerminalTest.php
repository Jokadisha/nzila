<?php

namespace Tests\Feature; // Tester le parcours des deux interfaces.

use Illuminate\Foundation\Testing\DatabaseTransactions; // Isoler la recette.
use Illuminate\Support\Facades\Artisan; // Générer les comptes fictifs.
use Illuminate\Support\Facades\Auth; // Réinitialiser les gardes entre utilisateurs.
use Tests\TestCase; // Démarrer Laravel.

// Faire traverser au certificat les routes du véritable client.
final class TerminalTest extends TestCase
{
    // Ne jamais conserver les identifiants de recette.
    use DatabaseTransactions;

    // Distinguer les requêtes du portail de celles du téléphone.
    public function test_activation_and_revocation(): void
    {
        // Activer exclusivement le bac à sable.
        config(['nzila.demo' => true]);
        // Initialiser le registre agent.
        Artisan::call('nzila:exercise', ['--agent-test' => true]);
        // Isoler les preuves du téléphone.
        $agent = json_decode(Artisan::output(), true, flags: JSON_THROW_ON_ERROR)['accounts']['agent'];
        // Générer un nouveau secret du superviseur.
        Artisan::call('nzila:admin-reset', ['role' => 'supervisor']);
        // Lire les identifiants dans le processus.
        $admin = json_decode(Artisan::output(), true, flags: JSON_THROW_ON_ERROR);
        // Produire le code MFA.
        Artisan::call('nzila:otp', ['email' => $admin['email']]);
        // Identifier les deux contrats.
        $base = '/api/v1/demo/exercise/';
        // Définir la route du téléphone.
        $login = '/api/v1/demo/agent/session';
        // Authentifier le superviseur.
        $token = $this->postJson($base.'session', $admin + ['otp' => trim(Artisan::output())])->assertOk()->json('data.token');
        // Filtrer la liste.
        $this->withToken($token)->getJson($base.'terminals')->assertOk()->assertJsonPath('data.items.0.matricule', $agent['matricule']);
        // Obtenir une seule invitation.
        $target = ['matricule' => $agent['matricule']];
        // Ne pas conserver le code dans une fixture.
        $code = $this->postJson($base.'terminals', $target + ['action' => 'pair'])->assertOk()->json('data.code');
        // Simuler le port interne renseigné par Nginx.
        $this->withServerVariables(['NZILA_LISTENER' => '8081'])->withHeader('X-Demo-POS', $agent['pos']);
        // Séparer le secret POS du JSON.
        $body = $target + ['password' => $agent['password']];
        // Refuser un appareil sans certificat même avec le bon code.
        $this->postJson($login, $body + ['activation' => $code])->assertForbidden();
        // Simuler l’empreinte transportée par FastCGI.
        $this->withServerVariables(['NZILA_LISTENER' => '8081', 'NZILA_CERT' => str_repeat('a', 64)]);
        // Activer la session et effacer le code.
        $mobile = $this->postJson($login, $body + ['activation' => $code])->assertOk()->json('token');
        // Refuser de consommer une seconde fois la même invitation.
        $this->postJson($login, $body + ['activation' => $code])->assertForbidden();
        // Purger l’identité du superviseur.
        Auth::forgetGuards();
        // Accepter le terminal inscrit.
        $this->withToken($mobile)->getJson($base.'offenses')->assertOk();
        // Refuser la gestion à l’agent.
        $this->getJson($base.'terminals')->assertForbidden();
        // Refuser la substitution du terminal même avec un jeton valide.
        $this->withServerVariables(['NZILA_LISTENER' => '8081', 'NZILA_CERT' => str_repeat('b', 64)])->getJson($base.'offenses')->assertForbidden();
        // Retrouver la console de gestion.
        Auth::forgetGuards();
        // Révoquer la liaison et les jetons.
        $this->withServerVariables(['NZILA_LISTENER' => '8080'])->withToken($token)->postJson($base.'terminals', $target + ['action' => 'revoke'])->assertOk();
        // Interdire l’ancien téléphone.
        Auth::forgetGuards();
        // Vérifier la suppression réelle du jeton.
        $this->withToken($mobile)->getJson($base.'offenses')->assertUnauthorized();
    }
}
