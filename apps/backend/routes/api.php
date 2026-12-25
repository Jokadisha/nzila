<?php

use App\Http\Controllers\Api\V1\DemoSessionController; // Session du POS individuel.
use App\Http\Controllers\Api\V1\ExerciseController; // Opérations de l’exercice.
use App\Http\Controllers\Api\V1\ReadinessController; // Sonde des dépendances.
use App\Http\Middleware\DemoOnly; // Fermeture hors simulation.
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

// Masquer toutes les opérations de l’exercice hors du mode local activé.
Route::middleware(DemoOnly::class)->prefix('v1/demo/exercise')->group(function (): void {
    // Ouvrir une session fictive avec code local.
    Route::post('session', [ExerciseController::class, 'login'])->middleware('throttle:exercise-login')->name('exercise.login');
    // Révoquer la session de l’exercice.
    Route::delete('session', [ExerciseController::class, 'logout'])->middleware('auth:sanctum')->name('exercise.logout');
    // Lire le profil et ses permissions.
    Route::get('profile', [ExerciseController::class, 'read'])->middleware('auth:sanctum')->name('exercise.profile');
    // Contrôler les dépendances techniques.
    Route::get('health', [ExerciseController::class, 'read'])->middleware('auth:sanctum')->name('exercise.health');
    // Réserver la consultation à la console privée de l’unité.
    Route::get('terminals', [ExerciseController::class, 'read'])->middleware('auth:sanctum')->name('exercise.terminals');
    // Limiter les changements de terminal et les créations de codes.
    Route::post('terminals', [ExerciseController::class, 'terminal'])->middleware(['auth:sanctum', 'throttle:10,1'])->name('exercise.manage_terminal');
    // Lister les affectations de l’unité.
    Route::get('members', [ExerciseController::class, 'read'])->middleware('auth:sanctum')->name('exercise.members');
    // Consulter le catalogue fictif en CDF.
    Route::get('offenses', [ExerciseController::class, 'read'])->middleware('auth:sanctum')->name('exercise.catalog');
    // Vérifier le couple permis et plaque et compter les antécédents.
    // Limiter les recherches nominatives au POS authentifié.
    Route::post('controls/permit', [ExerciseController::class, 'read'])->middleware(['auth:sanctum', 'throttle:30,1'])->name('exercise.permit');
    // Vérifier ensuite la paire complète.
    Route::post('controls', [ExerciseController::class, 'read'])->middleware('auth:sanctum')->name('exercise.lookup');
    // Confirmer l’émission avec tarifs serveur.
    Route::post('fines', [ExerciseController::class, 'write'])->middleware('auth:sanctum')->name('exercise.issue');
    // Lister les avis accessibles et leurs lignes.
    Route::get('fines', [ExerciseController::class, 'read'])->middleware('auth:sanctum')->name('exercise.fines');
    // Relire le reçu confirmé avant tout envoi à Android.
    Route::get('fines/{id}', [ExerciseController::class, 'read'])->whereUuid('id')->middleware('auth:sanctum')->name('exercise.receipt');
    // Tracer le résultat d’une impression simulée.
    Route::post('fines/{id}/prints', [ExerciseController::class, 'write'])->whereUuid('id')->middleware('auth:sanctum')->name('exercise.print');
    // Créer une intention de paiement fictive.
    Route::post('fines/{id}/payments', [ExerciseController::class, 'write'])->whereUuid('id')->middleware('auth:sanctum')->name('exercise.pay');
    // Lire les paiements autorisés.
    Route::get('payments', [ExerciseController::class, 'read'])->middleware('auth:sanctum')->name('exercise.payments');
    // Déposer un recours sur son avis.
    Route::post('fines/{id}/appeals', [ExerciseController::class, 'write'])->whereUuid('id')->middleware('auth:sanctum')->name('exercise.appeal');
    // Déposer un signalement confidentiel.
    Route::post('fines/{id}/complaints', [ExerciseController::class, 'write'])->whereUuid('id')->middleware('auth:sanctum')->name('exercise.complaint');
    // Suivre ses propres dossiers.
    Route::get('cases', [ExerciseController::class, 'read'])->middleware('auth:sanctum')->name('exercise.cases');
    // Lister les recours du périmètre.
    Route::get('appeals', [ExerciseController::class, 'read'])->middleware('auth:sanctum')->name('exercise.appeals');
    // Lister les signalements du périmètre.
    Route::get('complaints', [ExerciseController::class, 'read'])->middleware('auth:sanctum')->name('exercise.complaints');
    // Prendre en instruction un recours.
    Route::post('appeals/{id}/assignments', [ExerciseController::class, 'write'])->whereUuid('id')->middleware('auth:sanctum')->name('exercise.claim_appeal');
    // Prendre en instruction un signalement.
    Route::post('complaints/{id}/assignments', [ExerciseController::class, 'write'])->whereUuid('id')->middleware('auth:sanctum')->name('exercise.claim_complaint');
    // Lire sa boîte de réception simulée.
    Route::get('notifications', [ExerciseController::class, 'read'])->middleware('auth:sanctum')->name('exercise.notifications');
    // Lire les traces de son unité.
    Route::get('audit', [ExerciseController::class, 'read'])->middleware('auth:sanctum')->name('exercise.audit');
    // Calculer les indicateurs de son unité.
    Route::get('summary', [ExerciseController::class, 'read'])->middleware('auth:sanctum')->name('exercise.summary');
});
