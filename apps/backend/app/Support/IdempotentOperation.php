<?php

namespace App\Support;

use Closure;
use Illuminate\Support\Facades\Context;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;
use InvalidArgumentException;
use Symfony\Component\HttpKernel\Exception\ConflictHttpException;

final class IdempotentOperation
{
    /**
     * Call after authorization. The callback writes on the same connection
     * using the supplied UUID. Never perform external I/O inside it.
     *
     * @param  Closure(string): void  $write
     */
    public function run(int $actorId, string $operation, string $key, string $canonicalPayload, Closure $write): string
    {
        if (! Str::isUuid($key) || ! preg_match('/^[a-z][a-z0-9_.]{0,79}$/D', $operation)) {
            throw new InvalidArgumentException('Invalid operation or idempotency key.');
        }

        $scope = [
            'actor_id' => $actorId,
            'operation' => $operation,
            'key_hash' => hash('sha256', strtolower($key)),
        ];
        $hash = hash_hmac('sha256', $canonicalPayload, app('encrypter')->getKey());

        return DB::transaction(function () use ($scope, $hash, $write): string {
            $reference = (string) Str::uuid();
            $receipts = DB::table('operation_receipts');
            // PostgreSQL waits for a concurrent writer to commit or roll back.
            if ($receipts->insertOrIgnore($scope + [
                'reference' => $reference,
                'request_id' => Context::get('request_id') ?? (string) Str::uuid(),
                'payload_hash' => $hash,
            ])) {
                $write($reference);

                return $reference;
            }

            $receipt = $receipts->where($scope)->firstOrFail();
            if (! hash_equals($receipt->payload_hash, $hash)) {
                throw new ConflictHttpException;
            }

            return $receipt->reference;
        });
    }
}
