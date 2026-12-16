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
        // Créer la table pour compte laravel qui porte les identifiants de connexion.
        Schema::create('users', function (Blueprint $table) {
            // Clé primaire du compte.
            $table->id();
            // Nom affiché.
            $table->string('name');
            // Adresse unique du compte.
            $table->string('email')->unique();
            // Date de vérification, absente si non vérifiée.
            $table->timestamp('email_verified_at')->nullable();
            // Empreinte du mot de passe.
            $table->string('password');
            // Secret de reconnexion persistante de Laravel.
            $table->rememberToken();
            // Suivre la création et la dernière modification.
            $table->timestamps();
        });

        // Créer la table pour demandes de réinitialisation de mot de passe.
        Schema::create('password_reset_tokens', function (Blueprint $table) {
            // Adresse concernée par la réinitialisation.
            $table->string('email')->primary();
            // Empreinte du jeton de récupération.
            $table->string('token');
            // Début de la période de validité.
            $table->timestamp('created_at')->nullable();
        });

        // Créer la table pour sessions web si le pilote database est activé.
        Schema::create('sessions', function (Blueprint $table) {
            // Clé primaire de la session.
            $table->string('id')->primary();
            // Compte éventuel d’un utilisateur connecté.
            $table->foreignId('user_id')->nullable()->index();
            // Adresse réseau du client.
            $table->string('ip_address', 45)->nullable();
            // Description du client HTTP.
            $table->text('user_agent')->nullable();
            // État sérialisé de la session.
            $table->longText('payload');
            // Dernière activité en secondes Unix, indexée pour le nettoyage.
            $table->integer('last_activity')->index();
        });
    }

    /**
     * Annuler cette migration en supprimant ses tables et leur contenu.
     */
    public function down(): void
    {
        // Supprimer la table users uniquement lors du retour arrière.
        Schema::dropIfExists('users');
        // Supprimer la table password_reset_tokens uniquement lors du retour arrière.
        Schema::dropIfExists('password_reset_tokens');
        // Supprimer la table sessions uniquement lors du retour arrière.
        Schema::dropIfExists('sessions');
    }
};
