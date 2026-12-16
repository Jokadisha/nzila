<?php

namespace App\Models; // Regroupement des classes du module Models.

use Database\Factories\UserFactory; // Générateur de comptes fictifs pour les tests.
use Illuminate\Database\Eloquent\Attributes\Fillable; // Liste des champs modifiables en masse.
use Illuminate\Database\Eloquent\Attributes\Hidden; // Exclusion des secrets lors de la sérialisation.
use Illuminate\Database\Eloquent\Factories\HasFactory; // Accès aux comptes de test via factory().
use Illuminate\Foundation\Auth\User as Authenticatable; // Modèle Laravel qui gère l’identité du compte.
use Illuminate\Notifications\Notifiable; // Gestion des notifications du compte.
use Laravel\Sanctum\HasApiTokens; // Création et consultation des jetons Sanctum.

// Compte Laravel propriétaire des jetons Sanctum.
#[Fillable(['name', 'email', 'password'])] // Limiter les champs acceptés par affectation en masse.
#[Hidden(['password', 'remember_token'])] // Masquer ces secrets dans les réponses sérialisées.
class User extends Authenticatable
{
    /** @use HasFactory<UserFactory> */
    use HasApiTokens, HasFactory, Notifiable; // Ajouter jetons, données de test et notifications au compte.

    /**
     * Convertir les dates et protéger le mot de passe à l’écriture.
     *
     * @return array<string, string>
     */
    protected function casts(): array
    {
        // Définir les conversions automatiques du modèle.
        return [
            // Manipuler la date de vérification comme un objet temporel.
            'email_verified_at' => 'datetime',
            // Hacher le mot de passe lors de son affectation.
            'password' => 'hashed',
        ];
    }
}
