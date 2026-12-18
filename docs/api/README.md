# API v1


Voir la [recette des 12 profils et des usagers](exercice.md) pour les routes isolées sous /api/v1/demo/exercise.
Ouvrir [OpenAPI](../../packages/api_contracts/openapi.yaml) dans Swagger Editor. GET /api/v1/health mesure le processus. GET /api/v1/ready appelle SELECT 1 et vérifie Redis. Une panne renvoie 503 avec error.code et error.message. Les sondes publiques ne révèlent aucun identifiant. Elles ne certifient ni les migrations ni le fonctionnement des workers. Les prochaines routes métier nécessiteront une mise à jour de la liste autorisée Nginx.

Chaque réponse API traitée par Laravel contient un UUID dans `X-Request-ID`.
Communiquer cet identifiant au support pour retrouver la requête dans les
journaux. Laravel le génère même si le client fournit son propre identifiant.
Il change à chaque tentative et ne sert jamais de clé d’idempotence.
Les refus en amont par Nginx restent en dehors de ce contrat.

Les exceptions HTTP conservent leur statut et les en-têtes de protocole
comme Allow et Retry-After. Utiliser `error.code` pour la logique cliente.
Une validation échouée ajoute `error.fields` avec les messages par champ.
Ne jamais interpoler de données sensibles dans les messages de validation.
Les erreurs internes retournent INTERNAL_ERROR sans trace technique.
Les sondes conservent leurs réponses existantes.

Pour les futures listes, le contrat proposé utilise les ressources paginées
Laravel avec data, links et meta. Documenter et tester les limites de chaque
liste lors de sa création. Aucune collection n’est encore exposée.

## E-01 côté serveur, simulation locale exclusivement

Sur une pile de développement isolée, ajouter `NZILA_DEMO=true` au fichier
.env de la racine puis exécuter depuis la racine avec Python 3 sur l’hôte

```sh
docker compose up --build --wait
docker compose exec -T nzila-app php artisan migrate
docker compose exec -T nzila-app php artisan nzila:demo-agent | python3 infrastructure/scripts/demo-pos.py
```

Si le port diffère, le passer en argument au script. Chaque exécution crée un
compte fictif persistant et un secret individuel. La commande Artisan émet des
identifiants sensibles sur sa sortie standard. Utiliser le tube ci-dessus,
sans journaliser la sortie. Le simulateur contacte uniquement 127.0.0.1.
Repasser NZILA_DEMO à false et recréer les services après la démonstration.
La production force la désactivation. Ne pas réutiliser la base de démonstration.

POST /api/v1/demo/agent/session reçoit matricule et password en JSON avec
X-Demo-POS. GET et DELETE exigent ce même secret et le jeton Bearer.
Une connexion réussie remplace le jeton précédent, valable au plus une heure.
Limites de démonstration par minute sur POST, 5 par matricule et 20 par IP.
Les échecs de connexion renvoient 401, la validation 422, les limites 429,
un profil suspendu ou un mauvais terminal sur une session existante 403.
Les routes désactivées renvoient 404. Aucun secret en URL.
Le secret simule le terminal sans attestation matérielle. Aucune habilitation
de verbalisation n’est accordée. L’écran Flutter reste autonome.
