<?php

use App\Http\Controllers\Api\V1\DemoSessionController;
use App\Http\Controllers\Api\V1\ReadinessController;
use App\Http\Middleware\DemoOnly;
use Illuminate\Support\Facades\Route;

Route::prefix('v1')->group(function (): void {
    Route::get('health', fn () => response()->json(['status' => 'ok']));
    Route::get('ready', ReadinessController::class);
});

Route::middleware(DemoOnly::class)->prefix('v1/demo/agent')->group(function (): void {
    Route::post('session', [DemoSessionController::class, 'store'])->middleware('throttle:demo-login');
    Route::middleware('auth:sanctum')->group(function (): void {
        Route::get('session', [DemoSessionController::class, 'show']);
        Route::delete('session', [DemoSessionController::class, 'destroy']);
    });
});
