<?php

namespace App\Http\Middleware; // Regroupement des classes du module Middleware.

use Closure; // Fonction transmise au traitement suivant.
use Illuminate\Http\Request; // Requête HTTP reçue par Laravel.
use Illuminate\Support\Facades\Context; // Métadonnées partagées avec les journaux.
use Illuminate\Support\Str; // Utilitaires de génération et de validation des chaînes.
use Symfony\Component\HttpFoundation\Response; // Réponse HTTP transmise au client.

// Corrélation des requêtes HTTP et des journaux.
final class RequestId
{
    // Propager une référence unique pour chaque appel API.
    public function handle(Request $request, Closure $next): Response
    {
        // Identifier les requêtes étrangères à l’API.
        if (! $request->is('api/*')) {
            // Les transmettre sans ajouter de métadonnée.
            return $next($request);
        }

        // Créer une référence indépendante de celle fournie par le client.
        $id = (string) Str::uuid();
        // Associer cette référence aux journaux de la requête.
        Context::add('request_id', $id);
        // Laisser le reste de Laravel traiter la demande.
        $response = $next($request);
        // Partager l’identifiant avec le client pour le support.
        $response->headers->set('X-Request-ID', $id);

        // Renvoyer la réponse corrélée.
        return $response;
    }
}
