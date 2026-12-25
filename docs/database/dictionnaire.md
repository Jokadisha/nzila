# Dictionnaire PostgreSQL de NZILA

Le schéma complet compte 20 tables et 121 colonnes. Les cinq premières migrations du projet créent neuf tables. Laravel ajoute sa table de suivi. Les types et la possibilité de laisser une colonne à NULL ont été relevés sur une base de test migrée. Les dates applicatives suivent UTC. Les colonnes Unix comptent des secondes depuis le 1er janvier 1970 UTC.

## Lecture du parcours E-01

Le matricule permet de retrouver le profil dans `demo_agents`. Son `user_id` mène au compte `users`. Après vérification du mot de passe, du statut et du secret du POS, Sanctum crée une ligne dans `personal_access_tokens`. La déconnexion efface cette ligne et conserve le profil.

Les contraventions, les véhicules et les paiements ne disposent pas encore de tables métier. Redis est un service distinct.

## `users`

Compte Laravel qui porte les identifiants de connexion. L’adresse est unique. Le compte peut exister sans profil agent. Le mot de passe et le jeton de reconnexion restent privés.

| Colonne | Type PostgreSQL | NULL admis | Rôle |
|---|---|---|---|
| `id` | bigint | Non | Clé primaire du compte |
| `name` | character varying | Non | Nom affiché |
| `email` | character varying | Non | Adresse unique du compte |
| `email_verified_at` | timestamp without time zone | Oui | Date de vérification, absente si non vérifiée |
| `password` | character varying | Non | Empreinte du mot de passe |
| `remember_token` | character varying | Oui | Secret de reconnexion persistante de Laravel |
| `created_at` | timestamp without time zone | Oui | Création du compte |
| `updated_at` | timestamp without time zone | Oui | Dernière modification du compte |

## `demo_agents`

Affectation d’un simulateur POS à un compte fictif. La clé étrangère user_id est unique et interdit de supprimer le compte lié. Matricule et empreinte POS sont chacun uniques. Le secret simule un terminal sans prouver son identité matérielle.

| Colonne | Type PostgreSQL | NULL admis | Rôle |
|---|---|---|---|
| `id` | bigint | Non | Clé primaire du profil de simulation |
| `user_id` | bigint | Non | Compte users.id associé exclusivement à ce profil |
| `matricule` | character varying | Non | Identifiant de connexion fictif de 13 caractères |
| `pos_hash` | character | Non | SHA-256 du secret du POS individuel |
| `active` | boolean | Non | Autorise la simulation, désactivée par défaut |
| `created_at` | timestamp with time zone | Oui | Création du profil |
| `updated_at` | timestamp with time zone | Oui | Dernière modification du profil |

## `personal_access_tokens`

Jetons d’accès délivrés par Sanctum. Le couple tokenable_type et tokenable_id est indexé, sans clé étrangère SQL. Pour E-01, le propriétaire est un User. La déconnexion supprime le jeton. Le secret brut est remis à la connexion uniquement.

| Colonne | Type PostgreSQL | NULL admis | Rôle |
|---|---|---|---|
| `id` | bigint | Non | Clé primaire du jeton |
| `tokenable_type` | character varying | Non | Classe du modèle propriétaire |
| `tokenable_id` | bigint | Non | Identifiant du propriétaire dans sa table |
| `name` | text | Non | Nom fonctionnel du jeton, demo-pos pour E-01 |
| `token` | character varying | Non | Empreinte SHA-256 unique du jeton |
| `abilities` | text | Oui | Permissions encodées par Sanctum |
| `last_used_at` | timestamp without time zone | Oui | Dernière utilisation connue |
| `expires_at` | timestamp without time zone | Oui | Échéance indexée, une heure dans la démo |
| `created_at` | timestamp without time zone | Oui | Émission du jeton |
| `updated_at` | timestamp without time zone | Oui | Dernière mise à jour du jeton |

## `password_reset_tokens`

Demandes de réinitialisation de mot de passe. L’adresse est la clé primaire, sans clé étrangère vers users. Laravel prévoit un seul enregistrement par adresse. Aucune route de récupération n’est encore ouverte.

| Colonne | Type PostgreSQL | NULL admis | Rôle |
|---|---|---|---|
| `email` | character varying | Non | Adresse concernée par la réinitialisation |
| `token` | character varying | Non | Empreinte du jeton de récupération |
| `created_at` | timestamp without time zone | Oui | Début de la période de validité |

## `sessions`

Sessions web si le pilote database est activé. Compose utilise array. Le mobile utilise Sanctum. user_id est indexé et facultatif, sans clé étrangère. Protéger les données de session, les adresses et les informations sur le navigateur.

