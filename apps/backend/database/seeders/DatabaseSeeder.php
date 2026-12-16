<?php

namespace Database\Seeders; // Regroupement des classes du module Seeders.

use Illuminate\Database\Console\Seeds\WithoutModelEvents; // Désactivation des événements pendant le peuplement.
use Illuminate\Database\Seeder; // Base de l’initialisation des données.

// Initialisation sans identifiant prédéfini.
class DatabaseSeeder extends Seeder
{
    use WithoutModelEvents; // Éviter les événements métier lors du peuplement.

    /**
     * Garder la base vide de tout compte par défaut.
     * Point d’entrée pour les données initiales autorisées.
     */
    public function run(): void
    {
        // Ne créer aucun compte par défaut, même en démonstration.
    }
}
