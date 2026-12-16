<?php

namespace Tests\Feature; // Regroupement des classes du module Feature.

use Illuminate\Http\Request; // Requête HTTP reçue par Laravel.
use Illuminate\Support\Facades\Context; // Métadonnées partagées avec les journaux.
use Illuminate\Support\Facades\Route; // Déclaration des routes HTTP.
use Illuminate\Support\Str; // Utilitaires de génération et de validation des chaînes.
use RuntimeException; // Simulation d’une erreur pendant le traitement.
use Tests\TestCase; // Socle qui démarre Laravel pour les tests NZILA.

// Tests du contrat de réponse HTTP.
class ApiContractTest extends TestCase
{
    // Contrôler le lien entre UUID et journaux.
    public function test_unique_server_generated_id_matches_log_context(): void
    {
        // Envoyer un identifiant contrôlé par le client.
        $first = $this->get('/api/v1/health', ['X-Request-ID' => 'client'])->assertOk();
        // Lire la valeur renvoyée par Laravel.
        $id = $first->headers->get('X-Request-ID');
        // Exiger un UUID produit côté serveur.
        $this->assertTrue(Str::isUuid($id));
        // Comparer la valeur avec celle des journaux.
        $this->assertSame($id, Context::get('request_id'));
        // Provoquer une erreur sur une autre requête.
        $next = $this->get('/api/v1/missing')->assertNotFound()->assertJsonPath('error.code', 'NOT_FOUND');
        // Vérifier la présence de la référence même en erreur.
        $next->assertHeader('X-Request-ID');
        // Vérifier le renouvellement de la référence.
        $this->assertNotSame($id, $next->headers->get('X-Request-ID'));
    }

    // Préserver les en-têtes des refus.
    public function test_method_and_throttle_headers_survive(): void
    {
        // Contrôler que le refus conserve les méthodes autorisées.
        $this->post('/api/v1/health')->assertStatus(405)->assertHeader('Allow')->assertJsonPath('error.code', 'METHOD_NOT_ALLOWED');
        // Créer une route temporaire qui impose un délai.
        Route::get('/api/v1/limited', fn () => abort(429, 'private', ['Retry-After' => '30']));
        // Vérifier le délai et le masquage du détail interne.
        $this->get('/api/v1/limited')->assertStatus(429)->assertHeader('Retry-After', '30')->assertJsonPath('error.code', 'RATE_LIMITED')->assertDontSee('private');
    }

    // Tester la validation sans négociation de contenu.
    public function test_validation_fields_are_available_without_accept_header(): void
    {
        // Simuler un formulaire avec un champ obligatoire.
        Route::post('/api/v1/check', fn (Request $request) => $request->validate(['name' => 'required']));
        // Exiger une erreur JSON par champ sans en-tête Accept.
        $this->post('/api/v1/check')->assertStatus(422)->assertJsonPath('error.code', 'VALIDATION_FAILED')->assertJsonStructure(['error' => ['fields' => ['name']]]);
    }

    // Empêcher la divulgation des détails de diagnostic.
    public function test_internal_errors_are_safe_even_in_debug_mode(): void
    {
        // Activer le diagnostic pour tester la confidentialité.
        config(['app.debug' => true]);
        // Provoquer une exception contenant une information privée.
        Route::get('/api/v1/broken', fn () => throw new RuntimeException('private detail'));
        // Vérifier que seul le message générique est transmis.
        $this->get('/api/v1/broken')->assertStatus(500)->assertHeader('X-Request-ID')->assertExactJson(['error' => ['code' => 'INTERNAL_ERROR', 'message' => 'Erreur interne.']]);
    }
}
