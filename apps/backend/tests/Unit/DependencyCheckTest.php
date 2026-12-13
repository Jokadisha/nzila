<?php

namespace Tests\Unit;

use App\Support\DependencyCheck;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Redis;
use Tests\TestCase;

class DependencyCheckTest extends TestCase
{
    public function test_failed_redis_ping_prevents_readiness(): void
    {
        DB::shouldReceive('select')->once()->andReturn([]);
        Redis::shouldReceive('connection->ping')->once()->andThrow(new \RuntimeException('unavailable'));
        $this->assertFalse((new DependencyCheck)->ready());
    }
}
