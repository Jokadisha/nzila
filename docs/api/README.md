# API v1

Ouvrir [OpenAPI](../../packages/api_contracts/openapi.yaml) dans Swagger Editor. GET /api/v1/health mesure le processus. GET /api/v1/ready appelle SELECT 1 et vérifie Redis. Une panne renvoie 503 avec error.code et error.message. Les sondes publiques ne révèlent aucun identifiant. Elles ne certifient ni les migrations ni le fonctionnement des workers. Les prochaines routes métier nécessiteront une mise à jour de la liste autorisée Nginx.
