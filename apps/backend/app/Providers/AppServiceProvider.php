<?php

namespace App\Providers; // Regroupement des classes du module Providers.

use Illuminate\Cache\RateLimiting\Limit; // Plafond de tentatives par période.
use Illuminate\Http\Request; // Requête HTTP reçue par Laravel.
use Illuminate\Support\Facades\RateLimiter; // Enregistrement des limites de requêtes.
use Illuminate\Support\ServiceProvider; // Point d’extension des services Laravel.

// Initialisation des services propres à NZILA.
class AppServiceProvider extends ServiceProvider
{
    /**
     * Point d’extension pour les services du conteneur.
     */
    public function register(): void
    {
        //
    }

    /**
     * Installer les limites de connexion au démarrage.
     */
    public function boot(): void
    {
        // Limiter séparément les essais de code par identité et par adresse.
        RateLimiter::for('exercise-login', fn (Request $r) => [Limit::perMinute(20)->by('exercise-ip:'.$r->ip()), Limit::perMinute(5)->by('exercise-id:'.hash('sha256', is_string($r->input('email')) ? strtolower($r->input('email')) : ''))]);
        // Limiter les tentatives de connexion du POS.
        RateLimiter::for('demo-login', function (Request $request): array {
            // Lire le matricule avant la validation du formulaire.
            $id = $request->input('matricule');

            // Cumuler les plafonds réseau et individuel.
            return [
                // Limiter les tentatives depuis une même adresse IP.
                Limit::perMinute(20)->by('ip:'.$request->ip()),
                // Limiter chaque matricule sans le mettre en clair dans la clé.
                Limit::perMinute(5)->by('agent:'.hash('sha256', is_string($id) ? $id : '')),
            ];
        });
    }
}
