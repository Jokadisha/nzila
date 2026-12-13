<?php

namespace Tests\Feature;

use App\Support\DependencyCheck;
use Illuminate\Support\Facades\DB;
use Tests\TestCase;

class HealthTest extends TestCase
{
    public function test_real_dependencies_and_schema(): void
    {
        $this->assertSame('pgsql', DB::getDriverName());
        $this->assertTrue(DB::getSchemaBuilder()->hasTable('personal_access_tokens'));
        $this->getJson('/api/v1/ready')->assertOk()->assertExactJson(['status' => 'ready']);
    }

    public function test_failure_is_sanitized_and_liveness_stays_up(): void
    {
        $this->mock(DependencyCheck::class)->shouldReceive('ready')->once()->andReturnFalse();
        $this->getJson('/api/v1/ready')->assertStatus(503)->assertExactJson(['error' => ['code' => 'NOT_READY', 'message' => 'Service indisponible.']]);
        $this->getJson('/api/v1/health')->assertOk()->assertExactJson(['status' => 'ok']);
    }
}
