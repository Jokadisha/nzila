<?php

namespace App\Domain\Audit; // Journal commun aux opérations simulées.

use Illuminate\Support\Facades\Context; // Relier la trace à la requête.
use Illuminate\Support\Facades\DB; // Écrire dans la transaction appelante.
use Illuminate\Support\Str; // Identifier les commandes locales.

// Limiter les traces aux identifiants internes et aux événements définis par le serveur.
final class Trace
{
    // Enregistrer un événement sans corps HTTP ni secret.
    public static function record(string $event, ?int $actor, ?int $unit, ?string $reference = null): void
    {
        // Conserver les références nécessaires à une relecture chronologique.
        DB::table('audit_logs')->insert(['event' => $event, 'actor_id' => $actor, 'unit_id' => $unit, 'reference' => $reference, 'request_id' => Context::get('request_id') ?? (string) Str::uuid()]);
    }

    // Livrer un message simulé dans la même transaction que son origine.
    public static function notify(int $user, string $event, string $reference): void
    {
        // Restreindre chaque message à un destinataire sans SMS réel.
        DB::table('demo_notifications')->insert(['user_id' => $user, 'event' => $event, 'reference' => $reference]);
    }
}
