<?php

namespace Tests\Feature;

use App\Models\User;
use App\Support\IdempotentOperation;
use Illuminate\Foundation\Testing\DatabaseTransactions;
use Illuminate\Support\Facades\Context;
use Illuminate\Support\Str;
use RuntimeException;
use Symfony\Component\HttpKernel\Exception\ConflictHttpException;
use Tests\TestCase;

final class IdempotentOperationTest extends TestCase
{
    use DatabaseTransactions;

    public function test_retry_returns_original_reference_without_repeating_write(): void
    {
        $actor = User::factory()->create();
        $service = new IdempotentOperation;
        $key = (string) Str::uuid();
        Context::add('request_id', $request = (string) Str::uuid());
        $first = $service->run($actor->id, 'test.save', $key, 'a', fn ($id) => $actor->update(['name' => $id]));
        Context::add('request_id', (string) Str::uuid());
        $second = $service->run($actor->id, 'test.save', strtoupper($key), 'a', fn () => self::fail());
        $this->assertSame($first, $second);
        $this->assertSame($first, $actor->refresh()->name);
        $this->assertDatabaseHas('operation_receipts', ['reference' => $first, 'request_id' => $request]);
    }

    public function test_changed_payload_conflicts(): void
    {
        $actor = User::factory()->create();
        $key = (string) Str::uuid();
        $service = new IdempotentOperation;
        $service->run($actor->id, 'test.save', $key, 'a', fn () => null);
        $this->expectException(ConflictHttpException::class);
        $service->run($actor->id, 'test.save', $key, 'b', fn () => self::fail());
    }

    public function test_key_is_scoped_to_actor_and_operation(): void
    {
        $actor = User::factory()->create();
        $other = User::factory()->create();
        $key = (string) Str::uuid();
        $service = new IdempotentOperation;
        $ids = [];
        foreach ([[$actor, 'test.save'], [$other, 'test.save'], [$actor, 'test.cancel']] as [$user, $action]) {
            $ids[] = $service->run($user->id, $action, $key, 'a', fn () => null);
        }
        $this->assertCount(3, array_unique($ids));
    }

    public function test_failure_rolls_back_receipt_and_write_and_allows_retry(): void
    {
        $actor = User::factory()->create();
        $name = $actor->name;
        $key = (string) Str::uuid();
        $service = new IdempotentOperation;
        try {
            $service->run($actor->id, 'test.save', $key, 'a', function () use ($actor) {
                $actor->update(['name' => 'temporary']);
                throw new RuntimeException('rollback');
            });
            self::fail();
        } catch (RuntimeException $e) {
            $this->assertSame('rollback', $e->getMessage());
        }
        $this->assertSame($name, $actor->refresh()->name);
        $this->assertDatabaseMissing('operation_receipts', ['actor_id' => $actor->id]);
        $this->assertTrue(Str::isUuid($service->run($actor->id, 'test.save', $key, 'a', fn () => null)));
    }
}
