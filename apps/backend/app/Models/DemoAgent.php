<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Attributes\Hidden;
use Illuminate\Database\Eloquent\Model;

/**
 * @property int $user_id
 * @property string $matricule
 * @property string $pos_hash
 * @property bool $active
 */
#[Hidden(['pos_hash'])]
final class DemoAgent extends Model
{
    public static function enabled(): bool
    {
        return app()->environment('local', 'testing') && config('nzila.demo') === true;
    }

    public function accepts(string $pos): bool
    {
        return $this->active && hash_equals($this->pos_hash, hash('sha256', $pos));
    }
}
