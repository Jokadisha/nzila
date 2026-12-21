<?php

namespace Tests\Feature; // Regroupement des classes du module Feature.

use App\Models\DemoAgent; // Profil Eloquent lié à un unique compte et un unique POS simulé.
use Illuminate\Foundation\Testing\DatabaseTransactions; // Annulation des écritures à la fin de chaque test.
use Illuminate\Support\Facades\Artisan; // Accès aux commandes Laravel.
use Illuminate\Support\Facades\Auth; // Gestion de l’identité authentifiée.
use Tests\TestCase; // Socle qui démarre Laravel pour les tests NZILA.

// Parcours HTTP du couple agent et terminal simulé.
final class DemoSessionTest extends TestCase
{
    use DatabaseTransactions; // Isoler les écritures de chaque scénario.

    // Partager le chemin de session entre les scénarios.
    private const URL = '/api/v1/demo/agent/session';

    // Créer les données du scénario via Artisan.
    private function provision(): array
    {
        // Activer le simulateur uniquement pour ce test.
        config(['nzila.demo' => true]);
        // Exécuter la vraie commande de provisionnement.
        $this->assertSame(0, Artisan::call('nzila:demo-agent'));

        // Lire les identifiants générés sans les afficher.
        return json_decode(Artisan::output(), true, flags: JSON_THROW_ON_ERROR);
    }

    // Ouvrir une session et extraire le jeton.
    private function login(array $account): string
    {
        // Séparer le secret du terminal du corps JSON.
        return $this->postJson(self::URL, array_diff_key($account, ['pos' => true]), ['X-Demo-POS' => $account['pos']])
            // Vérifier le contrat avant de récupérer le jeton.
            ->assertOk()->assertJsonPath('demo', true)->assertJsonStructure(['expires_at', 'token'])->json('token');
    }

    // Simuler une nouvelle requête du POS.
    private function headers(string $token, string $pos): array
    {
        // Éviter de réutiliser l’identité en mémoire du test précédent.
        Auth::forgetGuards();

        // Présenter les deux preuves exigées par le serveur.
        return ['Authorization' => 'Bearer '.$token, 'X-Demo-POS' => $pos];
    }

    // Vérifier la rotation sur une unité contenant déjà dix dossiers.
    public function test_short_credentials_keep_the_same_agent(): void
    {
        // Ouvrir la recette isolée.
        config(['nzila.demo' => true]);
        // Provisionner le registre mobile.
        $this->assertSame(0, Artisan::call('nzila:exercise', ['--agent-test' => true]));
        // Lire le profil agent et un profil administratif.
        $accounts = json_decode(Artisan::output(), true, flags: JSON_THROW_ON_ERROR)['accounts'];
        // Ne jamais raccourcir les mots de passe administratifs.
        $this->assertSame(32, strlen($accounts['supervisor']['password']));
        // Sélectionner le terminal initial.
        $old = $accounts['agent'];
        // Vérifier la génération initiale.
        $this->assertSame(10, strlen($old['password']));
        // Vérifier aussi la clé POS.
        $this->assertSame(10, strlen($old['pos']));
        // Créer une session avant la rotation.
        $token = $this->login($old);
        // Renouveler seulement ce compte.
        $this->assertSame(0, Artisan::call('nzila:agent-reset', ['matricule' => $old['matricule']]));
        // Récupérer les nouvelles preuves.
        $new = json_decode(Artisan::output(), true, flags: JSON_THROW_ON_ERROR);
        // Vérifier la stabilité du matricule.
        $this->assertSame($old['matricule'], $new['matricule']);
        // Vérifier les deux longueurs et la rotation.
        foreach (['password', 'pos'] as $key) {
            // Écarter majuscules et caractères difficiles à lire.
            $this->assertMatchesRegularExpression('/^[a-hjkmnp-z2-9]{10}$/D', $new[$key]);
            // Refuser la réutilisation des anciennes valeurs.
            $this->assertNotSame($old[$key], $new[$key]);
        }
        // Tester la révocation même avec le nouveau terminal.
        $this->getJson(self::URL, $this->headers($token, $new['pos']))->assertUnauthorized();
        // Refuser les anciennes preuves.
        $this->postJson(self::URL, array_diff_key($old, ['pos' => true]), ['X-Demo-POS' => $old['pos']])->assertUnauthorized();
        // Accepter le nouveau couple de secrets.
        $this->login($new);
        // Conserver les dix dossiers.
        $this->assertDatabaseCount('demo_drivers', 10);
        // Vérifier le refus hors recette.
        config(['nzila.demo' => false]);
        // Ne rien changer si le registre est fermé.
        $this->assertSame(1, Artisan::call('nzila:agent-reset', ['matricule' => $old['matricule']]));
    }

