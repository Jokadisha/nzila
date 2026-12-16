<?php

use App\Models\DemoAgent;
use App\Models\User;
use Illuminate\Support\Facades\Artisan;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schedule;
use Illuminate\Support\Str;

Schedule::command('horizon:snapshot')->everyFiveMinutes()->onOneServer();

Artisan::command('nzila:demo-agent', function () {
    if (! DemoAgent::enabled()) {
        $this->error('Simulation désactivée.');

        return 1;
    }
    $matricule = 'DEMO-'.strtoupper(Str::random(8));
    $password = Str::random(32);
    $pos = Str::random(64);
    DB::transaction(function () use ($matricule, $password, $pos): void {
        $user = User::create(['name' => 'Simulation', 'email' => $matricule.'@example.invalid', 'password' => $password]);
        $agent = new DemoAgent;
        $agent->user_id = $user->getKey();
        $agent->matricule = $matricule;
        $agent->pos_hash = hash('sha256', $pos);
        $agent->active = true;
        $agent->save();
    });
    $this->line(json_encode(compact('matricule', 'password', 'pos'), JSON_THROW_ON_ERROR));

    return 0;
})->purpose('Créer un agent fictif et son simulateur POS individuel');
