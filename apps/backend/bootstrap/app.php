<?php

use App\Http\ApiExceptionResponse;
use App\Http\Middleware\DemoOnly;
use App\Http\Middleware\RequestId;
use Illuminate\Contracts\Auth\Middleware\AuthenticatesRequests;
use Illuminate\Foundation\Application;
use Illuminate\Foundation\Configuration\Exceptions;
use Illuminate\Foundation\Configuration\Middleware;
use Illuminate\Http\Request;

return Application::configure(basePath: dirname(__DIR__))
    ->withRouting(
        api: __DIR__.'/../routes/api.php',
        commands: __DIR__.'/../routes/console.php',
    )
    ->withMiddleware(function (Middleware $middleware): void {
        $middleware->prepend(RequestId::class);
        $middleware->prependToPriorityList(AuthenticatesRequests::class, DemoOnly::class);
    })
    ->withExceptions(function (Exceptions $exceptions): void {
        $exceptions->respond(new ApiExceptionResponse);
        $exceptions->shouldRenderJsonWhen(
            fn (Request $request) => $request->is('api/*') || $request->expectsJson(),
        );
    })->create();