| Colonne | Type PostgreSQL | NULL admis | Rôle |
|---|---|---|---|
| `id` | character varying | Non | Clé primaire de la session |
| `user_id` | bigint | Oui | Compte éventuel d’un utilisateur connecté |
| `ip_address` | character varying | Oui | Adresse réseau du client |
| `user_agent` | text | Oui | Description du client HTTP |
| `payload` | text | Non | État sérialisé de la session |
| `last_activity` | integer | Non | Dernière activité en secondes Unix, indexée pour le nettoyage |

## `operation_receipts`

Protection contre les écritures en double. La combinaison actor_id, operation et key_hash est unique. La clé étrangère vers users interdit la suppression du compte lié. Une reprise identique rend la même référence. Un corps différent entraîne HTTP 409. Ce mécanisme interne ne confirme aucun paiement.

| Colonne | Type PostgreSQL | NULL admis | Rôle |
|---|---|---|---|
| `reference` | uuid | Non | UUID primaire retourné à chaque reprise identique |
| `actor_id` | bigint | Non | Compte users.id à l’origine de l’écriture |
| `operation` | character varying | Non | Nom stable de l’action demandée |
| `key_hash` | character | Non | SHA-256 de la clé UUID normalisée |
| `payload_hash` | character | Non | HMAC-SHA-256 des données canoniques avec la clé applicative |
| `request_id` | uuid | Non | UUID indexé de la première requête pour retrouver sa trace |
| `created_at` | timestamp with time zone | Non | Horodatage attribué par PostgreSQL à l’insertion |

## `jobs`

File de tâches du pilote database. La pile NZILA utilise Redis pour les files actives. Cette table reste disponible pour le pilote SQL. Le contenu sérialisé peut être sensible.

| Colonne | Type PostgreSQL | NULL admis | Rôle |
|---|---|---|---|
| `id` | bigint | Non | Clé primaire de la tâche |
| `queue` | character varying | Non | File indexée que le worker consulte |
| `payload` | text | Non | Commande sérialisée et paramètres de la tâche |
| `attempts` | smallint | Non | Nombre de tentatives de traitement |
| `reserved_at` | integer | Oui | Réservation en secondes Unix, vide si libre |
| `available_at` | integer | Non | Première exécution permise en secondes Unix |
| `created_at` | integer | Non | Mise en file en secondes Unix |

## `job_batches`

Suivi des groupes de tâches Laravel. Les compteurs suivent le traitement d’un lot. Les identifiants des échecs sont sérialisés, sans relation SQL vers failed_jobs. Les options peuvent contenir des données sensibles.

| Colonne | Type PostgreSQL | NULL admis | Rôle |
|---|---|---|---|
| `id` | character varying | Non | Clé primaire du lot |
| `name` | character varying | Non | Nom du groupe de tâches |
| `total_jobs` | integer | Non | Nombre de tâches du lot |
| `pending_jobs` | integer | Non | Tâches encore en attente |
| `failed_jobs` | integer | Non | Nombre de tâches en échec |
| `failed_job_ids` | text | Non | Liste des identifiants des tâches en échec |
| `options` | text | Oui | Paramètres sérialisés du lot |
| `cancelled_at` | integer | Oui | Annulation en secondes Unix |
| `created_at` | integer | Non | Création du lot en secondes Unix |
| `finished_at` | integer | Oui | Achèvement du lot en secondes Unix |

## `failed_jobs`

Diagnostic des tâches déclarées en échec. L’UUID est unique. L’index sur connection, queue et failed_at facilite les recherches par file et période. Restreindre la lecture des exceptions et du contenu. Vérifier les effets déjà produits avant toute relance.

| Colonne | Type PostgreSQL | NULL admis | Rôle |
|---|---|---|---|
| `id` | bigint | Non | Clé primaire de l’échec |
| `uuid` | character varying | Non | Identifiant unique de la tâche échouée |
| `connection` | character varying | Non | Connexion de file utilisée |
| `queue` | character varying | Non | Nom de la file d’origine |
| `payload` | text | Non | Copie sérialisée de la tâche à diagnostiquer |
| `exception` | text | Non | Exception et trace technique potentiellement sensibles |
| `failed_at` | timestamp without time zone | Non | Instant de l’échec fourni par la base |

## `migrations`

Historique technique des migrations appliquées. Laravel crée cette table lui-même avant les migrations du projet. Elle sert à déterminer les fichiers restant à appliquer et les lots à annuler. Une modification manuelle risque de désynchroniser le schéma.

