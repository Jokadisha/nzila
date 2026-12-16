<?php

use App\Http\Controllers\Api\V1\DemoSessionController; // Point d’entrée HTTP pour la session du simulateur.
use App\Http\Controllers\Api\V1\ReadinessController; // Sonde de disponibilité des dépendances.
use App\Http\Middleware\DemoOnly; // Protection des routes fictives.
use Illuminate\Support\Facades\Route; // Déclaration des routes HTTP.

// Regrouper les sondes sous la version 1.
Route::prefix('v1')->group(function (): void {
    // Confirmer que Laravel répond indépendamment de Redis.
    Route::get('health', fn () => response()->json(['status' => 'ok']));
    // Tester la disponibilité des dépendances.
    Route::get('ready', ReadinessController::class);
});

// Isoler les routes réservées au simulateur agent.
Route::middleware(DemoOnly::class)->prefix('v1/demo/agent')->group(function (): void {
    // Limiter les tentatives avant l’ouverture de session.
    Route::post('session', [DemoSessionController::class, 'store'])->middleware('throttle:demo-login');
    // Exiger Sanctum pour lire ou fermer une session.
    Route::middleware('auth:sanctum')->group(function (): void {
        // Lire le profil lié au jeton.
        Route::get('session', [DemoSessionController::class, 'show']);
        // Révoquer la session du terminal.
        Route::delete('session', [DemoSessionController::class, 'destroy']);
    });
});
