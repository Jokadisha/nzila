<?php

namespace App\Http\Resources; // Contrat commun de simulation.

use Illuminate\Http\Request; // Respecter le contrat Laravel.
use Illuminate\Http\Resources\Json\JsonResource; // Sérialiser une sélection contrôlée.

// Identifier visiblement les réponses de test.
final class ExerciseResource extends JsonResource
{
    /** @return array<string,mixed> */
    public function toArray(Request $request): array
    {
        // La clé data évite une seconde enveloppe automatique de Laravel.
        return ['demo' => true, 'data' => $this->resource];
    }
}
