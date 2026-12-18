<?php

namespace App\Domain\Payments; // Aucun prestataire bancaire connecté.

use App\Domain\Audit\Trace; // Tracer l’événement sans preuve bancaire.
use App\Models\DemoAgent; // Interdire la simulation en production.
use Illuminate\Support\Facades\DB; // Garantir une seule confirmation.

// Séparer strictement la demande mobile de la confirmation par console.
final class SimulatedPayment
{
    // Ouvrir une intention sur un avis déjà autorisé et verrouillé.
    public function request(object $fine, string $id): void
    {
        // Éviter un second paiement même en cas de changement de clé client.
        abort_if(DB::table('demo_payments')->where('fine_id', $fine->id)->exists(), 409);
        // Laisser la confirmation vide et recopier le montant serveur.
        DB::table('demo_payments')->insert(['id' => $id, 'fine_id' => $fine->id, 'amount' => $fine->total]);
    }

    // Réserver cette action à la console isolée.
    public function confirm(string $id): bool
    {
        // Refuser toute utilisation HTTP ou hors démonstration.
        abort_unless(app()->runningInConsole() && DemoAgent::enabled(), 403);

        // Grouper confirmation, journal et notification.
        return DB::transaction(function () use ($id): bool {
            // Empêcher deux traitements simultanés de la même intention.
            $payment = DB::table('demo_payments')->where('id', $id)->lockForUpdate()->firstOrFail();
            // Rejouer la confirmation sans multiplier les écritures.
            if ($payment->confirmed_at !== null) {
                // Signaler que la simulation était déjà validée.
                return false;
            }
            // Récupérer le titulaire via la référence serveur.
            $fine = DB::table('demo_fines as f')->join('demo_drivers as d', 'd.id', '=', 'f.driver_id')->where('f.id', $payment->fine_id)->firstOrFail(['f.total', 'f.unit_id', 'd.user_id']);
            // Stopper toute incohérence entre l’avis et l’intention.
            abort_if($fine->total !== $payment->amount, 409);
            // Marquer uniquement la simulation de confirmation.
            DB::table('demo_payments')->where('id', $id)->update(['confirmed_at' => now()]);
            // Ne pas attribuer une commande système à un gestionnaire financier.
            Trace::record('payment.simulated', null, $fine->unit_id, $id);
            // Informer le titulaire dans la messagerie de test.
            Trace::notify($fine->user_id, 'payment.simulated', $id);

            // Indiquer une nouvelle confirmation simulée.
            return true;
        });
    }
}
