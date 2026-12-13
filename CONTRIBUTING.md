# Contributions

Créer une branche à partir de main et proposer des commits Conventional Commits par changement cohérent. Décrire la vérification et tout risque de migration dans la PR.

Depuis apps/agent_mobile, lancer après résolution des dépendances

```sh
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
flutter build apk --debug
```

Sur une pile de développement migrée et dédiée aux tests, depuis la racine

```sh
docker compose exec nzila-app composer validate --strict
docker compose exec nzila-app composer audit
docker compose exec nzila-app vendor/bin/pint --test
docker compose exec nzila-app vendor/bin/phpstan analyse --memory-limit=512M
docker compose exec -e APP_ENV=testing nzila-app vendor/bin/phpunit
```

Les tests d’intégration utilisent la base et Redis configurés dans cette pile. La CI utilise ses propres volumes éphémères. Pour mettre à jour une dépendance, examiner et commiter le verrou correspondant.
