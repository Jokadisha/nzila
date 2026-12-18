# NZILA

Le monorepo contient les applications Android Agent et [Usager](apps/citizen_mobile/README.md) ainsi que le socle API Laravel. Les parcours mobiles fonctionnent en démonstration locale.
[Recette du backend de démonstration et matrice des droits](docs/api/exercice.md) · [Dictionnaire PostgreSQL](docs/database/dictionnaire.md)


## Démarrage local

Avec Git, OpenSSL et Docker Compose v2.39.4, depuis la racine du dépôt sur Linux, macOS ou WSL, exécuter une fois le script de génération des secrets. Il refuse d’écraser un fichier existant.

```sh
./infrastructure/scripts/init-env.sh
docker compose config -q
docker compose up --build --wait
docker compose exec nzila-app php artisan migrate
curl -i http://127.0.0.1:8080/api/v1/health
curl -i http://127.0.0.1:8080/api/v1/ready
docker compose exec nzila-worker php artisan horizon:status
docker compose exec nzila-scheduler php artisan schedule:list
```

Après modification PHP, relancer la construction. Examiner les services avec `docker compose ps` et `docker compose logs --tail 80 nzila-app`. Arrêter avec `docker compose down` pour garder les volumes. Voir [configuration](docs/deployment/README.md), [données](docs/database/README.md), [contrats](docs/api/README.md), [architecture](docs/architecture/README.md) et [sécurité](docs/security/README.md).

## Android

Ouvrir `apps/agent_mobile` dans Android Studio. Utiliser Flutter 3.29.3, Dart 3.7.2, JDK 17, Android SDK 35 et NDK 26.3.11579264 pour reproduire la baseline. Dans ce dossier, exécuter `flutter pub get --enforce-lockfile` puis `flutter run`. [Parcours E-01 à E-09 et impression](apps/agent_mobile/README.md).

Les commandes de qualité figurent dans [CONTRIBUTING.md](CONTRIBUTING.md).
