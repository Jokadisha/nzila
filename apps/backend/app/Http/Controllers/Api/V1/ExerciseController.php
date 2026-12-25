<?php

namespace App\Http\Controllers\Api\V1; // Adaptateur HTTP du démonstrateur.

use App\Domain\Audit\Trace; // Tracer les fermetures.
use App\Domain\Auth\ExerciseAccess; // Identifier les profils.
use App\Domain\Auth\Terminal; // Administrer le terminal après contrôle de rôle.
use App\Domain\Fines\ExerciseReads; // Lire les données filtrées.
use App\Domain\Fines\ExerciseWrites; // Protéger les opérations sensibles.
use App\Http\Requests\ExerciseRequest; // Valider les formulaires.
use App\Http\Resources\ExerciseResource; // Signaler les données simulées.
use Illuminate\Support\Facades\DB; // Fermer et tracer ensemble.

// Déléguer les décisions au domaine.
final class ExerciseController
{
    // Partager le contrôle d’accès entre toutes les routes.
    public function __construct(private ExerciseAccess $access) {}

    // Ouvrir une session usager ou administrative.
    public function login(ExerciseRequest $r): ExerciseResource
    {
        // Ne jamais renvoyer le code à usage unique.
        return new ExerciseResource($this->access->login($r->validated('email'), $r->validated('otp'), $r->validated('password', '')));
    }

    // Contrôler le POS ou le jeton d’exercice avant chaque traitement.
    private function member(ExerciseRequest $r): object
    {
        // Le périmètre ne provient jamais des paramètres HTTP.
        return $this->access->authorize($r->user(), (string) $r->header('X-Demo-POS'), $r->operation());
    }

    // Lire la projection autorisée.
    public function read(ExerciseRequest $r, ExerciseReads $service): ExerciseResource
    {
        // Transmettre seulement les données validées.
        return new ExerciseResource($service->run($this->member($r), $r->operation(), $r->validated()));
    }

    // Déléguer la gestion du téléphone au domaine d’authentification.
    public function terminal(ExerciseRequest $r, Terminal $service): ExerciseResource
    {
        // Contrôler la permission avant tout changement de liaison.
        return new ExerciseResource($service->manage($this->member($r), $r->validated('matricule'), $r->validated('action')));
    }

    // Traiter les commandes rejouables.
    public function write(ExerciseRequest $r, ExerciseWrites $service): ExerciseResource
    {
        // Retourner la même référence après une reprise valide.
        return new ExerciseResource(['reference' => $service->run($this->member($r), $r->operation(), $r->route('id'), $r->validated())]);
    }

    // Fermer la session courante de l’exercice.
    public function logout(ExerciseRequest $r): ExerciseResource
    {
        // Identifier le compte avant révocation.
        $m = $this->member($r);
        // Regrouper les effets de déconnexion.
        DB::transaction(function () use ($r, $m): void {
            // Supprimer exclusivement le jeton actif.
            $r->user()->currentAccessToken()->delete();
            // Conserver une trace limitée au compte et à son unité.
            Trace::record('session.closed', $m->user_id, $m->unit_id);
        });

        // Confirmer la fermeture au client.
        return new ExerciseResource(['closed' => true]);
    }
}
