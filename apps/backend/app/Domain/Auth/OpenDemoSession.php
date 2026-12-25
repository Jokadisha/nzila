<?php

namespace App\Domain\Auth; // Regroupement des classes du module Auth.

use App\Domain\Audit\Trace; // Conserver la trace de la connexion sans secrets.
use App\Models\DemoAgent; // Profil Eloquent lié à un unique compte et un unique POS simulé.
use App\Models\User; // Compte Laravel propriétaire des jetons Sanctum.
use Illuminate\Support\Facades\DB; // Exécution des requêtes SQL et transactions.
use Illuminate\Support\Facades\Hash; // Hachage et vérification des mots de passe.
use Laravel\Sanctum\NewAccessToken; // Résultat contenant le jeton émis et son modèle.

// Ouverture transactionnelle de la session fictive E-01.
final class OpenDemoSession
{
    // Échanger les trois preuves de connexion contre un jeton Sanctum.
    public function run(string $matricule, string $password, string $pos, string $code = ''): NewAccessToken
    {
        // Regrouper la révocation et la création du jeton dans une transaction.
        return DB::transaction(function () use ($matricule, $password, $pos, $code): NewAccessToken {
            // Verrouiller le profil pour sérialiser deux connexions simultanées.
            $agent = DemoAgent::where('matricule', $matricule)->lockForUpdate()->first();
            // Retrouver le compte qui détient le mot de passe.
            $user = $agent ? User::find($agent->user_id) : null;
            // Gérer ensemble le matricule inconnu et le compte absent.
            if (! $agent || ! $user) {
                // Effectuer aussi un hachage en cas d’absence pour limiter les écarts de durée.
                Hash::make($password);
                // Masquer la raison exacte du refus.
                abort(401);
            }
            // Vérifier le mot de passe, l’état du profil et le POS individuel.
            if (! Hash::check($password, $user->password) || ! $agent->accepts($pos)) {
                // Conserver la même réponse pour tous les identifiants refusés.
                abort(401);
            }
            // Distinguer les anciens comptes POS autonomes des unités d’exercice.
            $member = DB::table('demo_members')->where('user_id', $user->id)->first();
            // Bloquer une affectation désactivée même si le POS reste actif.
            abort_if($member && (! $member->active || $member->role !== 'agent'), 401);
            // Activer le certificat ou vérifier le rattachement existant.
            Terminal::login($user->id, $member->unit_id ?? null, $code);
            // Journaliser la session sans matricule ni mot de passe.
            Trace::record('pos.opened', $user->id, $member->unit_id ?? null);
            // Révoquer les anciens jetons de simulation de ce compte.
            $user->tokens()->where('name', 'demo-pos')->delete();

            // Limiter le nouveau jeton à la session de démonstration pendant une heure.
            return $user->createToken('demo-pos', ['demo:session'], now()->addHour());
        });
    }
}