| Colonne | Type PostgreSQL | NULL admis | Rôle |
|---|---|---|---|
| `id` | integer | Non | Clé primaire de l’entrée |
| `migration` | character varying | Non | Nom de la migration sans extension |
| `batch` | integer | Non | Numéro du lot d’exécution |

## Extension du démonstrateur du 18 décembre

Toutes les références SQL ci-dessous interdisent la suppression d’un parent lié. Les dates sont en UTC. Les montants fictifs sont positifs. Les avis acceptent une seule ligne par code et les dossiers un dépôt par type et par avis.

### `demo_units`

Unité de démonstration, frontière des données pour chaque exercice. Le territoire est fixé à la création.

| Colonne | Type et contraintes | Rôle |
|---|---|---|
| `id` | bigserial primary | Clé primaire interne |
| `organization` | string | Institution fictive |
| `territory` | string | Zone fictive de compétence |
| `code` | string unique | Référence publique unique de l’unité |

### `demo_members`

Une affectation par compte. Seule la console locale crée les identités fictives. Les rôles sont définis en PHP et tout rôle inconnu est refusé.

| Colonne | Type et contraintes | Rôle |
|---|---|---|
| `user_id` | bigint → users.id primary | Compte unique de cette affectation |
| `unit_id` | bigint → demo_units.id index | Unité qui détermine aussi le territoire |
| `role` | string | Profil attribué pour ce scénario |
| `active` | boolean | Activer ou suspendre la participation |
| `otp_hash` | string nullable | Empreinte du code de test, jamais exposée par HTTP |
| `otp_until` | timestampTz nullable | Échéance UTC du code à usage unique |

### `demo_drivers`

Permis et véhicule préaffectés à un conducteur fictif. La plaque seule ne donne aucun accès. La démo limite chaque conducteur à un véhicule.

| Colonne | Type et contraintes | Rôle |
|---|---|---|
| `id` | bigserial primary | Clé primaire du conducteur |
| `user_id` | bigint → users.id unique | Titulaire préaffecté du compte usager |
| `unit_id` | bigint → demo_units.id index | Unité de l’exercice |
| `license` | string unique | Référence fictive du permis |
| `plate` | string unique | Plaque du véhicule simulé |

### `demo_offenses`

Catalogue fictif partagé entre les exercices. Aucun barème officiel.

| Colonne | Type et contraintes | Rôle |
|---|---|---|
| `code` | string primary | Code stable de la simulation |
| `label` | string | Libellé de test |
| `amount` | bigInteger | Montant de test en francs congolais entiers |

### `demo_fines`

Avis simulé confirmé par le serveur. Le prix et le libellé sont figés lors de l’émission.

| Colonne | Type et contraintes | Rôle |
|---|---|---|
| `id` | uuid primary | Référence publique et clé primaire |
| `unit_id` | bigint → demo_units.id index | Unité émettrice et territoire associé |
| `agent_id` | bigint → users.id index | Compte du verbalisateur |
| `driver_id` | bigint → demo_drivers.id index | Conducteur contrôlé |
| `total` | bigInteger | Somme des lignes en CDF entiers |
| `created_at` | timestampTz useCurrent | Confirmation serveur en UTC |

### `demo_fine_items`

Détail historique de chaque avis. La paire avis et code est unique.

| Colonne | Type et contraintes | Rôle |
|---|---|---|
| `id` | bigserial primary | Identifiant interne |
| `fine_id` | uuid → demo_fines.id index | Avis parent |
| `code` | string | Code du catalogue à l’émission |
| `label` | string | Libellé figé |
| `amount` | bigInteger | Prix figé en CDF entiers |

### `demo_payments`

Une intention par avis. La confirmation simulée vient de la console locale et ne constitue aucun encaissement bancaire.

| Colonne | Type et contraintes | Rôle |
|---|---|---|
| `id` | uuid primary | Référence de paiement fictive |
| `fine_id` | uuid → demo_fines.id unique | Avis à régler, une seule intention permise |
| `amount` | bigInteger | Somme copiée du serveur en CDF |
| `created_at` | timestampTz useCurrent | Ouverture de l’intention |

| `confirmed_at` | timestampTz nullable | Horodatage de confirmation simulée, vide en attente |

### `demo_cases`

Recours et signalements fictifs isolés par type. Le premier instructeur habilité prend le dossier. Aucune décision ni clôture.

| Colonne | Type et contraintes | Rôle |
|---|---|---|
| `id` | uuid primary | Référence du dossier |
| `fine_id` | uuid → demo_fines.id index | Avis lié au dossier |
| `author_id` | bigint → users.id index | Compte qui a déposé la demande |
| `kind` | string | Recours ou signalement |
| `reason` | string | Motif prédéfini sans texte personnel |
| `assigned_to` | bigint → users.id nullable | Seul instructeur chargé du dossier après attribution |
| `created_at` | timestampTz useCurrent | Date de dépôt |

