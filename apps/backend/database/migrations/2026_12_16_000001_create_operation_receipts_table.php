<?php

use Illuminate\Database\Migrations\Migration; // Contrat Laravel de modification du schéma.
use Illuminate\Database\Schema\Blueprint; // Définition des colonnes et contraintes SQL.
use Illuminate\Support\Facades\Schema; // Manipulation du schéma PostgreSQL.

// Décrire la création et le retrait du schéma dans une migration anonyme.
return new class extends Migration
{
    public function up(): void
    {
        // Créer la table pour protection contre les écritures en double.
        Schema::create('operation_receipts', function (Blueprint $table): void {
            // UUID primaire retourné à chaque reprise identique.
            $table->uuid('reference')->primary();
            // Compte users.id à l’origine de l’écriture.
            $table->foreignId('actor_id')->constrained('users')->restrictOnDelete();
            // Nom stable de l’action demandée.
            $table->string('operation', 80);
            // SHA-256 de la clé UUID normalisée.
            $table->char('key_hash', 64);
            // HMAC-SHA-256 des données canoniques avec la clé applicative.
            $table->char('payload_hash', 64);
            // UUID indexé de la première requête pour retrouver sa trace.
            $table->uuid('request_id')->index();
            // Horodatage attribué par PostgreSQL à l’insertion.
            $table->timestampTz('created_at')->useCurrent();
            // Réserver une seule écriture par acteur, opération et clé.
            $table->unique(['actor_id', 'operation', 'key_hash']);
        });
    }

    public function down(): void
    {
        // Supprimer la table operation_receipts uniquement lors du retour arrière.
        Schema::dropIfExists('operation_receipts');
    }
};
