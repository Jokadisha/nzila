<?php

namespace App\Domain\Fines; // Projections de lecture de la démonstration.

use App\Domain\Audit\Trace; // Consigner les consultations sensibles.
use App\Policies\ExercisePolicy; // Restituer les capacités courantes.
use App\Support\DependencyCheck; // Vérifier la disponibilité sans exposer de secrets.
use Illuminate\Database\Query\Builder; // Construire les requêtes filtrées.
use Illuminate\Support\Facades\DB; // Agréger uniquement des données du territoire.

// Filtrer avant pagination pour éviter de divulguer les totaux des autres unités.
final class ExerciseReads
{
    // Réutiliser le contrôle d’identité de l’émission.
    public function __construct(private IssueNotice $notices, private DependencyCheck $check) {}

    /** @return array<string,mixed> */
    private function page(Builder $query, int $page): array
    {
        // Limiter la taille des réponses à vingt enregistrements.
        $result = $query->paginate(20, ['*'], 'page', $page);

        // Éviter de renvoyer des liens contenant des entrées du client.
        return ['items' => $result->items(), 'page' => $page, 'total' => $result->total(), 'last_page' => $result->lastPage()];
    }

    /** @param array<string,mixed> $input
     * @return array<string,mixed>
     */
    public function run(object $m, string $action, array $input): array
    {
        // Utiliser la première page par défaut.
        $page = (int) ($input['page'] ?? 1);
        // Déduire le périmètre du compte actif.
        $unit = $m->unit_id;
        // Identifier le demandeur authentifié.
        $actor = $m->user_id;
        // Journaliser sans enregistrer les données du formulaire.
        Trace::record('read.'.$action, $actor, $unit);
        // Isoler la recherche de permis sans dévoiler les véhicules associés.
        if ($action === 'permit') {
            // Ne lire que les dossiers de cette unité.
            $driver = DB::table('demo_drivers')->where('unit_id', $unit)->where('license', $input['license'])->whereNotNull('profile')->firstOrFail();

            // Retourner uniquement le titulaire du document.
            return ['license' => $driver->license, 'identity' => json_decode($driver->profile, true, flags: JSON_THROW_ON_ERROR)['identity']];
        }
        // Limiter les avis à l’unité liée au territoire.
        $fines = DB::table('demo_fines as f')->join('demo_drivers as d', 'd.id', '=', 'f.driver_id')->where('f.unit_id', $unit)->where('d.unit_id', $unit);
        // Un usager ne voit jamais les avis d’un tiers.
        if ($m->role === 'citizen') {
            // Vérifier le compte préaffecté, indépendamment de la plaque.
            $fines->where('d.user_id', $actor);
        }
        // Charger l’historique complet du couple pour le seul contrôle autorisé.
        if ($action === 'lookup') {
            // Vérifier les deux références de test.
            $driver = $this->notices->driver($m, $input['license'], $input['plate']);

            // Charger les mesures et les agrégats du conducteur contrôlé.
            return (new ControlRecord)->read($driver, $actor, $fines, $page);
        }
        // Un agent ne peut relire que ses propres avis.
        if ($m->role === 'agent') {
            // Isoler les verbalisations de cet agent.
            $fines->where('f.agent_id', $actor);
        }
        // Limiter la réimpression au verbalisateur et à son unité.
        if ($action === 'receipt') {
            // Lire les valeurs validées en base plutôt que celles du brouillon.
            $ticket = $fines->join('demo_agents as a', 'a.user_id', '=', 'f.agent_id')->where('f.id', $input['reference'])->firstOrFail(['f.id', 'f.ticket_no', 'f.location', 'f.total', 'f.created_at', 'd.license', 'd.plate', 'a.matricule']);
            // Utiliser le libellé et le tarif historiques de chaque infraction.
            $ticket->items = DB::table('demo_fine_items')->where('fine_id', $ticket->id)->orderBy('code')->get(['code', 'label', 'amount']);

            // Conserver le contrat de lecture commun.
            return (array) $ticket;
        }
        // Les paiements sont reliés à un seul avis.
        $payments = (clone $fines)->join('demo_payments as p', 'p.fine_id', '=', 'f.id');
        // Distinguer les montants émis des confirmations simulées.
        if ($action === 'summary') {
            // Agréger sans multiplier les montants par le nombre de lignes.
            $total = (int) (clone $fines)->sum('f.total');
            // Ne compter que les confirmations locales.
            $paid = (int) $payments->whereNotNull('p.confirmed_at')->sum('p.amount');

            // Calculer le reste sans majoration.
            // Regrouper les événements par journée locale dans le périmètre déjà filtré.
            $start = now('Africa/Kinshasa')->startOfDay()->subDays(6);
            // Limiter les agrégats aux sept jours visibles.
            $counts = static function (Builder $query, string $column) use ($start) {
                // Utiliser uniquement les deux noms de colonne internes ci-dessous.
                return $query->where($column, '>=', $start->copy()->utc())
                    // Convertir chaque horodatage PostgreSQL avant agrégation.
                    ->selectRaw("($column AT TIME ZONE 'Africa/Kinshasa')::date AS day, count(*) AS volume")
                    // Indexer les volumes pour compléter les jours sans activité.
                    ->groupBy('day')->pluck('volume', 'day');
            };
            // Séparer les dates de verbalisation et de confirmation.
            $issues = $counts(clone $fines, 'f.created_at');
            // Compter uniquement les confirmations existantes.
            $confirmations = $counts(clone $payments, 'p.confirmed_at');
            // Conserver exactement sept entrées même sur une base vide.
            $activity = [];
            // Avancer sans modifier la date de référence.
            for ($i = 0; $i < 7; $i++) {
                // Construire la clé locale.
                $date = $start->copy()->addDays($i)->toDateString();
                // Ne jamais substituer un chiffre fictif.
                $activity[] = ['date' => $date, 'issued' => $issues->get($date, 0), 'paid' => $confirmations->get($date, 0)];
            }

            // Préserver les agrégats historiques.
            return ['activity' => $activity, 'currency' => 'CDF', 'count' => $fines->count(), 'issued' => $total, 'simulated_paid' => $paid, 'remaining' => $total - $paid];
        }
        // Charger ensemble les lignes des avis de la page.
        if ($action === 'fines') {
            // Exclure tout renseignement sur les plaintes et leurs auteurs.
            $data = $this->page($fines->leftJoin('demo_payments as p', 'p.fine_id', '=', 'f.id')->select('f.id', 'f.ticket_no', 'f.total', 'f.created_at', 'd.license', 'd.plate', 'p.confirmed_at')->orderByDesc('f.created_at')->orderBy('f.id'), $page);
            // Ne lire que les lignes correspondant aux références autorisées.
            $items = DB::table('demo_fine_items')->whereIn('fine_id', array_column($data['items'], 'id'))->orderBy('code')->get(['fine_id', 'code', 'label', 'amount'])->groupBy('fine_id');
            // Préparer les données destinées à l’impression du reçu.
            foreach ($data['items'] as $row) {
                // Conserver les libellés historiques de l’avis.
                $row->items = $items->get($row->id, []);
                // Expliciter la devise du montant entier.
                $row->currency = 'CDF';
            }

            // Retourner les avis avec leurs lignes.
            return $data;
        }
        // Cloisonner les dossiers sans exposer l’identité du plaignant.
        if (in_array($action, ['cases', 'appeals', 'complaints'], true)) {
            // Réutiliser le périmètre des avis déjà filtrés.
            $cases = $fines->join('demo_cases as c', 'c.fine_id', '=', 'f.id')->select('c.id', 'c.kind', 'c.reason', 'c.fine_id', 'c.created_at')->selectRaw('c.assigned_to IS NOT NULL AS in_review');
            // Séparer le suivi personnel et les files de traitement.
            if ($action === 'cases') {
                // Le demandeur ne suit que ses propres dossiers.
                $cases->where('c.author_id', $actor);
            } else { // Une seule catégorie par service.
                // Exclure les dossiers qui impliquent l’instructeur.
                $cases->where('c.kind', $action === 'appeals' ? 'appeal' : 'complaint')->where('f.agent_id', '!=', $actor)->where('c.author_id', '!=', $actor);
                // Les décisionnaires ont uniquement un droit de consultation des recours.
                if ($m->role !== 'decision') {
                    // Retirer les dossiers déjà attribués à un collègue.
                    $cases->where(fn (Builder $q) => $q->whereNull('c.assigned_to')->orWhere('c.assigned_to', $actor));
                }
            }

            // Trier les dossiers de manière stable.
            return $this->page($cases->orderBy('c.id'), $page);
        }

        // Restituer les autres projections sous contrôle de la politique.
        return match ($action) {
            // Limiter le profil à ses droits et à son secteur.
            'profile' => ['role' => $m->role, 'rights' => ExercisePolicy::RIGHTS[$m->role], 'unit' => DB::table('demo_units')->where('id', $unit)->first(['organization', 'code', 'territory'])],
            // Ne divulguer aucun détail de configuration.
            'health' => ['ready' => $this->check->ready()],
            // Indiquer que les prix sont fictifs.
            'catalog' => ['currency' => 'CDF', 'items' => $this->notices->catalog($unit)->orderBy('code')->get()],
            // Lister les POS de la seule unité autorisée sans leurs empreintes.
            'terminals' => $this->page(DB::table('demo_agents as a')
                // Respecter le périmètre même lorsqu’aucune clé n’est encore liée.
                ->join('demo_members as m', 'a.user_id', '=', 'm.user_id')
                // Ne jamais exclure le premier appareil à activer.
                ->leftJoin('demo_terminals as t', 'a.user_id', '=', 't.user_id')
                // Écarter les autres territoires et profils.
                ->where('m.unit_id', $unit)->where('m.role', 'agent')
                // Omettre les hachages et le secret du POS.
                ->select('a.matricule', 't.state', 't.expires_at', 't.deadline', 't.updated_at')->orderBy('a.user_id'), $page),
            // Ne retourner aucun secret ou adresse de connexion.
            'members' => $this->page(DB::table('demo_members')->where('unit_id', $unit)->select('user_id', 'role', 'active')->orderBy('user_id'), $page),
            // Restreindre les transactions aux avis autorisés.
            'payments' => $this->page($payments->select('p.*')->orderByDesc('p.created_at')->orderBy('p.id'), $page),
            // Sélectionner la boîte du seul destinataire.
            'notifications' => $this->page(DB::table('demo_notifications')->where('user_id', $actor)->select('event', 'reference', 'created_at')->orderByDesc('id'), $page),
            // Isoler les traces par unité et masquer les secrets.
            'audit' => $this->page(DB::table('audit_logs')->where('unit_id', $unit)->orderByDesc('id'), $page),
            // Refuser toute lecture non prévue.
            default => abort(403),
        };
    }
}
