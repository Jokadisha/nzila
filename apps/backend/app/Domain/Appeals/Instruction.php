<?php

namespace App\Domain\Appeals; // Instruction sans décision ni clôture.

use App\Domain\Audit\Trace; // Livrer uniquement au demandeur.
use Illuminate\Support\Facades\DB; // Verrouiller l’attribution du dossier.

// Utiliser un cycle commun avec séparation des types et des habilitations.
final class Instruction
{
    // Créer un dossier sur un avis du titulaire déjà verrouillé.
    public function file(object $fine, string $id, string $kind, string $reason): void
    {
        // Limiter le scénario à un dépôt de chaque type par avis.
        abort_if(DB::table('demo_cases')->where('fine_id', $fine->id)->where('kind', $kind)->exists(), 409);
        // Fixer le demandeur à partir de l’avis contrôlé.
        DB::table('demo_cases')->insert(['id' => $id, 'fine_id' => $fine->id, 'author_id' => $fine->user_id, 'kind' => $kind, 'reason' => $reason]);
        // Signaler le dépôt au seul titulaire.
        Trace::notify($fine->user_id, $kind.'.filed', $id);
    }

    // Attribuer le dossier à l’instructeur connecté dans son secteur.
    public function claim(object $m, string $id, string $kind): void
    {
        // Exclure les autres territoires et les autres types de dossiers.
        $case = DB::table('demo_cases as c')->join('demo_fines as f', 'f.id', '=', 'c.fine_id')->where('f.unit_id', $m->unit_id)->where('c.kind', $kind)->where('c.id', $id)->lock('for update of c')->firstOrFail(['c.*', 'f.agent_id']);
        // Refuser les conflits d’intérêts.
        abort_if(in_array($m->user_id, [$case->author_id, $case->agent_id], true), 403);
        // Protéger le premier instructeur contre une réattribution.
        abort_if($case->assigned_to !== null, 409);
        // Laisser le dossier en instruction sans effet sur le paiement.
        DB::table('demo_cases')->where('id', $id)->update(['assigned_to' => $m->user_id]);
        // Signaler la prise en charge à l’auteur.
        Trace::notify($case->author_id, $kind.'.assigned', $id);
    }
}
