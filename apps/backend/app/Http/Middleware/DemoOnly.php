<?php

namespace App\Http\Middleware;

use App\Models\DemoAgent;
use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

final class DemoOnly
{
    public function handle(Request $request, Closure $next): Response
    {
        abort_unless(DemoAgent::enabled(), 404);
        $request->headers->set('Accept', 'application/json');
        abort_if($request->getQueryString() !== null, 400);
        abort_if($request->isMethod('POST') && ! $request->isJson(), 415);
        $response = $next($request);
        $response->headers->set('Cache-Control', 'no-store, private');

        return $response;
    }
}
