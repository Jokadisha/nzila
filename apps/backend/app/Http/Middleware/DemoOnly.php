<?php

namespace App\Http\Middleware; // Regroupement des classes du module Middleware.

use App\Models\DemoAgent; // Profil Eloquent lié à un unique compte et un unique POS simulé.
use Closure; // Fonction transmise au traitement suivant.
use Illuminate\Http\Request; // Requête HTTP reçue par Laravel.
use Symfony\Component\HttpFoundation\Response; // Réponse HTTP transmise au client.

// Protection des routes fictives.
final class DemoOnly
{
    // Filtrer les requêtes avant le contrôle Sanctum.
    public function handle(Request $request, Closure $next): Response
    {
        // Masquer le simulateur hors des environnements autorisés.
        abort_unless(DemoAgent::enabled(), 404);
        // Éviter une redirection vers une page de connexion HTML.
        $request->headers->set('Accept', 'application/json');
        // Empêcher le passage des secrets dans les paramètres de l’URL.
        abort_if($request->getQueryString() !== null && ! ($request->isMethod('GET') && $request->is('api/v1/demo/exercise/*') && array_keys($request->query()) === ['page']), 400);
        // Exiger du JSON pour ouvrir une session.
        abort_if($request->isMethod('POST') && ! $request->isJson(), 415);
        // Poursuivre après les contrôles de simulation.
        $response = $next($request);
        // Éviter la mise en cache des identifiants et du profil.
        $response->headers->set('Cache-Control', 'no-store, private');

        // Transmettre la réponse protégée au client.
        return $response;
    }
}
