# Conventions NZILA

- Lire les instructions du dossier cible, contrôler le diff et préserver les changements locaux. Travailler sur une branche et ne jamais publier sur main directement.
- Un écran par fichier dans apps/agent_mobile/lib/features. Réutiliser widgets et theme. Conserver le canal Android, les identifiants et les assets.
- Documenter le contrat OpenAPI avant toute route /api/v1. Isoler les règles dans le domaine qui les possède. Ajouter Form Requests, Resources et Policies aux endpoints métier.
- Garder UTC, contraintes SQL, transactions, montants entiers ou décimaux exacts, journal d’audit et clés d’idempotence pour les écritures sensibles.
- Interdire secrets, données personnelles dans les logs et règles légales inventées. Garder les simulations identifiables.
- Exécuter les contrôles de CONTRIBUTING.md et indiquer les vérifications impossibles. Aucun déploiement sans accord.

## Commentaires et données

- Commenter en français chaque ligne de code ajoutée ou modifiée, y compris dans les tests et les scripts. Expliquer le rôle de la ligne, les unités, les contrôles et les conséquences utiles. Placer le commentaire juste avant la ligne quand la syntaxe le permet. Laisser les délimiteurs seuls, les fichiers générés et les dépendances intacts. Pour un format sans commentaires, utiliser un document voisin.
- Pour chaque migration, expliquer chaque table et colonne dans le code et mettre à jour docs/database/dictionnaire.md avec les clés, les relations réelles, les contraintes, l’usage et les données sensibles. Vérifier le dictionnaire sur PostgreSQL après migration.
