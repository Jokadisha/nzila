<?php

namespace App\Http\Controllers\Api\V1; // Regroupement des classes du module V1.

use App\Support\DependencyCheck; // Vérification des connexions nécessaires pour servir les clients.
use Illuminate\Http\JsonResponse; // Réponse HTTP au format JSON.

// Sonde de disponibilité des dépendances.
final class ReadinessController
{
    // Choisir entre les statuts HTTP 200 et 503.
    public function __invoke(DependencyCheck $check): JsonResponse
    {
        // Tester les services requis pour accepter du trafic.
        if (! $check->ready()) {
            // Signaler la panne sans exposer la configuration.
            return response()->json(['error' => ['code' => 'NOT_READY', 'message' => 'Service indisponible.']], 503);
        }

        // Annoncer que les dépendances répondent.
        return response()->json(['status' => 'ready']);
    }
}
