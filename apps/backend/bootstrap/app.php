<?php

use App\Http\ApiExceptionResponse; // Adaptateur des erreurs Laravel pour les clients NZILA.
use App\Http\Middleware\DemoOnly; // Protection des routes fictives.
use App\Http\Middleware\RequestId; // Corrélation des requêtes HTTP et des journaux.
use Illuminate\Contracts\Auth\Middleware\AuthenticatesRequests; // Repère d’ordre des contrôles d’authentification.
use Illuminate\Foundation\Application; // Point de démarrage du framework.
use Illuminate\Foundation\Configuration\Exceptions; // Configuration des réponses en cas d’erreur.
use Illuminate\Foundation\Configuration\Middleware; // Configuration des contrôles avant le traitement HTTP.
use Illuminate\Http\Request; // Requête HTTP reçue par Laravel.

// Fixer la racine de Laravel au dossier backend.
return Application::configure(basePath: dirname(__DIR__))
    // Enregistrer les points d’entrée.
    ->withRouting(
        // Charger les routes HTTP de l’API.
        api: __DIR__.'/../routes/api.php',
        // Charger les commandes et le calendrier Artisan.
        commands: __DIR__.'/../routes/console.php',
        // Servir React sans session Blade ni middleware de formulaire.
        then: static function (): void {
            // Conserver les routes administratives hors du préfixe API.
            require base_path('routes/admin.php');
        },
    )
    // Définir l’ordre des contrôles HTTP.
    ->withMiddleware(function (Middleware $middleware): void {
        // Attribuer une référence dès l’entrée dans Laravel.
        $middleware->prepend(RequestId::class);
        // Vérifier le mode démo avant de réclamer un jeton.
        $middleware->prependToPriorityList(AuthenticatesRequests::class, DemoOnly::class);
    })
    // Personnaliser les erreurs de Laravel.
    ->withExceptions(function (Exceptions $exceptions): void {
        // Appliquer le format commun aux erreurs HTTP.
        $exceptions->respond(new ApiExceptionResponse);
        // Préciser quand Laravel doit produire du JSON.
        $exceptions->shouldRenderJsonWhen(
            // Couvrir toutes les routes API même sans en-tête Accept.
            fn (Request $request) => $request->is('api/*') || $request->expectsJson(),
        );
    })->create(); // Construire l’application configurée.
