<?php

namespace App\Domain\Fines; // Projection de contrôle réservée aux agents.

use Illuminate\Database\Query\Builder; // Conserver le filtrage territorial en SQL.
use Illuminate\Support\Facades\DB; // Charger les lignes historiques en une requête.

// Ne jamais déduire une sanction ou une récidive des seuls antécédents.
final class ControlRecord
{
    /** @return array<string,mixed> */
    public function read(object $driver, int $actor, Builder $fines, int $page): array
    {
        // Appliquer le conducteur vérifié à toutes les projections.
        $fines->where('f.driver_id', $driver->id);
        // Un avis n’est réglé qu’après confirmation côté serveur.
        $ledger = (clone $fines)->leftJoin('demo_payments as p', 'p.fine_id', '=', 'f.id');
        // Ne pas multiplier le montant par le nombre d’infractions.
        $unpaid = (clone $ledger)->whereNull('p.confirmed_at');
        // Compter les lignes et non les avis sur douze mois glissants.
        $year = (clone $fines)->join('demo_fine_items as i', 'i.fine_id', '=', 'f.id')->where('f.created_at', '>=', now()->subMonthsNoOverflow(12))->count();
        // Les recours du registre ne disposent pas de clôture.
        $appeals = (clone $fines)->join('demo_cases as c', 'c.fine_id', '=', 'f.id')->where('c.kind', 'appeal')->count();
        // Récupérer uniquement les champs utiles à l’historique.
        $history = $ledger->orderByDesc('f.created_at')->orderByDesc('f.ticket_no')->forPage($page, 10)->get(['f.id', 'f.ticket_no', 'f.created_at', 'f.total', 'f.location', 'p.confirmed_at']);
        // Charger les prix de l’époque, indépendamment du barème courant.
        $lines = DB::table('demo_fine_items')->whereIn('fine_id', $history->pluck('id'))->orderBy('code')->get(['fine_id', 'code', 'label', 'amount'])->groupBy('fine_id');
        // Rattacher les lignes et le statut à chaque avis.
        foreach ($history as $row) {
            // Conserver toutes les infractions du même avis.
            $row->items = $lines->get($row->id, []);
            // Distinguer paiement confirmé et intention.
            $row->paid = $row->confirmed_at !== null;
        }
        // Récupérer le poste individuel depuis la session authentifiée.
        $assignment = DB::table('demo_agents')->where('user_id', $actor)->where('active', true)->first(['place', 'detail']);

        // Garder les champs historiques compatibles avec les autres scénarios.
        return [
            // Documents contrôlés.
            'license' => $driver->license,
            'plate' => $driver->plate,
            // Fiche locale absente des anciens scénarios sans documents.
            'profile' => $driver->profile ? json_decode($driver->profile, true, flags: JSON_THROW_ON_ERROR) : null,
            // Lieu de service du seul agent connecté.
            'assignment' => $assignment,
            // Totaux indépendants de la page affichée.
            'previous' => $fines->count(),
            'offenses_year' => $year,
            'unpaid' => $unpaid->count(),
            // Montant entier en CDF.
            'due' => (int) $unpaid->sum('f.total'),
            // La date disponible correspond à l’émission.
            'last_fine' => $fines->max('f.created_at'),
            // Contestations en instruction ou en attente.
            'appeals' => $appeals,
            // Avis paginés avec leurs infractions.
            'history' => $history,
        ];
    }
}
