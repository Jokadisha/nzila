<?php

namespace App\Domain\Auth; // Séparer l’affectation mobile des identifiants.

use App\Domain\Audit\Trace; // Enregistrer les transitions sans secret.
use App\Models\DemoAgent; // Réutiliser le verrou de connexion.
use App\Models\User; // Invalider les sessions Sanctum.
use Illuminate\Support\Facades\DB; // Rendre les transitions atomiques.
use Illuminate\Support\Facades\Hash; // Protéger les codes temporaires.

// Vérifier chaque requête du téléphone, y compris après une suspension.
final class Terminal
{
    // Lire le port FastCGI imposé par Nginx.
    public static function mobile(): bool
    {
        // Garder les tests locaux historiques hors de cette entrée.
        return request()->server('NZILA_LISTENER') === '8081';
    }

    // Exiger une preuve TLS transmise par la passerelle de confiance.
    private static function fingerprint(): string
    {
        // Normaliser les caractères hexadécimaux.
        $pin = strtolower((string) request()->server('NZILA_CERT'));
        // Rejeter les appareils sans certificat.
        abort_unless(preg_match('/^[0-9a-f]{64}$/D', $pin), 403);

        // Ne jamais accepter de valeur dans le corps JSON.
        return $pin;
    }

    // Contrôler la liaison côté PostgreSQL à chaque utilisation du jeton.
    public static function accepts(int $id): bool
    {
        // Préserver les tests USB des comptes jamais affectés.
        $row = DB::table('demo_terminals')->where('user_id', $id);
        // Interdire un contournement local après activation.
        if (! self::mobile()) {
            // Réserver l’accès historique aux comptes sans terminal.
            return ! $row->exists();
        }

        // Ne pas réutiliser une autorisation mise en cache.
        return $row->where('state', 'active')->where('expires_at', '>', now())->where('fingerprint', self::fingerprint())->exists();
    }

    // Consommer le code dans la transaction qui ouvre la session agent.
    public static function login(int $id, ?int $unit, string $code): void
    {
        // Laisser passer un terminal déjà associé sans code temporaire.
        if ($code === '') {
            // Appliquer le refus par défaut.
            abort_unless(self::accepts($id), 403);

            return;
        }
        // Empêcher une activation depuis le port de gestion.
        abort_unless(self::mobile() && $unit !== null, 403);
        // Obtenir l’empreinte du certificat présenté.
        $pin = self::fingerprint();
        // Empêcher toute réutilisation après consommation.
        $row = DB::table('demo_terminals')->where('user_id', $id)->where('state', 'pending')->where('deadline', '>', now())->lockForUpdate()->first();
        // Vérifier le code une seule fois après les trois preuves de connexion.
        abort_unless($row && Hash::check($code, $row->challenge), 403);
        // Refuser un certificat déjà attribué à un autre agent.
        abort_if(DB::table('demo_terminals')->where('fingerprint', $pin)->exists(), 403);
        // Activer le certificat pour quatre-vingt-dix jours au maximum.
        DB::table('demo_terminals')->where('user_id', $id)->update([
            // Lier la clé Android au compte.
            'fingerprint' => $pin,
            // Supprimer le code consommé.
            'challenge' => null,
            // Retirer son échéance.
            'deadline' => null,
            // Borner la validité du rattachement.
            'expires_at' => now()->addDays(90),
            // Autoriser les opérations du POS.
            'state' => 'active',
            // Enregistrer la date UTC.
            'updated_at' => now(),
        ]);
        // Ne pas écrire le certificat dans le journal.
        Trace::record('terminal.active', $id, $unit);
    }

    /** @return array<string,mixed> */
    public function manage(object $actor, string $matricule, string $action): array
    {
        // Sérialiser les opérations avec les connexions et renouvellements.
        return DB::transaction(function () use ($actor, $matricule, $action): array {
            // Restreindre le verrou à un profil existant.
            $agent = DemoAgent::where('matricule', $matricule)->lockForUpdate()->firstOrFail();
            // Limiter le périmètre à l’unité effective du responsable.
            $member = DB::table('demo_members')->where('user_id', $agent->user_id)->where('unit_id', $actor->unit_id)->where('role', 'agent')->lockForUpdate()->first();
            // Masquer les autres territoires.
            abort_unless($member !== null, 404);
            // Conserver la révocation même si le compte est désactivé.
            abort_unless($action === 'revoke' || ($agent->active && $member->active), 403);
            // Sélectionner le seul téléphone de cet agent.
            $key = ['user_id' => $agent->user_id];
            // Lire l’état sous le verrou du compte.
            $row = DB::table('demo_terminals')->where($key)->first();
            // Contrôler les transitions de la console.
            $state = match ($action) {
                'pair' => 'pending',
                'revoke' => 'revoked',
                'suspend' => $row?->state === 'active' ? 'suspended' : abort(409),
                'resume' => $row?->state === 'suspended' && now()->lt($row->expires_at) ? 'active' : abort(409),
                default => abort(422),
            };
            // Éviter les zéros initiaux lors de la saisie.
            $code = $action === 'pair' ? (string) random_int(1000000000, 9999999999) : null;
            // Conserver la preuve uniquement pendant une suspension réversible.
            $keep = in_array($action, ['suspend', 'resume'], true);
            // Renouveler l’affectation sans restituer les preuves précédentes.
            DB::table('demo_terminals')->updateOrInsert($key, [
                // Retirer l’ancien appareil en cas de nouvelle invitation.
                'fingerprint' => $keep ? $row?->fingerprint : null,
                // Ne jamais stocker de code en clair.
                'challenge' => $code ? Hash::make($code) : null,
                // Dix minutes pour confirmer le premier accès.
                'deadline' => $code ? now()->addMinutes(10) : null,
                // Ne pas prolonger une autorisation suspendue.
                'expires_at' => $keep ? $row?->expires_at : null,
                // Appliquer la transition demandée.
                'state' => $state,
                // Horodater la décision.
                'updated_at' => now(),
            ]);
            // Fermer toutes les anciennes sessions du POS.
            User::findOrFail($agent->user_id)->tokens()->where('name', 'demo-pos')->delete();
            // Identifier la cible par son identifiant interne uniquement.
            Trace::record('terminal.'.$action.'.'.$agent->user_id, $actor->user_id, $actor->unit_id);

            // Montrer le code uniquement dans cette réponse privée.
            return ['state' => $state, 'code' => $code];
        });
    }
}
