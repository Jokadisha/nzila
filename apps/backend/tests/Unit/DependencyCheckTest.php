<?php

namespace Tests\Unit; // Regroupement des classes du module Unit.

use App\Support\DependencyCheck; // Vérification des connexions nécessaires pour servir les clients.
use Illuminate\Support\Facades\DB; // Exécution des requêtes SQL et transactions.
use Illuminate\Support\Facades\Redis; // Accès aux connexions Redis configurées.
use Tests\TestCase; // Socle qui démarre Laravel pour les tests NZILA.

// Simulation des pannes de dépendances.
class DependencyCheckTest extends TestCase
{
    // Vérifier qu’une panne Redis invalide la disponibilité.
    public function test_failed_redis_ping_prevents_readiness(): void
    {
        // Simuler une base SQL disponible.
        DB::shouldReceive('select')->once()->andReturn([]);
        // Simuler une exception au premier ping Redis.
        Redis::shouldReceive('connection->ping')->once()->andThrow(new \RuntimeException('unavailable'));
        // Vérifier que la sonde refuse le trafic.
        $this->assertFalse((new DependencyCheck)->ready());
    }
}
