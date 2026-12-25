<?php

namespace App\Policies; // Regroupement des classes du module Policies.

use App\Domain\Auth\Terminal; // Vérifier la liaison Android.
use App\Models\DemoAgent; // Profil Eloquent lié à un unique compte et un unique POS simulé.
use App\Models\User; // Compte Laravel propriétaire des jetons Sanctum.

// Règles d’accès au profil du simulateur.
final class DemoAgentPolicy
{
    // Combiner les droits du jeton et la preuve de possession du POS.
    public function access(User $user, DemoAgent $agent, string $pos): bool
    {
        // Récupérer le jeton de la requête courante.
        $token = $user->currentAccessToken();

        // Exiger un jeton du simulateur POS.
        return ($token->name ?? null) === 'demo-pos'
            // Vérifier sa permission de gestion de session.
            && $token->can('demo:session')
            // Interdire la consultation du profil d’un autre compte.
            && $agent->user_id === $user->getKey()
            // Vérifier à nouveau le statut et le secret du terminal.
            && $agent->accepts($pos)
            // Bloquer immédiatement toute substitution du terminal.
            && Terminal::accepts($agent->user_id);
    }
}
