<?php

namespace App\Support;

use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Redis;
use Throwable;

class DependencyCheck
{
    public function ready(): bool
    {
        try {
            DB::select('SELECT 1');
            foreach (['default', 'cache'] as $name) {
                if (! Redis::connection($name)->ping()) {
                    return false;
                }
            }

            return true;
        } catch (Throwable) {
            return false;
        }
    }
}
