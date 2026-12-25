<?php

use Illuminate\Database\Migrations\Migration; // Versionner la liaison mobile.
use Illuminate\Database\Schema\Blueprint; // Décrire les contraintes.
use Illuminate\Support\Facades\Schema; // Appliquer la migration PostgreSQL.

// Associer un certificat actif au maximum à chaque agent.
return new class extends Migration
{
    // Conserver tous les comptes existants.
    public function up(): void
    {
        // Isoler les affectations des mots de passe.
        Schema::create('demo_terminals', function (Blueprint $table): void {
            // Utiliser le compte unique du POS comme clé primaire.
            $table->foreignId('user_id')->primary()->constrained('demo_agents', 'user_id')->restrictOnDelete();
            // Empêcher le partage simultané d’un certificat.
            $table->string('fingerprint', 64)->nullable()->unique();
            // Conserver seulement le hachage du code d’activation.
            $table->string('challenge')->nullable();
            // Fermer la fenêtre d’activation en UTC.
            $table->timestampTz('deadline')->nullable();
            // Limiter la durée d’autorisation du terminal.
            $table->timestampTz('expires_at')->nullable();
            // Refuser par défaut les appareils inconnus.
            $table->string('state', 16)->default('revoked');
            // Dater chaque changement de statut.
            $table->timestampTz('updated_at');
        });
    }

    // Ne retirer que les affectations de test lors du retour arrière.
    public function down(): void
    {
        // Préserver agents, avis et journal.
        Schema::dropIfExists('demo_terminals');
    }
};
