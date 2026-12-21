<?php

use Illuminate\Database\Migrations\Migration; // Étendre les dossiers de recette sans les remplacer.
use Illuminate\Support\Facades\DB; // Conserver les clés existantes sur PostgreSQL.

// Limiter les informations de test aux dix paires déjà attribuées.
return new class extends Migration
{
    // Compléter les installations existantes et préparer les nouvelles.
    public function up(): void
    {
        // Garder la fiche documentaire facultative sur les anciennes unités.
        DB::statement('ALTER TABLE demo_drivers ADD COLUMN profile jsonb');
        // Stocker la commune et le point affectés ensemble par agent.
        DB::statement('ALTER TABLE demo_agents ADD COLUMN place varchar(60), ADD COLUMN detail varchar(96), ADD CONSTRAINT assignment_pair CHECK ((place IS NULL) = (detail IS NULL))');
        // Identifier les unités terrain, sans toucher aux autres scénarios.
        $units = DB::table('demo_units')->where('organization', 'NZILA AGENT TEST')->pluck('id');
        // Réserver le carrefour initial aux agents de cette recette.
        $agents = DB::table('demo_members')->whereIn('unit_id', $units)->where('role', 'agent')->pluck('user_id');
        // Conserver le terminal et le compte en place.
        DB::table('demo_agents')->whereIn('user_id', $agents)->update(['place' => 'Gombe', 'detail' => 'Carrefour du 30 Juin · avenue de la Libération']);
        // Lire uniquement les données synthétiques versionnées.
        $rows = json_decode(file_get_contents(database_path('data/agent-register.json')), true, flags: JSON_THROW_ON_ERROR);
        // Vérifier chaque paire avant enrichissement.
        foreach ($rows as $row) {
            // Ne jamais rattacher un dossier sur la seule plaque.
            DB::table('demo_drivers')->whereIn('unit_id', $units)->where('license', $row['license'])->where('plate', $row['plate'])->update(['profile' => json_encode($row['profile'], JSON_THROW_ON_ERROR)]);
        }
    }

    // Interdire toute perte de dossier ou d’affectation.
    public function down(): void
    {
        // Exiger une correction en avant si la base est utilisée.
        if (DB::table('demo_drivers')->whereNotNull('profile')->exists() || DB::table('demo_agents')->whereNotNull('place')->exists()) {
            // Ne jamais supprimer ces données silencieusement.
            throw new RuntimeException('Des fiches ou affectations existent.');
        }
        // Retirer uniquement les colonnes vides.
        DB::statement('ALTER TABLE demo_agents DROP COLUMN place, DROP COLUMN detail');
        // Préserver les paires permis et plaque.
        DB::statement('ALTER TABLE demo_drivers DROP COLUMN profile');
    }
};
