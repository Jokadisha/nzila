<?php

namespace Database\Factories; // Regroupement des classes du module Factories.

use App\Models\User; // Compte Laravel propriétaire des jetons Sanctum.
use Illuminate\Database\Eloquent\Factories\Factory; // Base des générateurs de données Eloquent.
use Illuminate\Support\Facades\Hash; // Hachage et vérification des mots de passe.
use Illuminate\Support\Str; // Utilitaires de génération et de validation des chaînes.

/**
 * Générateur de comptes fictifs pour les tests.
 *
 * @extends Factory<User>
 */
class UserFactory extends Factory
{
    /**
     * The current password being used by the factory.
     */
    // Réutiliser l’empreinte entre comptes de test pour accélérer la suite.
    protected static ?string $password;

    /**
     * Préparer un compte vérifié.
     *
     * @return array<string, mixed>
     */
    public function definition(): array
    {
        // Préparer les attributs du compte fictif.
        return [
            // Inventer le nom affiché.
            'name' => fake()->name(),
            // Éviter les collisions sur l’adresse unique.
            'email' => fake()->unique()->safeEmail(),
            // Simuler un compte déjà vérifié.
            'email_verified_at' => now(),
            // Réserver ce mot de passe connu aux tests.
            'password' => static::$password ??= Hash::make('password'),
            // Générer un jeton de reconnexion factice.
            'remember_token' => Str::random(10),
        ];
    }

    /**
     * Produire un compte en attente de vérification.
     */
    public function unverified(): static
    {
        // Proposer une variante du compte de test.
        return $this->state(fn (array $attributes) => [
            // Simuler une adresse encore non vérifiée.
            'email_verified_at' => null,
        ]);
    }
}
