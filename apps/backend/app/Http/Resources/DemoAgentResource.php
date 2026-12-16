<?php

namespace App\Http\Resources; // Regroupement des classes du module Resources.

use Illuminate\Http\Request; // Requête HTTP reçue par Laravel.
use Illuminate\Http\Resources\Json\JsonResource; // Transformation du modèle en données publiques.

// Représentation publique du profil fictif.
final class DemoAgentResource extends JsonResource
{
    // Sélectionner les seuls champs destinés au client.
    /** @return array{matricule: string, demo: bool} */
    public function toArray(Request $request): array
    {
        // Exposer uniquement le matricule et le marqueur de simulation.
        return ['matricule' => $this->resource->matricule, 'demo' => true];
    }
}
