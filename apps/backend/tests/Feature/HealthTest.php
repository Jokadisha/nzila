<?php

namespace Tests\Feature; // Regroupement des classes du module Feature.

use App\Support\DependencyCheck; // Vérification des connexions nécessaires pour servir les clients.
use Illuminate\Support\Facades\DB; // Exécution des requêtes SQL et transactions.
use Tests\TestCase; // Socle qui démarre Laravel pour les tests NZILA.

// Sondes de vie et de disponibilité.
class HealthTest extends TestCase
{
    // Utiliser les vraies connexions de test.
    public function test_real_dependencies_and_schema(): void
    {
        // Exiger PostgreSQL pour ce test d’intégration.
        $this->assertSame('pgsql', DB::getDriverName());
        // Confirmer la présence de la migration Sanctum.
        $this->assertTrue(DB::getSchemaBuilder()->hasTable('personal_access_tokens'));
        // Contrôler la sonde avec les dépendances réelles.
        $this->getJson('/api/v1/ready')->assertOk()->assertExactJson(['status' => 'ready']);
    }

    // Distinguer indisponibilité et arrêt du processus.
    public function test_failure_is_sanitized_and_liveness_stays_up(): void
    {
        // Simuler une panne sans arrêter les services.
        $this->mock(DependencyCheck::class)->shouldReceive('ready')->once()->andReturnFalse();
        // Vérifier le statut et l’absence de détails techniques.
        $this->getJson('/api/v1/ready')->assertStatus(503)->assertExactJson(['error' => ['code' => 'NOT_READY', 'message' => 'Service indisponible.']]);
        // Confirmer que le processus reste vivant.
        $this->getJson('/api/v1/health')->assertOk()->assertExactJson(['status' => 'ok']);
    }
}
