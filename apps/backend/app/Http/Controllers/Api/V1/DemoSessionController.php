<?php

namespace App\Http\Controllers\Api\V1; // Regroupement des classes du module V1.

use App\Domain\Auth\OpenDemoSession; // Ouverture transactionnelle de la session fictive E-01.
use App\Http\Requests\DemoLoginRequest; // Validation des identifiants du formulaire E-01.
use App\Http\Resources\DemoAgentResource; // Représentation publique du profil fictif.
use App\Models\DemoAgent; // Profil Eloquent lié à un unique compte et un unique POS simulé.
use Illuminate\Http\JsonResponse; // Réponse HTTP au format JSON.
use Illuminate\Http\Request; // Requête HTTP reçue par Laravel.
use Illuminate\Http\Response; // Réponse HTTP transmise au client.
use Illuminate\Support\Facades\Gate; // Vérification des autorisations par ressource.

// Point d’entrée HTTP pour la session du simulateur.
final class DemoSessionController
{
    // Ouvrir une session avec le formulaire validé.
    public function store(DemoLoginRequest $request, OpenDemoSession $login): JsonResponse
    {
        // Transmettre les champs validés et le secret POS au service de connexion.
        $token = $login->run($request->validated('matricule'), $request->validated('password'), (string) $request->header('X-Demo-POS'), $request->validated('activation', ''));

        // Construire la réponse remise au simulateur.
        return response()->json([
            // Identifier explicitement les données fictives.
            'demo' => true,
            // Remettre le jeton brut uniquement lors de sa création.
            'token' => $token->plainTextToken,
            // Communiquer la limite de validité calculée par le serveur.
            'expires_at' => $token->accessToken->expires_at,
        ]);
    }

    // Lire les données publiques du titulaire.
    public function show(Request $request): DemoAgentResource
    {
        // Filtrer les données du profil après autorisation.
        return new DemoAgentResource($this->authorizedAgent($request));
    }

    // Fermer la session courante.
    public function destroy(Request $request): Response
    {
        // Vérifier le terminal avant de révoquer la session.
        $this->authorizedAgent($request);
        // Supprimer uniquement le jeton présenté.
        $request->user()->currentAccessToken()->delete();

        // Confirmer la déconnexion sans corps HTTP.
        return response()->noContent();
    }

    // Résoudre le profil et vérifier ses droits.
    private function authorizedAgent(Request $request): DemoAgent
    {
        // Limiter la recherche au compte authentifié.
        $agent = DemoAgent::where('user_id', $request->user()->getKey())->first();
        // Refuser les comptes sans profil de simulation.
        abort_if($agent === null, 403);
        // Appliquer la politique de contrôle du jeton et du POS.
        Gate::authorize('access', [$agent, (string) $request->header('X-Demo-POS')]);

        // Fournir le profil autorisé au contrôleur.
        return $agent;
    }
}
