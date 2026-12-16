<?php

namespace App\Domain\Auth;

use App\Models\DemoAgent;
use App\Models\User;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Laravel\Sanctum\NewAccessToken;

final class OpenDemoSession
{
    public function run(string $matricule, string $password, string $pos): NewAccessToken
    {
        return DB::transaction(function () use ($matricule, $password, $pos): NewAccessToken {
            $agent = DemoAgent::where('matricule', $matricule)->lockForUpdate()->first();
            $user = $agent ? User::find($agent->user_id) : null;
            if (! $agent || ! $user) {
                Hash::make($password);
                abort(401);
            }
            if (! Hash::check($password, $user->password) || ! $agent->accepts($pos)) {
                abort(401);
            }
            $user->tokens()->where('name', 'demo-pos')->delete();

            return $user->createToken('demo-pos', ['demo:session'], now()->addHour());
        });
    }
}
