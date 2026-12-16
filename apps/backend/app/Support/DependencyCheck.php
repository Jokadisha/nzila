<?php

namespace App\Support; // Regroupement des classes du module Support.

use Illuminate\Support\Facades\DB; // Exécution des requêtes SQL et transactions.
use Illuminate\Support\Facades\Redis; // Accès aux connexions Redis configurées.
use Throwable; // Ensemble des exceptions et erreurs PHP.

// Vérification des connexions nécessaires pour servir les clients.
class DependencyCheck
{
    // Contrôler PostgreSQL et les deux connexions Redis.
    public function ready(): bool
    {
        // Isoler les pannes des dépendances de la sonde de vie.
        try {
            // Vérifier un aller-retour SQL sans lire de données métier.
            DB::select('SELECT 1');
            // Tester les connexions Redis principale et de cache.
            foreach (['default', 'cache'] as $name) {
                // Vérifier la réponse Redis sur chaque connexion.
                if (! Redis::connection($name)->ping()) {
                    // Retirer le service du trafic si une connexion échoue.
                    return false;
                }
            }

            // Accepter le trafic après tous les contrôles.
            return true;
        } catch (Throwable) {
            // Intercepter aussi les exceptions réseau ou SQL.
            // Ne révéler aucun détail de connexion au client.
            return false;
        }
    }
}
