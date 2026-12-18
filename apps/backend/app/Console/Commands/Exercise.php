<?php

namespace App\Console\Commands; // Initialisation locale contrôlée.

use App\Domain\Audit\Trace; // Suivre les créations.
use App\Models\DemoAgent; // Affecter un POS par agent.
use App\Models\User; // Stocker les comptes avec mot de passe haché.
use App\Policies\ExercisePolicy; // Maintenir une liste unique de rôles.
use Illuminate\Console\Command; // Exposer uniquement via Artisan.
use Illuminate\Support\Facades\DB; // Créer un jeu cohérent.
use Illuminate\Support\Str; // Produire des identifiants aléatoires.

// Créer une unité fictive indépendante à chaque appel.
final class Exercise extends Command
{
    // Ne prendre aucune donnée personnelle en argument.
    protected $signature = 'nzila:exercise';

    // Expliquer la portée de la commande.
    protected $description = 'Créer une unité fictive et ses identités de test';

    // Remettre les secrets une seule fois sur la sortie locale.
    public function handle(): int
    {
        // Empêcher le provisionnement en production.
        if (! DemoAgent::enabled()) {
            // Signaler le refus au script.
            return self::FAILURE;
        }
        // Annuler toutes les créations en cas d’erreur.
        $data = DB::transaction(function (): array {
            // Séparer les territoires à chaque exercice.
            $code = strtoupper(Str::random(8));
            // Créer l’unité de rattachement des acteurs.
            $unit = DB::table('demo_units')->insertGetId(['organization' => 'NZILA TEST', 'territory' => 'ZONE-'.$code, 'code' => $code]);
            // Initialiser le catalogue commun avec des valeurs sans portée juridique.
            DB::table('demo_offenses')->insertOrIgnore([['code' => 'TEST-A', 'label' => 'Simulation A', 'amount' => 100], ['code' => 'TEST-B', 'label' => 'Simulation B', 'amount' => 250]]);
            // Préparer les coordonnées à transmettre au simulateur.
            $data = ['unit' => $code, 'accounts' => []];
            // Inclure deux citoyens pour tester le cloisonnement.
            foreach ([...array_keys(ExercisePolicy::RIGHTS), 'citizen2'] as $alias) {
                // Attribuer le même profil au second usager.
                $role = $alias === 'citizen2' ? 'citizen' : $alias;
                // Ne jamais utiliser d’adresse réelle.
                $email = $alias.'.'.$code.'@example.invalid';
                // Créer un secret indépendant par compte.
                $password = Str::random(32);
                // Profiter du hachage automatique du modèle.
                $user = User::create(['name' => 'Simulation', 'email' => $email, 'password' => $password]);
                // Fixer le rôle et le périmètre côté serveur.
                DB::table('demo_members')->insert(['user_id' => $user->id, 'role' => $role, 'unit_id' => $unit, 'active' => true]);
                // Journaliser le provisionnement par la console.
                Trace::record('account.created', null, $unit);
                // Préparer la preuve de connexion du profil administratif.
                $account = compact('email', 'password');
                // Conserver le protocole E-01 existant.
                if ($role === 'agent') {
                    // Générer un secret indépendant pour le terminal.
                    $pos = Str::random(64);
                    // Respecter le format attendu par E-01.
                    $matricule = 'DEMO-'.$code;
                    // Sauvegarder seulement l’empreinte du terminal.
                    DB::table('demo_agents')->insert(['user_id' => $user->id, 'matricule' => $matricule, 'pos_hash' => hash('sha256', $pos), 'active' => true, 'created_at' => now(), 'updated_at' => now()]);
                    // Remettre les données nécessaires au client de simulation.
                    $account = compact('matricule', 'password', 'pos');
                }
                // Préaffecter les documents sans recherche publique par plaque.
                if ($role === 'citizen') {
                    // Créer un permis et une plaque fictifs uniques.
                    $license = 'L-'.strtoupper(Str::random(10));
                    // Créer une référence véhicule sans identité réelle.
                    $plate = 'P-'.strtoupper(Str::random(10));
                    // Lier le conducteur à son seul compte.
                    DB::table('demo_drivers')->insert(['user_id' => $user->id, 'unit_id' => $unit, 'license' => $license, 'plate' => $plate]);
                    // Le citoyen utilise le code local sans mot de passe.
                    $account = compact('email', 'license', 'plate');
                }
                // Indexer les identités par alias local.
                $data['accounts'][$alias] = $account;
            }

            // Ne livrer le jeu qu’après validation de toutes les écritures.
            return $data;
        });
        // Utiliser une sortie capturée par le simulateur sans journalisation.
        $this->line(json_encode($data, JSON_THROW_ON_ERROR));

        // Confirmer la création au processus appelant.
        return self::SUCCESS;
    }
}
