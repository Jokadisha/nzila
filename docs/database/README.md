# PostgreSQL et Redis

PostgreSQL est la référence métier. Stocker en UTC. Utiliser des entiers en unités minimales ou NUMERIC avec devise. Les migrations initiales couvrent comptes, sessions, jobs et tokens Sanctum. Le seeder initial ne crée aucun compte. Examiner `php artisan migrate:status` et `php artisan migrate --pretend` avant migration. Préférer une migration corrective additive. Interdire les suppressions financières arbitraires.

Depuis la racine, avec les services démarrés, sauvegarder dans un emplacement privé hors du dépôt et tester la restauration dans une base neuve.

```sh
umask 077
docker compose exec -T nzila-postgres pg_dump -U nzila -Fc nzila > ../nzila.dump
docker compose exec -T nzila-postgres createdb -U nzila nzila_restore
docker compose exec -T nzila-postgres pg_restore -U nzila -d nzila_restore --exit-on-error < ../nzila.dump
docker compose exec -T nzila-postgres psql -U nzila -d nzila_restore -c 'SELECT count(*) FROM migrations'
```

Chiffrer les sauvegardes et tester régulièrement la reprise. Redis DB 0 porte queues et verrous, DB 1 cache et limitation. AOF et noeviction évitent l’éviction silencieuse des jobs. Prévoir TTL explicite par entrée, invalidation après commit, verrous bornés et surveillance mémoire. En panne, retirer le service du trafic via readiness et réconcilier les opérations sur PostgreSQL avant toute reprise.

Consulter le [dictionnaire des tables et colonnes](dictionnaire.md) pour les relations, les contraintes et les usages.
