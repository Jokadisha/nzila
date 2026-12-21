<?php

use Illuminate\Database\Migrations\Migration; // Versionner le format du ticket.
use Illuminate\Support\Facades\DB; // Utiliser une identité PostgreSQL unique.

// Conserver les UUID et les anciennes lignes sans inventer de lieu.
return new class extends Migration
{
    // Définir la référence courte utilisée par le code-barres du ticket.
    public function up(): void
    {
        // L’identité est attribuée en base même en cas d’émissions concurrentes.
        DB::statement('ALTER TABLE demo_fines ADD COLUMN ticket_no bigint GENERATED ALWAYS AS IDENTITY UNIQUE, ADD COLUMN location varchar(160)');
    }

    // Empêcher un retour arrière destructeur après émission de tickets.
    public function down(): void
    {
        // Une base en usage doit recevoir une migration corrective.
        if (DB::table('demo_fines')->exists()) {
            // Protéger les références déjà imprimées.
            throw new RuntimeException('Retour arrière interdit en présence d’avis.');
        }
        // Retirer les champs uniquement de la base vide.
        DB::statement('ALTER TABLE demo_fines DROP COLUMN ticket_no, DROP COLUMN location');
    }
};
