<?php

use Illuminate\Database\Migrations\Migration; // Versionner le schéma.
use Illuminate\Database\Schema\Blueprint; // Décrire les colonnes.
use Illuminate\Support\Facades\DB; // Ajouter les règles PostgreSQL.
use Illuminate\Support\Facades\Schema; // Appliquer les contraintes.

// Installer le modèle isolé du démonstrateur.
return new class extends Migration
{
    // Construire les tables dans l’ordre des références.
    public function up(): void
    {
        // Unité de démonstration, frontière des données pour chaque exercice. Le territoire est fixé à la création.
        Schema::create('demo_units', function (Blueprint $table): void {
            // Clé primaire interne.
            $table->id();
            // Institution fictive.
            $table->string('organization');
            // Zone fictive de compétence.
            $table->string('territory');
            // Référence publique unique de l’unité.
            $table->string('code')->unique();
        });
        // Une affectation par compte. Seule la console locale crée les identités fictives. Les rôles sont définis en PHP et tout rôle inconnu est refusé.
        Schema::create('demo_members', function (Blueprint $table): void {
            // Compte unique de cette affectation.
            $table->foreignId('user_id')->primary()->constrained('users')->restrictOnDelete();
            // Unité qui détermine aussi le territoire.
            $table->foreignId('unit_id')->index()->constrained('demo_units')->restrictOnDelete();
            // Profil attribué pour ce scénario.
            $table->string('role');
            // Activer ou suspendre la participation.
            $table->boolean('active');
            // Empreinte du code de test, jamais exposée par HTTP.
            $table->string('otp_hash')->nullable();
            // Échéance UTC du code à usage unique.
            $table->timestampTz('otp_until')->nullable();
        });
        // Permis et véhicule préaffectés à un conducteur fictif. La plaque seule ne donne aucun accès. La démo limite chaque conducteur à un véhicule.
        Schema::create('demo_drivers', function (Blueprint $table): void {
            // Clé primaire du conducteur.
            $table->id();
            // Titulaire préaffecté du compte usager.
            $table->foreignId('user_id')->unique()->constrained('users')->restrictOnDelete();
            // Unité de l’exercice.
            $table->foreignId('unit_id')->index()->constrained('demo_units')->restrictOnDelete();
            // Référence fictive du permis.
            $table->string('license')->unique();
            // Plaque du véhicule simulé.
            $table->string('plate')->unique();
        });
        // Catalogue fictif partagé entre les exercices. Aucun barème officiel.
        Schema::create('demo_offenses', function (Blueprint $table): void {
            // Code stable de la simulation.
            $table->string('code')->primary();
            // Libellé de test.
            $table->string('label');
            // Montant de test en francs congolais entiers.
            $table->bigInteger('amount');
        });
        // Avis simulé confirmé par le serveur. Le prix et le libellé sont figés lors de l’émission.
        Schema::create('demo_fines', function (Blueprint $table): void {
            // Référence publique et clé primaire.
            $table->uuid('id')->primary();
            // Unité émettrice et territoire associé.
            $table->foreignId('unit_id')->index()->constrained('demo_units')->restrictOnDelete();
            // Compte du verbalisateur.
            $table->foreignId('agent_id')->index()->constrained('users')->restrictOnDelete();
            // Conducteur contrôlé.
            $table->foreignId('driver_id')->index()->constrained('demo_drivers')->restrictOnDelete();
            // Somme des lignes en CDF entiers.
            $table->bigInteger('total');
            // Confirmation serveur en UTC.
            $table->timestampTz('created_at')->useCurrent();
        });
        // Détail historique de chaque avis. La paire avis et code est unique.
        Schema::create('demo_fine_items', function (Blueprint $table): void {
            // Identifiant interne.
            $table->id();
            // Avis parent.
            $table->foreignUuid('fine_id')->index()->constrained('demo_fines')->restrictOnDelete();
            // Code du catalogue à l’émission.
            $table->string('code');
            // Libellé figé.
            $table->string('label');
            // Prix figé en CDF entiers.
            $table->bigInteger('amount');
        });
        // Une intention par avis. La confirmation simulée vient de la console locale et ne constitue aucun encaissement bancaire.
        Schema::create('demo_payments', function (Blueprint $table): void {
            // Référence de paiement fictive.
            $table->uuid('id')->primary();
            // Avis à régler, une seule intention permise.
            $table->foreignUuid('fine_id')->unique()->constrained('demo_fines')->restrictOnDelete();
            // Somme copiée du serveur en CDF.
            $table->bigInteger('amount');
            // Ouverture de l’intention.
            $table->timestampTz('created_at')->useCurrent();
            // Horodatage de confirmation simulée, vide en attente.
            $table->timestampTz('confirmed_at')->nullable();
        });
        // Recours et signalements fictifs isolés par type. Le premier instructeur habilité prend le dossier. Aucune décision ni clôture.
        Schema::create('demo_cases', function (Blueprint $table): void {
            // Référence du dossier.
            $table->uuid('id')->primary();
            // Avis lié au dossier.
            $table->foreignUuid('fine_id')->index()->constrained('demo_fines')->restrictOnDelete();
            // Compte qui a déposé la demande.
            $table->foreignId('author_id')->index()->constrained('users')->restrictOnDelete();
            // Recours ou signalement.
            $table->string('kind');
            // Motif prédéfini sans texte personnel.
            $table->string('reason');
            // Seul instructeur chargé du dossier après attribution.
            $table->foreignId('assigned_to')->nullable()->constrained('users')->restrictOnDelete();
            // Date de dépôt.
            $table->timestampTz('created_at')->useCurrent();
        });
        // Boîte de réception interne simulée, sans envoi externe.
        Schema::create('demo_notifications', function (Blueprint $table): void {
            // Clé de lecture.
            $table->id();
            // Destinataire exclusif.
            $table->foreignId('user_id')->index()->constrained('users')->restrictOnDelete();
            // Code du message.
            $table->string('event');
            // Objet concerné, lien applicatif polymorphe.
            $table->uuid('reference');
            // Date du message.
            $table->timestampTz('created_at')->useCurrent();
        });
        // Trace des opérations de simulation. Les identifiants internes restent à accès restreint. Aucun secret, plaque, motif ou contenu libre.
        Schema::create('audit_logs', function (Blueprint $table): void {
            // Ordre des événements.
            $table->id();
            // Périmètre du journal, absent pour une session sans unité.
            $table->foreignId('unit_id')->nullable()->index()->constrained('demo_units')->restrictOnDelete();
            // Auteur authentifié ou valeur vide pour la console système.
            $table->foreignId('actor_id')->nullable()->constrained('users')->restrictOnDelete();
            // Action technique ou métier.
            $table->string('event');
            // Objet concerné si disponible, sans clé étrangère polymorphe.
            $table->uuid('reference')->nullable();
            // Corrélation avec la requête ou commande.
            $table->uuid('request_id')->index();
            // Horodatage PostgreSQL.
            $table->timestampTz('created_at')->useCurrent();
        });
        // Éviter les doublons sur demo_fine_items.
        DB::statement('ALTER TABLE demo_fine_items ADD UNIQUE (fine_id, code)');
        // Éviter les doublons sur demo_cases.
        DB::statement('ALTER TABLE demo_cases ADD UNIQUE (fine_id, kind)');
        // Refuser un montant nul ou négatif sur demo_fines.
        DB::statement('ALTER TABLE demo_fines ADD CHECK (total > 0)');
        // Refuser un montant nul ou négatif sur demo_offenses.
        DB::statement('ALTER TABLE demo_offenses ADD CHECK (amount > 0)');
        // Refuser un montant nul ou négatif sur demo_payments.
        DB::statement('ALTER TABLE demo_payments ADD CHECK (amount > 0)');
        // Refuser un montant nul ou négatif sur demo_fine_items.
        DB::statement('ALTER TABLE demo_fine_items ADD CHECK (amount > 0)');
    }

    // Annuler uniquement sur une base de démonstration jetable.
    public function down(): void
    {
        // Retirer audit_logs avant ses parents.
        Schema::dropIfExists('audit_logs');
        // Retirer demo_notifications avant ses parents.
        Schema::dropIfExists('demo_notifications');
        // Retirer demo_cases avant ses parents.
        Schema::dropIfExists('demo_cases');
        // Retirer demo_payments avant ses parents.
        Schema::dropIfExists('demo_payments');
        // Retirer demo_fine_items avant ses parents.
        Schema::dropIfExists('demo_fine_items');
        // Retirer demo_fines avant ses parents.
        Schema::dropIfExists('demo_fines');
        // Retirer demo_offenses avant ses parents.
        Schema::dropIfExists('demo_offenses');
        // Retirer demo_drivers avant ses parents.
        Schema::dropIfExists('demo_drivers');
        // Retirer demo_members avant ses parents.
        Schema::dropIfExists('demo_members');
        // Retirer demo_units avant ses parents.
        Schema::dropIfExists('demo_units');
    }
};
