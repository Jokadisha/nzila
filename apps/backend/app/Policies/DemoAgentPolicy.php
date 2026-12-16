<?php

namespace App\Policies;

use App\Models\DemoAgent;
use App\Models\User;

final class DemoAgentPolicy
{
    public function access(User $user, DemoAgent $agent, string $pos): bool
    {
        $token = $user->currentAccessToken();

        return ($token->name ?? null) === 'demo-pos'
            && $token->can('demo:session')
            && $agent->user_id === $user->getKey()
            && $agent->accepts($pos);
    }
}
