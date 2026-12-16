<?php

namespace Tests\Feature;

use App\Models\DemoAgent;
use Illuminate\Foundation\Testing\DatabaseTransactions;
use Illuminate\Support\Facades\Artisan;
use Illuminate\Support\Facades\Auth;
use Tests\TestCase;

final class DemoSessionTest extends TestCase
{
    use DatabaseTransactions;

    private const URL = '/api/v1/demo/agent/session';

    private function provision(): array
    {
        config(['nzila.demo' => true]);
        $this->assertSame(0, Artisan::call('nzila:demo-agent'));

        return json_decode(Artisan::output(), true, flags: JSON_THROW_ON_ERROR);
    }

    private function login(array $account): string
    {
        return $this->postJson(self::URL, array_diff_key($account, ['pos' => true]), ['X-Demo-POS' => $account['pos']])
            ->assertOk()->assertJsonPath('demo', true)->assertJsonStructure(['expires_at', 'token'])->json('token');
    }

    private function headers(string $token, string $pos): array
    {
        Auth::forgetGuards();

        return ['Authorization' => 'Bearer '.$token, 'X-Demo-POS' => $pos];
    }

    public function test_disabled_and_production_are_closed(): void
    {
        config(['nzila.demo' => false]);
        $this->postJson(self::URL)->assertNotFound();
        $this->get(self::URL)->assertNotFound();
        $this->assertSame(1, Artisan::call('nzila:demo-agent'));
        config(['nzila.demo' => true]);
        $this->app['env'] = 'production';
        $this->postJson(self::URL)->assertNotFound();
        $this->get(self::URL)->assertNotFound();
        $this->assertSame(1, Artisan::call('nzila:demo-agent'));
    }

    public function test_pos_is_required_for_login_and_profile_and_logout_revokes_token(): void
    {
        $agent = $this->provision();
        $other = $this->provision();
        $this->get(self::URL)->assertUnauthorized();
        $body = array_diff_key($agent, ['pos' => true]);
        $this->postJson(self::URL, $body)->assertUnauthorized();
        $this->postJson(self::URL, $body, ['X-Demo-POS' => $other['pos']])->assertUnauthorized();
        $token = $this->login($agent);
        $this->getJson(self::URL, $this->headers($token, $other['pos']))->assertForbidden();
        $this->getJson(self::URL, $this->headers($token, $agent['pos']))->assertExactJson(['data' => ['demo' => true, 'matricule' => $agent['matricule']]]);
        $this->deleteJson(self::URL, [], $this->headers($token, $agent['pos']))->assertNoContent();
        $this->getJson(self::URL, $this->headers($token, $agent['pos']))->assertUnauthorized();
    }

    public function test_rotation_expiry_and_suspension(): void
    {
        $agent = $this->provision();
        $first = $this->login($agent);
        $second = $this->login($agent);
        $this->getJson(self::URL, $this->headers($first, $agent['pos']))->assertUnauthorized();
        $this->travel(61)->minutes();
        $this->getJson(self::URL, $this->headers($second, $agent['pos']))->assertUnauthorized();
        $third = $this->login($agent);
        DemoAgent::where('matricule', $agent['matricule'])->update(['active' => false]);
        $this->getJson(self::URL, $this->headers($third, $agent['pos']))->assertForbidden();
        $this->postJson(self::URL, array_diff_key($agent, ['pos' => true]), ['X-Demo-POS' => $agent['pos']])->assertUnauthorized();
    }

    public function test_validation_wrong_password_and_throttling(): void
    {
        $agent = $this->provision();
        $this->postJson(self::URL)->assertUnprocessable();
        for ($i = 0; $i < 6; $i++) {
            $this->postJson(self::URL, ['matricule' => $agent['matricule'], 'password' => 'wrong'], ['X-Demo-POS' => $agent['pos']])
                ->assertStatus($i < 5 ? 401 : 429);
        }
    }
}
