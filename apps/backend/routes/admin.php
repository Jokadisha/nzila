<?php

use App\Http\Middleware\DemoOnly; // Réserver le portail à la recette.
use Illuminate\Support\Facades\File; // Lire les ressources de la vue.
use Illuminate\Support\Facades\Route; // Déclarer uniquement les ressources prévues.

// Le document de démarrage est public en recette, les données exigent Sanctum.
Route::middleware(DemoOnly::class)->prefix('admin')->group(function (): void {
    // Livrer uniquement les trois fichiers connus de la vue compilée.
    foreach (['/' => 'index.html', 'app.js' => 'app.js', 'app.css' => 'app.css'] as $uri => $name) {
        // Éviter tout paramètre de chemin fourni par le navigateur.
        Route::get($uri, static function () use ($name) {
            // Associer le type exact pour interdire la détection automatique.
            $type = match ($name) {
                // Servir le module React.
                'app.js' => 'text/javascript',
                // Servir le thème.
                'app.css' => 'text/css',
                // Servir le point de montage.
                default => 'text/html',
            };

            // Charger la vue sans moteur Blade.
            return response(File::get(resource_path('admin/dist/'.$name)), 200, [
                // Conserver les accents des libellés.
                'Content-Type' => $type.'; charset=utf-8',
                // Refuser le chargement sous un autre type.
                'X-Content-Type-Options' => 'nosniff',
                // Limiter scripts, styles et API à ce serveur.
                'Content-Security-Policy' => "default-src 'self'; frame-ancestors 'none'; object-src 'none'; base-uri 'none'; form-action 'self'",
            ]);
        });
    }
});
