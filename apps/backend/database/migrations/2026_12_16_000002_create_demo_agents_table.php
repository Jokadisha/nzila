<?php

use Illuminate\Database\Migrations\Migration; // Contrat Laravel de modification du schéma.
use Illuminate\Database\Schema\Blueprint; // Définition des colonnes et contraintes SQL.
use Illuminate\Support\Facades\Schema; // Manipulation du schéma PostgreSQL.

// Décrire la création et le retrait du schéma dans une migration anonyme.
return new class extends Migration
{
    public function up(): void
    {
        // Créer la table pour affectation d’un simulateur pos à un compte fictif.
        Schema::create('demo_agents', function (Blueprint $table): void {
            // Clé primaire du profil de simulation.
            $table->id();
            // Compte users.id associé exclusivement à ce profil.
            $table->foreignId('user_id')->unique()->constrained()->restrictOnDelete();
            // Identifiant de connexion fictif de 13 caractères.
            $table->string('matricule', 13)->unique();
            // SHA-256 du secret du POS individuel.
            $table->char('pos_hash', 64)->unique();
            // Autorise la simulation, désactivée par défaut.
            $table->boolean('active')->default(false);
            // Suivre la création et la dernière modification.
            $table->timestampsTz();
        });
    }

    public function down(): void
    {
        // Supprimer la table demo_agents uniquement lors du retour arrière.
        Schema::dropIfExists('demo_agents');
    }
};