    // Fermer les accès en dehors de la démo.
    public function test_disabled_and_production_are_closed(): void
    {
        // Couper la simulation.
        config(['nzila.demo' => false]);
        // Masquer la connexion.
        $this->postJson(self::URL)->assertNotFound();
        // Masquer aussi la consultation.
        $this->get(self::URL)->assertNotFound();
        // Bloquer la création de comptes.
        $this->assertSame(1, Artisan::call('nzila:demo-agent'));
        // Simuler une activation accidentelle.
        config(['nzila.demo' => true]);
        // Reproduire un environnement de production.
        $this->app['env'] = 'production';
        // Vérifier que la connexion reste cachée.
        $this->postJson(self::URL)->assertNotFound();
        // Vérifier que le profil reste caché.
        $this->get(self::URL)->assertNotFound();
        // Interdire également le provisionnement en production.
        $this->assertSame(1, Artisan::call('nzila:demo-agent'));
    }

    // Tester l’affectation individuelle et la déconnexion.
    public function test_pos_is_required_for_login_and_profile_and_logout_revokes_token(): void
    {
        // Créer le titulaire du premier terminal.
        $agent = $this->provision();
        // Créer un deuxième couple agent et terminal.
        $other = $this->provision();
        // Refuser un accès anonyme même sans en-tête Accept.
        $this->get(self::URL)->assertUnauthorized();
        // Garder le secret POS hors du formulaire.
        $body = array_diff_key($agent, ['pos' => true]);
        // Tester l’absence de terminal.
        $this->postJson(self::URL, $body)->assertUnauthorized();
        // Tester une affectation incorrecte.
        $this->postJson(self::URL, $body, ['X-Demo-POS' => $other['pos']])->assertUnauthorized();
        // Ouvrir une session avec le bon terminal.
        $token = $this->login($agent);
        // Empêcher le transfert du jeton vers un autre POS.
        $this->getJson(self::URL, $this->headers($token, $other['pos']))->assertForbidden();
        // Limiter la réponse aux deux champs publics.
        $this->getJson(self::URL, $this->headers($token, $agent['pos']))->assertExactJson(['data' => ['demo' => true, 'matricule' => $agent['matricule']]]);
        // Fermer la session depuis le terminal autorisé.
        $this->deleteJson(self::URL, [], $this->headers($token, $agent['pos']))->assertNoContent();
        // Vérifier le refus du jeton révoqué.
        $this->getJson(self::URL, $this->headers($token, $agent['pos']))->assertUnauthorized();
    }

    // Vérifier le renouvellement et les motifs de refus.
    public function test_rotation_expiry_and_suspension(): void
    {
        // Préparer le scénario de rotation.
        $agent = $this->provision();
        // Obtenir un premier jeton.
        $first = $this->login($agent);
        // Ouvrir une nouvelle session.
        $second = $this->login($agent);
        // Vérifier la révocation de la précédente.
        $this->getJson(self::URL, $this->headers($first, $agent['pos']))->assertUnauthorized();
        // Dépasser la validité d’une heure.
        $this->travel(61)->minutes();
        // Refuser le jeton arrivé à échéance.
        $this->getJson(self::URL, $this->headers($second, $agent['pos']))->assertUnauthorized();
        // Ouvrir une session avant suspension.
        $third = $this->login($agent);
        // Simuler la désactivation du profil.
        DemoAgent::where('matricule', $agent['matricule'])->update(['active' => false]);
        // Interdire immédiatement la lecture.
        $this->getJson(self::URL, $this->headers($third, $agent['pos']))->assertForbidden();
        // Empêcher toute nouvelle connexion.
        $this->postJson(self::URL, array_diff_key($agent, ['pos' => true]), ['X-Demo-POS' => $agent['pos']])->assertUnauthorized();
    }

    // Tester les champs et le blocage temporaire.
    public function test_validation_wrong_password_and_throttling(): void
    {
        // Créer un compte pour tester les limites.
        $agent = $this->provision();
        // Contrôler les champs obligatoires.
        $this->postJson(self::URL)->assertUnprocessable();
        // Franchir le seuil de cinq tentatives.
        for ($i = 0; $i < 6; $i++) {
            // Soumettre un mauvais mot de passe avec le vrai POS simulé.
            $this->postJson(self::URL, ['matricule' => $agent['matricule'], 'password' => 'wrong'], ['X-Demo-POS' => $agent['pos']])
                // Distinguer les cinq refus du blocage temporaire.
                ->assertStatus($i < 5 ? 401 : 429);
        }
    }
}
