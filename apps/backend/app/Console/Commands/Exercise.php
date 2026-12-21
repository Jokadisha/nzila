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
    protected $signature = 'nzila:exercise {--agent-test}';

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
        // Réserver les dix couples stables à une unité dédiée.
        $test = $this->option('agent-test');
        // Charger le fichier local uniquement sur demande explicite.
        $rows = $test ? json_decode(file_get_contents(database_path('data/agent-register.json')), true, flags: JSON_THROW_ON_ERROR) : [];
        // Refuser un second chargement sans supprimer les données précédentes.
        if ($test && (count($rows) !== 10 || DB::table('demo_drivers')->whereIn('license', array_column($rows, 'license'))->orWhereIn('plate', array_column($rows, 'plate'))->exists())) {
            // Prévenir toute réaffectation des dossiers.
            $this->error('Registre déjà chargé ou incomplet. Conservez les identifiants initiaux.');

            // Ne jamais écraser les comptes.
            return self::FAILURE;
        }
        // Annuler toutes les créations en cas d’erreur.
        $data = DB::transaction(function () use ($test, $rows): array {
            // Séparer les territoires à chaque exercice.
            $code = strtoupper(Str::random(8));
            // Créer l’unité de rattachement des acteurs.
            $unit = DB::table('demo_units')->insertGetId(['organization' => $test ? 'NZILA AGENT TEST' : 'NZILA TEST', 'territory' => 'ZONE-'.$code, 'code' => $code]);
            // Initialiser le catalogue commun avec des valeurs sans portée juridique.
            DB::table('demo_offenses')->insertOrIgnore([['code' => 'TEST-A', 'label' => 'Simulation A', 'amount' => 100], ['code' => 'TEST-B', 'label' => 'Simulation B', 'amount' => 250]]);
            // Le catalogue de terrain est distinct des deux lignes de la recette historique.
            if ($test) {
                // Insérer une fois les prix d’essai sans écraser une modification locale.
                DB::table('demo_offenses')->insertOrIgnore([
                    // Excès de vitesse du premier palier de test.
                    ['code' => 'INF-001', 'label' => 'Excès de vitesse (palier 1)', 'amount' => 30000],
                    // Franchissement au rouge.
                    ['code' => 'INF-002', 'label' => 'Feu rouge non respecté', 'amount' => 60000],
                    // Conserver le blocage côté serveur tant que l’officier ne peut pas valider.
                    ['code' => 'INF-003', 'label' => 'Défaut d’assurance valide', 'amount' => 80000],
                    // Stationnement.
                    ['code' => 'INF-004', 'label' => 'Stationnement interdit', 'amount' => 25000],
                    // Usage du téléphone.
                    ['code' => 'INF-005', 'label' => 'Usage du téléphone au volant', 'amount' => 40000],
                    // Ceinture.
                    ['code' => 'INF-006', 'label' => 'Défaut de port de ceinture', 'amount' => 20000],
                    // Contrôle technique.
                    ['code' => 'INF-007', 'label' => 'Contrôle technique expiré', 'amount' => 50000],
                ]);
            }
            // Préparer les coordonnées à transmettre au simulateur.
            $data = ['unit' => $code, 'accounts' => []];
            // Conserver la recette historique à deux titulaires hors du parcours Agent.
            $aliases = array_keys(ExercisePolicy::RIGHTS);
            // Compléter les comptes citoyens de ce registre uniquement.
            foreach (range(2, $test ? 10 : 2) as $index) {
                // Chaque dossier est lié à un compte différent.
                $aliases[] = 'citizen'.$index;
            }
            // Avancer au document suivant seulement lors d’une création d’usager.
            $row = 0;
            // Créer les comptes sous une même transaction.
            foreach ($aliases as $alias) {
                // Attribuer le même profil au second usager.
                $role = str_starts_with($alias, 'citizen') ? 'citizen' : $alias;
                // Ne jamais utiliser d’adresse réelle.
                $email = $alias.'.'.$code.'@example.invalid';
                // Créer un secret indépendant par compte.
                $password = $role === 'agent' ? DemoAgent::testSecret() : Str::random(32);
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
                    $pos = DemoAgent::testSecret();
                    // Respecter le format attendu par E-01.
                    $matricule = 'DEMO-'.$code;
                    // Sauvegarder seulement l’empreinte du terminal.
                    DB::table('demo_agents')->insert(['user_id' => $user->id, 'matricule' => $matricule, 'place' => $test ? 'Gombe' : null, 'detail' => $test ? 'Carrefour du 30 Juin · avenue de la Libération' : null, 'pos_hash' => hash('sha256', $pos), 'active' => true, 'created_at' => now(), 'updated_at' => now()]);
                    // Remettre les données nécessaires au client de simulation.
                    $account = compact('matricule', 'password', 'pos');
                }
                // Préaffecter les documents sans recherche publique par plaque.
                if ($role === 'citizen') {
                    // Créer un permis et une plaque fictifs uniques.
                    $license = $rows[$row]['license'] ?? 'L-'.strtoupper(Str::random(10));
                    // Créer une référence véhicule sans identité réelle.
                    $plate = $rows[$row]['plate'] ?? 'P-'.strtoupper(Str::random(10));
                    // Conserver le lien entre la plaque et le permis de la même ligne.
                    // Charger les attributs du dossier sans modifier ses références.
                    $profile = $test ? json_encode($rows[$row]['profile'], JSON_THROW_ON_ERROR) : null;
                    // Passer à la paire suivante.
                    $row++;
                    // Lier le conducteur à son seul compte.
                    DB::table('demo_drivers')->insert(['user_id' => $user->id, 'unit_id' => $unit, 'license' => $license, 'plate' => $plate, 'profile' => $profile]);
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
