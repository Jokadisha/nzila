# NZILA Agent

Application Flutter de démonstration du terminal agent NZILA à Kinshasa. Le parcours reprend les maquettes E-01 à E-08 : connexion, accueil, contrôle documentaire, recherche véhicule, fiche conducteur, antécédents, qualification et prévisualisation de l’avis. Chaque écran possède son fichier dans `lib/screens/`. Les composants communs sont dans `lib/widgets/` et les styles dans `lib/theme/`. La vérification du permis et la recherche de la plaque de démonstration `2417 BD 01` fonctionnent localement.

## Ouvrir dans Android Studio

Installer Flutter et les plugins Flutter et Dart, puis ouvrir la racine du dépôt. Sélectionner un émulateur Android ou un terminal connecté.

```sh
flutter pub get
flutter run
```

Les champs de démonstration sont préremplis. Le compte `A-0213` et le code `482913` permettent de découvrir l’accueil hors ligne. Les états du terminal sont des données fictives. Cette version ne contacte aucun service d’authentification, registre ou serveur de verbalisation.
