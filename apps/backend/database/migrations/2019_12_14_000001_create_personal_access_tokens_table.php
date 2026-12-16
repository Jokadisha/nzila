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
        // Créer la table pour jetons d’accès délivrés par sanctum.
        Schema::create('personal_access_tokens', function (Blueprint $table) {
            // Clé primaire du jeton.
            $table->id();
            // Indexer ensemble la classe et la clé du propriétaire du jeton.
            $table->morphs('tokenable');
            // Nom fonctionnel du jeton, demo-pos pour E-01.
            $table->text('name');
            // Empreinte SHA-256 unique du jeton.
            $table->string('token', 64)->unique();
            // Permissions encodées par Sanctum.
            $table->text('abilities')->nullable();
            // Dernière utilisation connue.
            $table->timestamp('last_used_at')->nullable();
            // Échéance indexée, une heure dans la démo.
            $table->timestamp('expires_at')->nullable()->index();
            // Suivre la création et la dernière modification.
            $table->timestamps();
        });
    }

    /**
     * Annuler cette migration en supprimant ses tables et leur contenu.
     */
    public function down(): void
    {
        // Supprimer la table personal_access_tokens uniquement lors du retour arrière.
        Schema::dropIfExists('personal_access_tokens');
    }
};
