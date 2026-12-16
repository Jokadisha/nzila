<?php

namespace App\Http\Controllers\Api\V1;

use App\Domain\Auth\OpenDemoSession;
use App\Http\Requests\DemoLoginRequest;
use App\Http\Resources\DemoAgentResource;
use App\Models\DemoAgent;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Http\Response;
use Illuminate\Support\Facades\Gate;

final class DemoSessionController
{
    public function store(DemoLoginRequest $request, OpenDemoSession $login): JsonResponse
    {
        $token = $login->run($request->validated('matricule'), $request->validated('password'), (string) $request->header('X-Demo-POS'));

        return response()->json([
            'demo' => true,
            'token' => $token->plainTextToken,
            'expires_at' => $token->accessToken->expires_at,
        ]);
    }

    public function show(Request $request): DemoAgentResource
    {
        return new DemoAgentResource($this->authorizedAgent($request));
    }

    public function destroy(Request $request): Response
    {
        $this->authorizedAgent($request);
        $request->user()->currentAccessToken()->delete();

        return response()->noContent();
    }

    private function authorizedAgent(Request $request): DemoAgent
    {
        $agent = DemoAgent::where('user_id', $request->user()->getKey())->first();
        abort_if($agent === null, 403);
        Gate::authorize('access', [$agent, (string) $request->header('X-Demo-POS')]);

        return $agent;
    }
}
