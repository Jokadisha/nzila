<?php

namespace App\Http\Controllers\Api\V1;

use App\Support\DependencyCheck;
use Illuminate\Http\JsonResponse;

final class ReadinessController
{
    public function __invoke(DependencyCheck $check): JsonResponse
    {
        if (! $check->ready()) {
            return response()->json(['error' => ['code' => 'NOT_READY', 'message' => 'Service indisponible.']], 503);
        }

        return response()->json(['status' => 'ready']);
    }
}
