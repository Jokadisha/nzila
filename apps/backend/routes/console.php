<?php

use App\Models\DemoAgent; // Profil Eloquent lié à un unique compte et un unique POS simulé.
use App\Models\User; // Compte Laravel propriétaire des jetons Sanctum.
use Illuminate\Support\Facades\Artisan; // Accès aux commandes Laravel.
use Illuminate\Support\Facades\DB; // Exécution des requêtes SQL et transactions.
use Illuminate\Support\Facades\Schedule; // Planification des commandes récurrentes.
use Illuminate\Support\Str; // Utilitaires de génération et de validation des chaînes.

// Collecter les statistiques Horizon toutes les cinq minutes sur un serveur.
Schedule::command('horizon:snapshot')->everyFiveMinutes()->onOneServer();

// Déclarer la création locale d’un profil fictif.
Artisan::command('nzila:demo-agent', function () {
    // Bloquer la création hors du mode démonstration.
    if (! DemoAgent::enabled()) {
        // Informer l’opérateur du refus.
        $this->error('Simulation désactivée.');

        // Signaler l’échec au processus appelant.
        return 1;
    }
    // Générer un matricule distinct des comptes réels.
    $matricule = 'DEMO-'.strtoupper(Str::random(8));
    // Créer un secret de connexion aléatoire.
    $password = Str::random(32);
    // Créer un secret différent pour le simulateur.
    $pos = Str::random(64);
    // Rendre la création du compte et du profil indivisible.
    DB::transaction(function () use ($matricule, $password, $pos): void {
        // Utiliser une adresse fictive et laisser le modèle hacher le mot de passe.
        $user = User::create(['name' => 'Simulation', 'email' => $matricule.'@example.invalid', 'password' => $password]);
        // Préparer le profil individuel.
        $agent = new DemoAgent;
        // Référencer le compte nouvellement créé.
        $agent->user_id = $user->getKey();
        // Enregistrer son identifiant de connexion.
        $agent->matricule = $matricule;
        // Garder uniquement l’empreinte du secret POS.
        $agent->pos_hash = hash('sha256', $pos);
        // Activer ce profil explicitement créé pour le test.
        $agent->active = true;
        // Persister l’affectation individuelle.
        $agent->save();
    });
    // Transmettre les secrets au simulateur par sortie standard sans les journaliser.
    $this->line(json_encode(compact('matricule', 'password', 'pos'), JSON_THROW_ON_ERROR));

    // Confirmer le succès au script appelant.
    return 0;
})->purpose('Créer un agent fictif et son simulateur POS individuel'); // Décrire la commande dans l’aide Artisan.
