<?php

use App\Domain\Audit\Trace; // Suivre les changements de statut.
use App\Domain\Payments\SimulatedPayment; // Confirmation financière fictive.
use App\Models\DemoAgent; // Profil du terminal individuel.
use App\Models\User; // Compte de connexion.
use App\Policies\ExercisePolicy; // Limiter la récupération aux profils connus.
use Illuminate\Support\Facades\Artisan; // Déclaration des commandes locales.
use Illuminate\Support\Facades\DB; // Transactions SQL.
use Illuminate\Support\Facades\Schedule; // Planification des tâches.
use Illuminate\Support\Str; // Génération de secrets et contrôle des UUID.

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

// Délivrer un code hors HTTP sur une console de test séparée.
Artisan::command('nzila:otp {email}', function () {
    // Interdire les codes hors de la simulation locale.
    if (! DemoAgent::enabled()) {
        // Retourner un refus sans secret.
        return 1;
    }
    // Trouver le titulaire fictif enregistré par la console.
    $id = User::where('email', $this->argument('email'))->value('id');
    // Générer un code indépendant à huit chiffres.
    $otp = (string) random_int(10000000, 99999999);
    // Remplacer le code précédent uniquement sur un compte actif hors POS.
    $count = DB::table('demo_members')->where('user_id', $id)->where('active', true)->where('role', '!=', 'agent')->update(['otp_hash' => password_hash($otp, PASSWORD_DEFAULT), 'otp_until' => now()->addMinutes(3)]);
    // Refuser les comptes absents ou suspendus.
    if (! $count) {
        // Signaler l’absence de code valide.
        return 1;
    }
    // Remettre le code au seul opérateur de la console.
    $this->line($otp);

    // Signaler le succès.
    return 0;
});

// Confirmer localement une intention fictive sans endpoint public.
Artisan::command('nzila:simulate-payment {id}', function (SimulatedPayment $payments) {
    // Écarter les références invalides et les environnements réels.
    if (! DemoAgent::enabled() || ! Str::isUuid($this->argument('id'))) {
        // Aucun débit ou changement d’état.
        return 1;
    }
    // Afficher explicitement la nature fictive de la confirmation.
    $this->line($payments->confirm($this->argument('id')) ? 'SIMULATION confirmée' : 'SIMULATION déjà confirmée');

    // Une reprise identique est considérée réussie.
    return 0;
});

// Administrer un compte fictif par son unité et son identifiant interne local.
Artisan::command('nzila:access {unit} {user} {state}', function () {
    // Écarter les environnements réels et les valeurs imprévues.
    if (! DemoAgent::enabled() || ! ctype_digit($this->argument('user')) || ! in_array($this->argument('state'), ['suspend', 'activate'], true)) {
        // Refuser avant d’ouvrir une transaction.
        return 1;
    }

    // Modifier le profil et révoquer les sessions de manière atomique.
    return DB::transaction(function () {
        // Chercher la référence publique de l’unité.
        $unit = DB::table('demo_units')->where('code', $this->argument('unit'))->value('id');
        // Convertir uniquement une valeur numérique contrôlée.
        $user = (int) $this->argument('user');
        // Exiger la concordance du compte et de son secteur.
        $member = DB::table('demo_members')->where('unit_id', $unit)->where('user_id', $user)->lockForUpdate()->first();
        // Refuser les comptes hors du jeu de données.
        if (! $member) {
            // Laisser les autres unités intactes.
            return 1;
        }
        // N’activer que sur demande explicite.
        $active = $this->argument('state') === 'activate';
        // Effacer les codes encore en attente à chaque changement.
        DB::table('demo_members')->where('user_id', $user)->update(['active' => $active, 'otp_hash' => null, 'otp_until' => null]);
        // Fermer aussi le parcours E-01 en cas de suspension.
        DB::table('demo_agents')->where('user_id', $user)->update(['active' => $active, 'updated_at' => now()]);
        // Invalider les jetons existants même après réactivation.
        User::findOrFail($user)->tokens()->delete();
        // La console est l’auteur système et la référence interne désigne la cible.
        Trace::record('account.'.$this->argument('state').'.'.$user, null, $unit);

        // Confirmer la réussite de la modification.
        return 0;
    });
});

// Récupérer un profil de recette dont le script Agent n’a pas conservé les accès.
Artisan::command('nzila:admin-reset {role}', function () {
    // Sélectionner un rôle connu, jamais une identité mobile.
    $role = $this->argument('role');
    // Interdire cette opération hors du registre de test et pour les terminaux.
    if (! DemoAgent::enabled() || ! is_string($role) || ! isset(ExercisePolicy::RIGHTS[$role]) || in_array($role, ['citizen', 'agent'], true)) {
        // Ne rien changer en cas de doute.
        return 1;
    }

    // Ne modifier qu’un compte explicitement choisi dans l’unité du script.
    $result = DB::transaction(function () use ($role) {
        // Identifier le registre des dix dossiers, sans toucher aux unités ordinaires.
        $unit = DB::table('demo_units')->where('organization', 'NZILA AGENT TEST')->sole();
        // Interdire la récupération des comptes suspendus.
        $member = DB::table('demo_members')->where('unit_id', $unit->id)->where('active', true)->where('role', $role)->lockForUpdate()->sole();
        // Charger le compte déjà rattaché sans créer de privilège.
        $user = User::findOrFail($member->user_id);
        // Produire un nouveau secret remis exclusivement à la console.
        $password = Str::random(32);
        // Utiliser le hachage du modèle User.
        $user->password = $password;
        // Persister la rotation.
        $user->save();
        // Invalider les sessions et les seconds facteurs précédents.
        $user->tokens()->delete();
        // Exiger un nouveau code depuis la console distincte.
        DB::table('demo_members')->where('user_id', $member->user_id)->update(['otp_hash' => null, 'otp_until' => null]);
        // Ne journaliser aucun secret.
        Trace::record('account.reset.'.$member->user_id, null, $unit->id);

        // Ne retourner le secret qu’après validation de la transaction.
        return ['email' => $user->email, 'password' => $password];
    });
    // Transmettre uniquement les deux champs de connexion.
    $this->line(json_encode($result, JSON_THROW_ON_ERROR));

    // Confirmer la fin de l’opération.
    return 0;
})->purpose('Renouveler le mot de passe et révoquer les sessions du profil administratif du registre Agent de test');
