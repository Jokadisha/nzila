# Démonstration locale du backend NZILA

## Lancer la recette

Préparer une copie isolée du dépôt et une base jetable. Installer Python 3 et Docker Compose comme indiqué au [démarrage](../../README.md). Ne jamais utiliser les identités ou les coordonnées d’un citoyen réel. Chaque exécution ajoute deux unités et des comptes fictifs. Les jetons et codes ne sont pas imprimés par la recette.

```sh
# Générer les secrets seulement si le fichier local est absent.
test -f .env || ./infrastructure/scripts/init-env.sh
# Démarrer un projet Compose indépendant sur un port libre.
export COMPOSE_PROJECT_NAME=nzila-exercice NZILA_DEMO=true NZILA_PORT=18080
# Construire le backend et attendre les sondes.
docker compose up --build --wait
# Installer le schéma sur la base de démonstration.
docker compose exec -T nzila-app php artisan migrate
# Vérifier les parcours via HTTP et les commandes locales.
python3 infrastructure/scripts/exercise.py
# Arrêter cet environnement sans détruire de volume.
docker compose down
# Retirer les variables de cette session.
unset COMPOSE_PROJECT_NAME NZILA_DEMO NZILA_PORT
```

Le mode doit être activé explicitement dans un environnement local ou de test. Même avec le drapeau actif, la production renvoie 404. Le script attend un serveur sur 127.0.0.1. Les appels directs à Laravel peuvent utiliser NZILA_NATIVE_TEST=1 depuis apps/backend avec le même environnement que le serveur. La limite de vingt connexions par IP et par minute peut imposer une attente entre deux recettes.

## Scénario et règles de test

1. La commande Artisan `nzila:exercise` crée une institution fictive, une unité, un territoire, douze profils et deux titulaires préaffectés. Elle affiche des secrets en JSON. Préférer la recette qui lit le flux en mémoire. Ne pas copier ces valeurs dans Git, les journaux ou un ticket.
2. Le POS individuel passe par `/api/v1/demo/agent/session` avec le secret X-Demo-POS. Le compte issu de `nzila:demo-agent` reste limité à l’ancien test E-01. Utiliser l’agent créé par l’exercice pour verbaliser.
3. Les autres routes commencent par `/api/v1/demo/exercise/`. Une console locale distincte délivre le code par `nzila:otp {email}`. Il expire après trois minutes et ne sert qu’une fois. POST session reçoit email et otp sous forme de chaînes, plus password pour les profils administratifs. Ce second facteur simulé ne prouve pas la possession d’un appareil réel. Session de trente minutes pour ces comptes et d’une heure pour le POS.
4. Fournir un jeton Bearer à chaque appel protégé. L’agent transmet également X-Demo-POS à chaque requête. Les écritures métier demandent Idempotency-Key au format UUID et un corps JSON, même vide. Réutiliser la même clé et les mêmes données en cas de coupure. Une reprise différente produit 409. Les listes paginées acceptent page et contiennent au plus vingt lignes par page.
5. POST controls vérifie le couple permis et plaque du scénario. Le modèle limite volontairement chaque conducteur à un véhicule. GET offenses fournit deux lignes de test, sans valeur réglementaire. Après confirmation de l’agent, POST fines fige le prix de chaque ligne et renvoie data.reference. GET fines sert à relire les lignes à imprimer. POST fines/{id}/prints trace seulement le résultat déclaré. La réponse du serveur ne garantit aucune sortie papier.
6. Le titulaire ouvre une intention par POST fines/{id}/payments. Seule la console `nzila:simulate-payment {id}` peut la confirmer avec la référence du paiement. Aucun fonds ne circule. Les indicateurs restent en CDF de test. Aucune majoration, aucun délai légal et aucune sanction ne s’appliquent.
7. Le titulaire peut déposer un recours et un signalement par avis, avec des motifs codifiés. Le premier instructeur habilité s’affecte le dossier. Aucun endpoint ne prononce de décision, ne clôture le dossier ni ne modifie la somme. Les messages restent dans GET notifications. Aucun envoi externe.
8. La console locale accepte `nzila:access {code_unité} {id_compte} suspend` et `activate`. Les deux opérations révoquent les jetons et codes en cours. Les identifiants figurent dans GET profile et GET members pour les responsables habilités.

## Permissions de la démonstration

Les unités sont strictement séparées, chaque unité appartient à un territoire fixe. Aucun rôle ne dispose d’un accès global. Tous peuvent consulter leur profil et se déconnecter.

| Profil | Accès supplémentaire |
|---|---|
| Super administrateur | Affectations et journal de son unité |
| Administrateur technique | Disponibilité des services |
| Administrateur fonctionnel | Lecture du catalogue fictif |
| Directeur | Indicateurs agrégés de son unité |
| Superviseur | Membres, avis et indicateurs de son unité |
| Agent | Contrôles, catalogue, émission, ses avis et traces d’impression |
| Finances | Intentions, confirmations simulées et indicateurs |
| Gestionnaire de recours | File des recours disponibles ou attribués à lui, prise en instruction |
| Décisionnaire | Lecture des recours, aucune décision |
| Inspecteur | File des signalements disponibles ou attribués à lui, prise en instruction |
| Auditeur | Journal et indicateurs |
| Support | Disponibilité technique |
| Usager | Ses avis, intentions, dossiers et messages |

Le journal technique est filtré par unité. Il ne constitue pas un registre certifié inviolable. Les accès directs à la base et à la console sont réservés à l’environnement de test. Les identifiants internes restent sensibles. Aucune migration vers la production des données de cet exercice.

## Limites et contrôle de version

Les [contrats OpenAPI](../../packages/api_contracts/openapi.yaml) décrivent les opérations. Les listes sont enveloppées dans data avec items, page, total et last_page. Les applications Flutter fonctionnent encore avec leurs données locales. La recette HTTP remplace les clients pour ce test. Les registres nationaux, les pièces justificatives, la signature juridique, l’authentification institutionnelle, le POS physique, les notifications externes, le rapprochement bancaire et le déploiement réel restent hors de ce scénario.
