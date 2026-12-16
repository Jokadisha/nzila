<?php

namespace App\Models; // Regroupement des classes du module Models.

use Illuminate\Database\Eloquent\Attributes\Hidden; // Exclusion des secrets lors de la sérialisation.
use Illuminate\Database\Eloquent\Model; // Base Eloquent pour les lignes PostgreSQL.

/**
 * Profil Eloquent lié à un unique compte et un unique POS simulé.
 *
 * @property int $user_id
 * @property string $matricule
 * @property string $pos_hash
 * @property bool $active
 */
#[Hidden(['pos_hash'])] // Masquer ces secrets dans les réponses sérialisées.
final class DemoAgent extends Model
{
    // Vérifier si le simulateur peut être utilisé dans cet environnement.
    public static function enabled(): bool
    {
        // Exiger à la fois un environnement autorisé et une activation explicite.
        return app()->environment('local', 'testing') && config('nzila.demo') === true;
    }

    // Contrôler l’affectation du terminal au profil actif.
    public function accepts(string $pos): bool
    {
        // Refuser un profil suspendu et comparer les empreintes en temps constant.
        return $this->active && hash_equals($this->pos_hash, hash('sha256', $pos));
    }
}
