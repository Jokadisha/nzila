# NZILA Agent · recette USB

Le client Android debug utilise Laravel, Sanctum, Redis et PostgreSQL par le tunnel USB du poste de test. Les routes locales restent protégées par NZILA_DEMO. Aucun registre officiel, paiement, notification externe ni enrôlement matériel. Les prix sont des données de test. Une plaque ne permet jamais de rattacher seule un conducteur.

## Windows

Installer Docker Desktop en mode Linux, Git, Android SDK, JDK 17 et Flutter 3.29.3 dans un dossier séparé. Garder le port 8080 libre. Dans PowerShell, depuis la racine de cette branche, exécuter les commandes suivantes. Ne pas partager la sortie de la première commande.

~~~powershell
# Construire les services et présenter les identifiants du terminal.
.\infrastructure\scripts\agent-test.ps1
# Utiliser le SDK Android du poste de test.
& C:\Android\Sdk\platform-tools\adb.exe -s 1583415624007758 reverse tcp:8080 tcp:8080
# Entrer dans le projet Flutter.
Set-Location apps\agent_mobile
# Installer les versions validées.
& C:\dev\flutter-nzila\bin\flutter.bat pub get --enforce-lockfile
# Lancer le client debug sur le téléphone autorisé.
& C:\dev\flutter-nzila\bin\flutter.bat run -d 1583415624007758
~~~

Adapter les chemins et le numéro de série si nécessaire. Le script utilise le projet Compose nzila-agent-test et conserve la configuration locale dans %LOCALAPPDATA%\NzilaAgentTest. Protéger agent.env et agent.xml. Le second fichier est chiffré pour ce compte Windows sur cette machine. Relancer le script pour revoir les accès. Après reconnexion USB, rétablir le tunnel. Pour arrêter, utiliser Docker Desktop sur nzila-agent-test sans supprimer ses volumes.

## Recette

1. Saisir matricule, password et pos en E-01. Sans serveur la connexion doit échouer.
2. Saisir CD0000000001 et 0001 ZZ 01. Essayer aussi 0002 ZZ 01 avec le premier permis, ce couple doit être refusé. Les dix paires sont dans [agent-register.json](../backend/database/data/agent-register.json). Chaque objet associe une plaque et un permis sous forme de chaînes pour préserver les zéros. La série ZZ est synthétique. Le masque CD suivi de dix chiffres est une hypothèse de test.
3. Renseigner les deux champs du lieu. Cocher INF-001 et INF-002 pour obtenir 90 000 CDF. Ajouter INF-003 doit bloquer toute confirmation. La décocher puis confirmer une seule fois en E-08.
4. Vérifier le numéro attribué, les lignes, le total et le code-barres Code 39. Sélectionner le service Android du POS compatible ou Enregistrer au format PDF. Contrôler la largeur papier de 58 mm dans le pilote. Le code contient le numéro du ticket sans identité. Le statut Android ne prouve pas la sortie effective du papier.
5. Revenir à l’accueil et demander un duplicata du même avis. Refaire le contrôle et vérifier l’historique.

Pour une installation Linux locale, initialiser .env avec infrastructure/scripts/init-env.sh, exporter NZILA_DEMO=true, lancer docker compose up --build --wait puis exécuter dans nzila-app les commandes php artisan migrate et php artisan nzila:exercise --agent-test une seule fois. Conserver en privé les identifiants générés. Ne jamais exécuter migrate:fresh sur une base à conserver.

## Identifiants courts de test

Depuis la racine Windows de la branche qui contient le back-office, lancer `.\infrastructure\scripts\agent-test.ps1 -Raccourcir` avec le même compte Windows et Docker Desktop démarré. Le script reconstruit aussi le back-office et conserve les volumes. La première conversion remplace le mot de passe et la clé POS de l’agent sauvegardé, révoque ses sessions, puis actualise agent.xml avec DPAPI. Le matricule, les avis et les autres profils restent inchangés. En cas d’interruption après la rotation et avant le remplacement du fichier, relancer la même commande depuis le même compte.

Chaque secret de test contient dix caractères aléatoires sans majuscules. Ils sont distincts du matricule. Ne pas partager la sortie. Les lancements suivants réutilisent les accès courts. Sans l’option, le script conserve les accès existants. Cette fonctionnalité reste réservée au registre isolé de test.
