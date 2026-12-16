<?php

namespace App\Http; // Regroupement des classes du module Http.

use Illuminate\Http\Request; // Requête HTTP reçue par Laravel.
use Illuminate\Validation\ValidationException; // Détail des champs refusés par la validation.
use Symfony\Component\HttpFoundation\Response; // Réponse HTTP transmise au client.
use Throwable; // Ensemble des exceptions et erreurs PHP.

// Adaptateur des erreurs Laravel pour les clients NZILA.
final class ApiExceptionResponse
{
    // Convertir une exception déjà traitée en réponse publique.
    public function __invoke(Response $response, Throwable $exception, Request $request): Response
    {
        // Ne transformer que les erreurs des routes API.
        if (! $request->is('api/*') || $response->getStatusCode() < 400) {
            // Préserver la réponse d’origine hors de ce périmètre.
            return $response;
        }

        // Conserver le statut HTTP choisi par Laravel.
        $status = $response->getStatusCode();
        // Associer un code stable au message destiné à l’utilisateur.
        [$code, $message] = match ($status) {
            // Demander une authentification valide.
            401 => ['UNAUTHENTICATED', 'Authentification requise.'],
            // Signaler une opération interdite.
            403 => ['FORBIDDEN', 'Accès refusé.'],
            // Masquer les détails de la ressource absente.
            404 => ['NOT_FOUND', 'Ressource introuvable.'],
            // Indiquer que le verbe HTTP est inadapté.
            405 => ['METHOD_NOT_ALLOWED', 'Méthode non autorisée.'],
            // Signaler un conflit, notamment lors d’une reprise incohérente.
            409 => ['CONFLICT', 'Conflit avec l’état actuel.'],
            // Identifier une erreur dans les champs fournis.
            422 => ['VALIDATION_FAILED', 'Données invalides.'],
            // Inviter le client à espacer ses tentatives.
            429 => ['RATE_LIMITED', 'Trop de requêtes.'],
            // Indiquer une indisponibilité temporaire.
            503 => ['UNAVAILABLE', 'Service indisponible.'],
            // Distinguer les erreurs serveur sans correspondance explicite.
            default => $status >= 500
                // Cacher les traces et détails techniques.
                ? ['INTERNAL_ERROR', 'Erreur interne.']
                // Garder le statut des autres refus dans le code client.
                : ['HTTP_'.$status, 'Requête refusée.'],
        };
        // Former le contenu commun de l’erreur.
        $error = compact('code', 'message');
        // Réserver le détail par champ aux erreurs de validation.
        if ($exception instanceof ValidationException && $status === 422) {
            // Conserver un objet JSON même si la liste est vide.
            $error['fields'] = (object) $exception->errors();
        }

        // Encapsuler l’erreur sous la clé attendue par les clients.
        $json = response()->json(['error' => $error], $status);
        // Limiter la copie aux en-têtes HTTP utiles aux clients.
        foreach (['Allow', 'Retry-After', 'WWW-Authenticate', 'X-RateLimit-Limit', 'X-RateLimit-Remaining', 'X-RateLimit-Reset'] as $name) {
            // Éviter de créer un en-tête absent de la réponse initiale.
            if ($response->headers->has($name)) {
                // Préserver toutes les valeurs de l’en-tête.
                $json->headers->set($name, $response->headers->all($name));
            }
        }

        // Renvoyer le contrat JSON uniforme.
        return $json;
    }
}
