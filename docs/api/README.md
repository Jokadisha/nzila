# API v1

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
