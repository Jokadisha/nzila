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
    $password = DemoAgent::testSecret();
    // Créer un secret différent pour le simulateur.
    $pos = DemoAgent::testSecret();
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

// Renouveler uniquement les preuves du terminal de recette sélectionné.
Artisan::command('nzila:agent-reset {matricule}', function () {
    // Lire le matricule fourni par la sauvegarde locale.
    $matricule = $this->argument('matricule');
    // Refuser la production et les identifiants hors format.
    if (! DemoAgent::enabled() || ! is_string($matricule) || ! preg_match('/^DEMO-[A-Z0-9]{8}$/D', $matricule)) {
        // Ne jamais sélectionner un autre compte par défaut.
        return 1;
    }

    // Rendre la rotation et la révocation indivisibles.
    $result = DB::transaction(function () use ($matricule) {
        // Verrouiller le seul terminal actif demandé.
        $agent = DemoAgent::where('matricule', $matricule)->where('active', true)->lockForUpdate()->first();
        // Ne pas recréer de compte absent ou suspendu.
        if (! $agent) {
            // Arrêter sans écriture.
            return null;
        }
        // Contrôler aussi le statut des agents membres d’une unité.
        $member = DB::table('demo_members')->where('user_id', $agent->user_id)->lockForUpdate()->first();
        // Respecter une suspension et les limites du profil.
        if ($member && (! $member->active || $member->role !== 'agent')) {
            // Ne pas réactiver le compte.
            return null;
        }
        // Conserver le compte et ses avis.
        $user = User::findOrFail($agent->user_id);
        // Générer deux secrets indépendants.
        $password = DemoAgent::testSecret();
        // Ne pas dériver la clé du mot de passe.
        $pos = DemoAgent::testSecret();
        // Utiliser le hachage du modèle User.
        $user->password = $password;
        // Enregistrer uniquement le nouveau mot de passe.
        $user->save();
        // Respecter le format de vérification existant du terminal.
        $agent->pos_hash = hash('sha256', $pos);
        // Conserver le matricule et l’affectation.
        $agent->save();
        // Invalider les sessions précédentes du terminal.
        $user->tokens()->where('name', 'demo-pos')->delete();
        // Tracer la rotation sans journaliser les preuves.
        Trace::record('pos.reset', $user->id, $member->unit_id ?? null);

        // Remettre les identifiants au script après validation.
        return compact('matricule', 'password', 'pos');
    });
    // Signaler tout refus au script sans remplacer sa sauvegarde.
    if ($result === null) {
        // Préserver les anciens identifiants.
        return 1;
    }
    // Émettre le résultat uniquement sur la console locale.
    $this->line(json_encode($result, JSON_THROW_ON_ERROR));

    // Confirmer la rotation.
    return 0;
})->purpose('Renouveler les deux secrets d’un agent de test sans changer son matricule');

// Affecter un point de service au seul agent de test choisi par la console.
Artisan::command('nzila:poste {matricule} {lieu} {precision}', function () {
    // Fermer la commande hors environnement isolé.
    if (! DemoAgent::enabled()) {
        // Ne jamais modifier une affectation de production.
        return 1;
    }
    // Nettoyer les espaces extérieurs avant de comparer le reçu.
    $place = trim((string) $this->argument('lieu'));
    // Garder la précision séparée de la commune.
    $detail = trim((string) $this->argument('precision'));
    // Garantir les longueurs PostgreSQL et exclure les caractères de contrôle.
    if ($place === '' || $detail === '' || mb_strlen($place) > 60 || mb_strlen($detail) > 96 || preg_match('/[[:cntrl:]]/', $place.$detail)) {
        // Expliquer le champ invalide sans l’enregistrer.
        $this->error('Lieu et précision obligatoires, sur une ligne de 60 et 96 caractères maximum.');

        // Refuser le poste incomplet.
        return 1;
    }

    // Lier la mutation à la trace dans une seule transaction.
    return DB::transaction(function () use ($place, $detail) {
        // Sérialiser les mutations avec les confirmations de tickets.
        $agent = DemoAgent::where('matricule', $this->argument('matricule'))->where('active', true)->lockForUpdate()->first();
        // Exiger un profil actif du registre mobile.
        $member = $agent ? DB::table('demo_members')->where('user_id', $agent->user_id)->where('active', true)->where('role', 'agent')->first() : null;
        // Refuser une mutation sur un dossier absent ou suspendu.
        if (! $agent || ! $member) {
            // Laisser les autres terminaux intacts.
            return 1;
        }
        // Préserver le compte et les secrets du terminal.
        DB::table('demo_agents')->where('user_id', $agent->user_id)->update(['place' => $place, 'detail' => $detail, 'updated_at' => now()]);
        // Identifier la cible sans journaliser les coordonnées du poste.
        Trace::record('post.assigned.'.$agent->user_id, null, $member->unit_id);

        // Les tickets historiques conservent leur lieu initial.
        return 0;
    });
})->purpose('Affecter un lieu et un carrefour à un agent du registre local');
