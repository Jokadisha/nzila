<?php

namespace App\Domain\Auth; // Accès propres au bac à sable.

use App\Domain\Audit\Trace; // Journaliser sans identifiants de connexion.
use App\Models\DemoAgent; // Vérifier le terminal à chaque requête.
use App\Models\User; // Identifier le compte Laravel.
use App\Policies\ExercisePolicy; // Vérifier les droits métier.
use Illuminate\Support\Facades\DB; // Sérialiser la consommation du code.
use Illuminate\Support\Facades\Gate; // Réutiliser la politique POS.
use Illuminate\Support\Facades\Hash; // Vérifier le mot de passe.

// Séparer les sessions administratives et usagers du parcours agent.
final class ExerciseAccess
{
    /** @return array<string,string> */
    public function login(string $email, string $otp, string $password): array
    {
        // Utiliser une seule transaction pour consommer le code et renouveler la session.
        return DB::transaction(function () use ($email, $otp, $password): array {
            // Rechercher uniquement les comptes préexistants.
            $user = User::where('email', $email)->first();
            // Refuser les comptes inconnus.
            abort_if($user === null, 401);
            // Exclure les agents, qui doivent passer par le POS.
            $member = DB::table('demo_members')->where('user_id', $user->id)->where('role', '!=', 'agent')->where('active', true)->where('otp_until', '>', now())->lockForUpdate()->first();
            // Refuser les codes expirés et les profils hors catalogue.
            abort_if(! $member || ! isset(ExercisePolicy::RIGHTS[$member->role]) || ! password_verify($otp, $member->otp_hash), 401);
            // Exiger le mot de passe en plus du code local pour toute administration.
            abort_if($member->role !== 'citizen' && ! Hash::check($password, $user->password), 401);
            // Empêcher la réutilisation du code.
            DB::table('demo_members')->where('user_id', $user->id)->update(['otp_hash' => null, 'otp_until' => null]);
            // Une seule session de ce type par utilisateur.
            $user->tokens()->where('name', 'exercise')->delete();
            // Lier la session au rôle et au territoire de délivrance.
            $token = $user->createToken('exercise', ["exercise:$member->unit_id:$member->role"], now()->addMinutes(30));
            // Enregistrer seulement la réussite et son périmètre.
            Trace::record('session.opened', $user->id, $member->unit_id);

            // Remettre le secret uniquement à cette étape.
            return ['token' => $token->plainTextToken, 'role' => $member->role];
        });
    }

    // Contrôler chaque requête même après délivrance du jeton.
    public function authorize(User $user, string $pos, string $action): object
    {
        // Résoudre l’affectation depuis la base, jamais depuis le formulaire.
        $m = DB::table('demo_members')->where('user_id', $user->id)->where('active', true)->first();
        // Fermer les accès aux comptes non affectés.
        abort_if(! $m || ! isset(ExercisePolicy::RIGHTS[$m->role]), 403);
        // Vérifier la preuve adaptée au profil.
        if ($m->role === 'agent') {
            // Vérifier l’affectation du POS.
            $agent = DemoAgent::where('user_id', $user->id)->firstOrFail();
            // Contrôler le jeton, le statut et le secret de l’appareil.
            Gate::authorize('access', [$agent, $pos]);
        } else {
            // Ne jamais accepter un jeton administratif sur la passerelle mobile.
            abort_if(Terminal::mobile(), 403);
            // Empêcher le passage d’une session à un autre rôle ou territoire.
            abort_if(($user->currentAccessToken()->name ?? null) !== 'exercise' || ! $user->tokenCan("exercise:$m->unit_id:$m->role"), 403);
        }
        // N’autoriser que les deux opérations personnelles ou une permission explicite.
        abort_unless(in_array($action, ['profile', 'logout'], true) || (new ExercisePolicy)->allows($user, $m, $action), 403);

        // Fournir le contexte de filtrage obligatoire.
        return $m;
    }
}
