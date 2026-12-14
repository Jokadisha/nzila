# NZILA Usager

Ouvrir apps/citizen_mobile avec Flutter 3.29.3 et JDK 17. L’identifiant Android cd.nzila.citizen permet une installation séparée de NZILA Agent.

```sh
flutter pub get --enforce-lockfile
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
flutter build apk --debug
flutter run
```

Les écrans U-01 à U-09 sont regroupés par fonctionnalité dans lib/features. Les données sont fictives. Les changements de statut et les pièces jointes restent en mémoire jusqu’à la fermeture de la session. Le sélecteur Android accepte JPEG, PNG ou PDF jusqu’à 5 Mo. Aucun débit, envoi, stockage distant ou rapprochement bancaire réel. Le reçu identifie la simulation locale.

Pour tester les deux parcours sur le même avis, relancer l’application entre paiement et contestation. L’avis déjà contesté donne accès au suivi. Les signalements sont consultables sur leur écran de confirmation uniquement.
