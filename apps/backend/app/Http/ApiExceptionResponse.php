<?php

namespace App\Http;

use Illuminate\Http\Request;
use Illuminate\Validation\ValidationException;
use Symfony\Component\HttpFoundation\Response;
use Throwable;

final class ApiExceptionResponse
{
    public function __invoke(Response $response, Throwable $exception, Request $request): Response
    {
        if (! $request->is('api/*') || $response->getStatusCode() < 400) {
            return $response;
        }

        $status = $response->getStatusCode();
        [$code, $message] = match ($status) {
            401 => ['UNAUTHENTICATED', 'Authentification requise.'],
            403 => ['FORBIDDEN', 'Accès refusé.'],
            404 => ['NOT_FOUND', 'Ressource introuvable.'],
            405 => ['METHOD_NOT_ALLOWED', 'Méthode non autorisée.'],
            409 => ['CONFLICT', 'Conflit avec l’état actuel.'],
            422 => ['VALIDATION_FAILED', 'Données invalides.'],
            429 => ['RATE_LIMITED', 'Trop de requêtes.'],
            503 => ['UNAVAILABLE', 'Service indisponible.'],
            default => $status >= 500
                ? ['INTERNAL_ERROR', 'Erreur interne.']
                : ['HTTP_'.$status, 'Requête refusée.'],
        };
        $error = compact('code', 'message');
        if ($exception instanceof ValidationException && $status === 422) {
            $error['fields'] = (object) $exception->errors();
        }

        $json = response()->json(['error' => $error], $status);
        foreach (['Allow', 'Retry-After', 'WWW-Authenticate', 'X-RateLimit-Limit', 'X-RateLimit-Remaining', 'X-RateLimit-Reset'] as $name) {
            if ($response->headers->has($name)) {
                $json->headers->set($name, $response->headers->all($name));
            }
        }

        return $json;
    }
}
