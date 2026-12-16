<?php

use Illuminate\Database\Migrations\Migration; // Contrat Laravel de modification du schéma.
use Illuminate\Database\Schema\Blueprint; // Définition des colonnes et contraintes SQL.
use Illuminate\Support\Facades\Schema; // Manipulation du schéma PostgreSQL.

// Décrire la création et le retrait du schéma dans une migration anonyme.
return new class extends Migration
{
    /**
     * Appliquer les créations de tables de cette migration.
     */
    public function up(): void
    {
        // Créer la table pour file de tâches du pilote database.
        Schema::create('jobs', function (Blueprint $table) {
            // Clé primaire de la tâche.
            $table->id();
            // File indexée que le worker consulte.
            $table->string('queue')->index();
            // Commande sérialisée et paramètres de la tâche.
            $table->longText('payload');
            // Nombre de tentatives de traitement.
            $table->unsignedSmallInteger('attempts');
            // Réservation en secondes Unix, vide si libre.
            $table->unsignedInteger('reserved_at')->nullable();
            // Première exécution permise en secondes Unix.
            $table->unsignedInteger('available_at');
            // Mise en file en secondes Unix.
            $table->unsignedInteger('created_at');
        });

        // Créer la table pour suivi des groupes de tâches laravel.
        Schema::create('job_batches', function (Blueprint $table) {
            // Clé primaire du lot.
            $table->string('id')->primary();
            // Nom du groupe de tâches.
            $table->string('name');
            // Nombre de tâches du lot.
            $table->integer('total_jobs');
            // Tâches encore en attente.
            $table->integer('pending_jobs');
            // Nombre de tâches en échec.
            $table->integer('failed_jobs');
            // Liste des identifiants des tâches en échec.
            $table->longText('failed_job_ids');
            // Paramètres sérialisés du lot.
            $table->mediumText('options')->nullable();
            // Annulation en secondes Unix.
            $table->integer('cancelled_at')->nullable();
            // Création du lot en secondes Unix.
            $table->integer('created_at');
            // Achèvement du lot en secondes Unix.
            $table->integer('finished_at')->nullable();
        });

        // Créer la table pour diagnostic des tâches déclarées en échec.
        Schema::create('failed_jobs', function (Blueprint $table) {
            // Clé primaire de l’échec.
            $table->id();
            // Identifiant unique de la tâche échouée.
            $table->string('uuid')->unique();
            // Connexion de file utilisée.
            $table->string('connection');
            // Nom de la file d’origine.
            $table->string('queue');
            // Copie sérialisée de la tâche à diagnostiquer.
            $table->longText('payload');
            // Exception et trace technique potentiellement sensibles.
            $table->longText('exception');
            // Instant de l’échec fourni par la base.
            $table->timestamp('failed_at')->useCurrent();

            // Accélérer la recherche des échecs par connexion, file et date.
            $table->index(['connection', 'queue', 'failed_at']);
        });
    }

    /**
     * Annuler cette migration en supprimant ses tables et leur contenu.
     */
    public function down(): void
    {
        // Supprimer la table jobs uniquement lors du retour arrière.
        Schema::dropIfExists('jobs');
        // Supprimer la table job_batches uniquement lors du retour arrière.
        Schema::dropIfExists('job_batches');
        // Supprimer la table failed_jobs uniquement lors du retour arrière.
        Schema::dropIfExists('failed_jobs');
    }
};
