<?php

namespace App\Domain\Fines; // Émission en base de test.

use App\Domain\Audit\Trace; // Journaliser l’émission.
use Illuminate\Database\Query\Builder; // Restreindre le catalogue.
use Illuminate\Support\Facades\DB; // Utiliser les données officielles du scénario.

// Partager le même contrôle de documents entre aperçu et émission.
final class IssueNotice
{
    // Ne jamais révéler un conducteur à partir de sa seule plaque.
    public function driver(object $m, string $license, string $plate): object
    {
        // Faire correspondre les deux documents dans le territoire de l’agent.
        return DB::table('demo_drivers')->where('unit_id', $m->unit_id)->where('license', $license)->where('plate', $plate)->firstOrFail();
    }

    // Restreindre les codes au jeu de données de l’unité lors de la lecture et de l’écriture.
    public function catalog(int $unit): Builder
    {
        // Déterminer le catalogue depuis l’unité authentifiée.
        $field = DB::table('demo_units')->where('id', $unit)->value('organization') === 'NZILA AGENT TEST';

        // Ne pas mélanger les codes historiques et les lignes du registre Agent.
        return DB::table('demo_offenses')->where('code', 'like', $field ? 'INF-%' : 'TEST-%');
    }

    /** @param list<string> $codes */
    public function issue(object $m, string $id, string $license, string $plate, array $codes, ?string $location): void
    {
        // Refaire le contrôle au moment de la confirmation.
        $driver = $this->driver($m, $license, $plate);
        // Bloquer tout le panier si une autorisation d’officier manque.
        if (in_array('INF-003', $codes, true)) {
            // Refuser toute émission partielle.
            abort(403);
        }
        // Contrôler le déploiement dans la transaction de confirmation.
        if (str_starts_with($codes[0], 'INF-')) {
            // Verrouiller l’affectation jusqu’à l’enregistrement de l’avis.
            $post = DB::table('demo_agents')->where('user_id', $m->user_id)->where('active', true)->sharedLock()->firstOrFail(['place', 'detail']);
            // Bloquer un agent non déployé.
            abort_if(blank($post->place) || blank($post->detail), 403);
            // Refuser un changement entre l’aperçu et la confirmation.
            $assigned = $post->place.' · '.$post->detail;
            // Ne jamais imprimer un lieu différent de l’aperçu.
            abort_if($location !== $assigned, 409);
            // Figer les valeurs de la base sur le ticket.
            $location = $assigned;
        }
        // Charger les prix entiers directement depuis le catalogue.
        $items = $this->catalog($m->unit_id)->whereIn('code', $codes)->sharedLock()->get();
        // Refuser l’ensemble de l’avis si une ligne est inconnue.
        abort_if($items->count() !== count($codes), 422);
        // Figer le total en CDF dans la même transaction que le reçu.
        DB::table('demo_fines')->insert(['id' => $id, 'agent_id' => $m->user_id, 'unit_id' => $m->unit_id, 'driver_id' => $driver->id, 'location' => $location, 'total' => $items->sum('amount')]);
        // Conserver le prix et le libellé applicables à chaque ligne.
        foreach ($items as $item) {
            // Ne jamais recalculer l’historique depuis un futur catalogue.
            DB::table('demo_fine_items')->insert(['fine_id' => $id, 'code' => $item->code, 'label' => $item->label, 'amount' => $item->amount]);
        }
        // Notifier uniquement le titulaire préaffecté.
        Trace::notify($driver->user_id, 'fine.issued', $id);
    }
}
