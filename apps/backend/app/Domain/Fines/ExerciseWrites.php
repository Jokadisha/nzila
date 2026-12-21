<?php

namespace App\Domain\Fines; // Orchestration des écritures de test.

use App\Domain\Appeals\Instruction; // Déléguer la prise en charge des dossiers.
use App\Domain\Audit\Trace; // Consigner une seule fois chaque action.
use App\Domain\Payments\SimulatedPayment; // Ouvrir les intentions sans confirmation HTTP.
use App\Support\IdempotentOperation; // Empêcher les doublons de synchronisation.
use Illuminate\Support\Facades\DB; // Restreindre les lignes accessibles.

// Exécuter les opérations sensibles sous une clé de reprise commune.
final class ExerciseWrites
{
    // Injecter les traitements qui participent à la même transaction.
    public function __construct(private IdempotentOperation $once, private IssueNotice $notices, private SimulatedPayment $payments, private Instruction $cases) {}

    /** @param array<string,mixed> $input */
    public function run(object $m, string $action, ?string $target, array $input): string
    {
        // Isoler la clé du contenu comparé.
        $key = $input['key'];
        // Écarter les paramètres sans effet sur l’opération.
        unset($input['key']);
        // Stabiliser la représentation du formulaire.
        ksort($input);
        // Inclure le périmètre et l’objet ciblé dans l’empreinte.
        $payload = json_encode([$m->unit_id, $target, $input], JSON_THROW_ON_ERROR);

        // Ne lancer les effets que lors de la première réservation réussie.
        return $this->once->run($m->user_id, 'demo.'.$action, $key, $payload, function (string $id) use ($m, $action, $target, $input): void {
            // Seule l’émission ne dépend pas d’une ressource existante.
            if ($action === 'issue') {
                // Confirmer le brouillon exclusivement sur le serveur.
                $this->notices->issue($m, $id, $input['license'], $input['plate'], $input['codes'], $input['location'] ?? null);
            } elseif (in_array($action, ['claim_appeal', 'claim_complaint'], true)) { // Limiter le traitement aux attributions.
                // Déduire le type depuis l’action autorisée.
                $this->cases->claim($m, (string) $target, substr($action, 6));
            } else { // Les autres actions ciblent un avis existant.
                // Restreindre le verrou au titulaire ou à l’agent émetteur selon le cas.
                $fine = DB::table('demo_fines as f')->join('demo_drivers as d', 'd.id', '=', 'f.driver_id')->where('f.unit_id', $m->unit_id)->where('f.id', $target)->where($action === 'print' ? 'f.agent_id' : 'd.user_id', $m->user_id)->lock('for update of f')->firstOrFail(['f.*', 'd.user_id']);
                // N’autoriser que les opérations répertoriées.
                match ($action) {
                    // Le mobile demande uniquement une intention.
                    'pay' => $this->payments->request($fine, $id),
                    // Déposer un dossier sans modifier l’avis.
                    'appeal','complaint' => $this->cases->file($fine, $id, $action, $input['reason']),
                    // Tracer le résultat déclaré sans réémettre l’avis.
                    'print' => Trace::record('print.'.$input['result'], $m->user_id, $m->unit_id, $target),
                    // Fermer par défaut les opérations inconnues.
                    default => abort(403),
                };
            }
            // Rattacher la trace à l’objet créé ou au dossier attribué.
            Trace::record('demo.'.$action, $m->user_id, $m->unit_id, str_starts_with($action, 'claim_') ? $target : $id);
        });
    }
}
