<?php

namespace App\Policies; // Autorisations du périmètre de test.

use App\Models\User; // Identité portée par Sanctum.

// Déclarer les droits explicites sans héritage de privilèges.
final class ExercisePolicy
{
    // Attribuer seulement les lectures et écritures prévues pour chaque profil.
    public const RIGHTS = [
        // Contrôler les affectations de son unité.
        'super_admin' => ['members', 'audit'],
        // Limiter la technique à la supervision des services.
        'technical' => ['health'],
        // Consulter les versions fictives du catalogue.
        'functional' => ['catalog'],
        // Fournir des agrégats sans dossier individuel.
        'director' => ['summary'],
        // Consulter les avis de son unité.
        'supervisor' => ['summary', 'fines', 'members', 'terminals', 'manage_terminal'],
        // Contrôler et verbaliser uniquement via son propre POS.
        'agent' => ['catalog', 'permit', 'lookup', 'issue', 'receipt', 'fines', 'print'],
        // Suivre les paiements sans droit de confirmation.
        'finance' => ['payments', 'summary'],
        // Instruire exclusivement les recours.
        'reviewer' => ['appeals', 'claim_appeal'],
        // Conserver un profil distinct en lecture seule.
        'decision' => ['appeals'],
        // Réserver les signalements aux inspecteurs.
        'inspector' => ['complaints', 'claim_complaint'],
        // Examiner le journal et les agrégats.
        'auditor' => ['audit', 'summary'],
        // Consulter la disponibilité sans données nominatives.
        'support' => ['health'],
        // Consulter seulement ses propres avis et demandes.
        'citizen' => ['fines', 'pay', 'payments', 'appeal', 'complaint', 'cases', 'notifications'],
    ];

    // Contrôler le lien entre compte, affectation et opération.
    public function allows(User $user, object $member, string $operation): bool
    {
        // Tout rôle ou droit inconnu est refusé.
        return $member->active && $member->user_id === $user->getKey() && in_array($operation, self::RIGHTS[$member->role] ?? [], true);
    }
}