### `demo_notifications`

Boîte de réception interne simulée, sans envoi externe.

| Colonne | Type et contraintes | Rôle |
|---|---|---|
| `id` | bigserial primary | Clé de lecture |
| `user_id` | bigint → users.id index | Destinataire exclusif |
| `event` | string | Code du message |
| `reference` | uuid | Objet concerné, lien applicatif polymorphe |
| `created_at` | timestampTz useCurrent | Date du message |

### `audit_logs`

Trace des opérations de simulation. Les identifiants internes restent à accès restreint. Aucun secret, plaque, motif ou contenu libre.

| Colonne | Type et contraintes | Rôle |
|---|---|---|
| `id` | bigserial primary | Ordre des événements |
| `unit_id` | bigint → demo_units.id nullable index | Périmètre du journal, absent pour une session sans unité |
| `actor_id` | bigint → users.id nullable | Auteur authentifié ou valeur vide pour la console système |
| `event` | string | Action technique ou métier |
| `reference` | uuid nullable | Objet concerné si disponible, sans clé étrangère polymorphe |
| `request_id` | uuid index | Corrélation avec la requête ou commande |
| `created_at` | timestampTz useCurrent | Horodatage PostgreSQL |

### Extension des avis du 21 décembre

Dans `demo_fines`, `ticket_no` est une identité PostgreSQL bigint unique pour le code-barres du ticket. La référence UUID reste la clé d’accès soumise aux autorisations. `location` est un varchar(160) nullable pour les anciens avis. Le lieu est exigé sur le parcours Agent. Les champs `demo_drivers.plate` et `demo_drivers.license` restent des varchar uniques pour préserver les zéros initiaux. Le jeu local n’atteste aucune immatriculation ni aucun droit de conduire.

### Contrôle documentaire E-03 à E-07

- `demo_drivers.profile` est un instantané JSONB facultatif réservé aux dix dossiers de recette. Il complète la paire unique permis/plaque et la clé d’unité existantes. `identity` décrit le titulaire (portrait JPEG ou PNG facultatif en base64), `permit` les catégories, dates, autorité et restrictions, `vehicle` le véhicule, le propriétaire, la qualité et les pièces, `measures` les mesures éventuelles (type, start, end, authority) et `verification` la source et les anomalies. Traiter ces champs comme sensibles. Aucune photo réelle, sanction ou vérification officielle fournie. Le modèle de test conserve un véhicule par dossier.
- `demo_agents.place` et `detail` sont les deux libellés facultatifs et indissociables du poste de l’agent. Le carrefour de Gombe est un exemple de recette. Sans affectation, le parcours INF est bloqué. PostgreSQL conserve le lieu de l’émission dans `demo_fines.location` même après une mutation.
- Les indicateurs sont calculés sur les avis de l’unité et du dossier. Seules les lignes des douze derniers mois comptent dans le volume annuel. La date de référence est celle de l’émission, faute d’horodatage distinct du constat. Les paiements non confirmés restent dus. Les recours restent ouverts et aucune récidive juridique n’est déduite.

Dans le conteneur de recette nzila-app, exécuter `php artisan nzila:poste MATRICULE "Limete" "Septième rue"` en remplaçant MATRICULE par la référence de l’agent actif. Le poste est relu au prochain contrôle de plaque. Si la mutation intervient entre contrôle et émission, revenir à E-04 et relancer la recherche. Les tickets déjà émis conservent le poste d’origine.

### demo_terminals — liaison entre compte et téléphone de recette

Une ligne par agent. L’absence de ligne interdit la passerelle mobile. Toutes les colonnes temporelles sont en UTC.

| Colonne | Type et usage |
|---|---|
| user_id | bigint, clé primaire et étrangère vers demo_agents.user_id, suppression restreinte |
| fingerprint | varchar(64) unique nullable, SHA-256 hexadécimal du certificat client. Identifiant technique sensible, jamais envoyé à React |
| challenge | varchar(255) nullable, empreinte du code temporaire. Effacée à la consommation ou révocation |
| deadline | timestamptz nullable, expiration du code après dix minutes |
| expires_at | timestamptz nullable, fin de l’autorisation après 90 jours |
| state | varchar(16), pending, active, suspended ou revoked. Un changement révoque les jetons POS |
| updated_at | timestamptz, dernière transition |

Les événements de gestion sont enregistrés dans audit_logs sans code ni empreinte. Les secrets POS et les mots de passe restent distincts.
