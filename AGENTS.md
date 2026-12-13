# Conventions NZILA

- Lire les instructions du dossier cible, contrôler le diff et préserver les changements locaux. Travailler sur une branche et ne jamais publier sur main directement.
- Un écran par fichier dans apps/agent_mobile/lib/features. Réutiliser widgets et theme. Conserver le canal Android, les identifiants et les assets.
- Documenter le contrat OpenAPI avant toute route /api/v1. Isoler les règles dans le domaine qui les possède. Ajouter Form Requests, Resources et Policies aux endpoints métier.
- Garder UTC, contraintes SQL, transactions, montants entiers ou décimaux exacts, journal d’audit et clés d’idempotence pour les écritures sensibles.
- Interdire secrets, données personnelles dans les logs et règles légales inventées. Garder les simulations identifiables.
- Exécuter les contrôles de CONTRIBUTING.md et indiquer les vérifications impossibles. Aucun déploiement sans accord.
