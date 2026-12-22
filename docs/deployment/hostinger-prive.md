# NZILA sur Hostinger · recette privée HTTPS

Ce guide suppose Ubuntu avec Docker Engine maintenu (28 ou supérieur), Compose v2, Python 3, OpenSSL, SSH et un compte administrateur du VPS. Les commandes VPS supposent le compte root. Ne pas réinstaller un VPS existant. Vérifier la sauvegarde et les ressources avant de lancer les compilations. Un KVM1 partagé avec n8n peut manquer de mémoire. Ne pas arrêter les autres projets pour faire de la place.

La pile est réservée aux dossiers fictifs, avec NZILA_DEMO=true, APP_ENV=local et APP_DEBUG=false. Les routes du démonstrateur sont volontairement fermées en production. Ne pas rendre ces routes publiques. Tailscale Serve publie le site et l’API uniquement dans le réseau privé autorisé. Le téléphone et le PC qui consulte le back-office doivent utiliser Tailscale. Ne pas activer Funnel. N’autoriser que les appareils de test, avec un compte protégé par MFA. Vérifier les règles d’accès, en particulier sur un réseau partagé. Le certificat peut rendre public le nom DNS du VPS dans les journaux de transparence. Choisir un nom sans information sensible.

## 1. Contrôles dans hPanel → VPS → Gérer → Terminal du navigateur

~~~bash
# Vérifier le système et les capacités disponibles.
cat /etc/os-release
# Vérifier Docker et le module Compose.
docker version
docker compose version
# Identifier les projets existants sans modifier leurs services.
docker compose ls
# Vérifier la mémoire disponible.
free -h
# Vérifier l’espace de stockage.
df -h /
# Vérifier que le port local choisi est libre.
ss -lnt | grep ':18080 ' || true
~~~

Si 18080 est occupé, choisir un autre port libre et le substituer partout. Conserver le pare-feu Hostinger, les ports des applications existantes et l’accès SSH. Ne pas ouvrir de port public pour NZILA, Redis, PostgreSQL ou PHP-FPM. N’ajouter aucune règle Traefik ou Nginx publique pour ce projet.

## 2. Installer Tailscale sur le VPS

Si Tailscale est déjà installé, vérifier le compte et la configuration avant de passer à la suite. Sinon suivre les instructions Linux de https://tailscale.com/docs/install/linux ou utiliser le script officiel après lecture.

~~~bash
# Télécharger le script d’installation officiel.
curl -fsSL https://tailscale.com/install.sh -o /tmp/install-tailscale.sh
# Examiner le script avant de l’exécuter.
less /tmp/install-tailscale.sh
# Installer sur Ubuntu après vérification.
sh /tmp/install-tailscale.sh
# Ouvrir le lien de connexion affiché dans un navigateur de confiance.
tailscale up
# Vérifier les appareils autorisés.
tailscale status
# Vérifier qu’aucun service existant n’utilise déjà la cible HTTPS envisagée.
tailscale serve status
~~~

Installer Tailscale sur Android et Windows et connecter les appareils au même réseau privé. Activer MagicDNS et les certificats HTTPS dans la console DNS Tailscale si demandé. En cas de service déjà configuré sur le port privé 443, ne pas l’écraser. Utiliser un autre port privé disponible avec --https=8443 et reporter le port dans l’origine Flutter.

## 3. Transférer uniquement les fichiers versionnés depuis PowerShell

Remplacer l’adresse par celle du VPS. Vérifier l’empreinte SSH à la première connexion. Utiliser le compte SSH autorisé et le port de son serveur si différents. Cette archive ne contient ni le fichier agent.env, ni agent.xml, ni les données PostgreSQL du PC.

~~~powershell
# Partir d’une copie Git existante.
Set-Location C:\dev\projects\nzila-admin
# Récupérer le code de la branche dédiée.
git fetch origin
# Désigner le compte SSH du VPS.
$Vps = 'root@IP_DU_VPS'
# Créer l’archive depuis Git, sans fichiers locaux.
git -c core.autocrlf=false archive --format=tar.gz -o "$env:TEMP\nzila-test.tar.gz" origin/feature/agent-api-https docker-compose.yml .dockerignore infrastructure/docker infrastructure/scripts/init-env.sh apps/backend
# Arrêter si Git n’a pas pu créer l’archive.
if ($LASTEXITCODE -ne 0) { throw 'Archive non créée' }
# Envoyer dans le dossier personnel du compte SSH.
scp "$env:TEMP\nzila-test.tar.gz" "${Vps}:nzila-test.tar.gz"
~~~

## 4. Première installation sur le VPS

Utiliser un dossier neuf et un projet Compose distinct. Ne pas écraser une installation existante. Les commandes se font dans le terminal du VPS.

~~~bash
# Arrêter le bloc à la première erreur.
set -e
# Protéger les fichiers nouvellement créés.
umask 077
# Refuser de recouvrir un répertoire existant.
mkdir /opt/nzila-test
# Entrer dans le projet.
cd /opt/nzila-test
# Restaurer l’arborescence du dépôt.
umask 022
tar -xzf "$HOME/nzila-test.tar.gz"
# Restreindre à nouveau les permissions avant de créer le fichier .env.
umask 077
# Générer des secrets locaux indépendants du PC.
sh infrastructure/scripts/init-env.sh
# Conserver les variables du projet entre les démarrages.
printf 'NZILA_DEMO=true\nNZILA_PORT=18080\n' >> .env
# Vérifier le fichier sans afficher de secrets.
docker compose -p nzila-test config --quiet
# Limiter les constructions simultanées sur un petit VPS.
docker compose -p nzila-test --parallel 1 up -d --build --wait
# Appliquer les migrations sans réinitialisation.
docker compose -p nzila-test exec -T nzila-app php artisan migrate
# Vérifier les conteneurs et le port lié à 127.0.0.1.
docker compose -p nzila-test ps
# Vérifier la disponibilité de Laravel, Redis et PostgreSQL.
curl -fsS http://127.0.0.1:18080/api/v1/ready
~~~

Si le terminal a été rouvert, revenir dans /opt/nzila-test. Vérifier le statut ready avant de poursuivre. Ne pas exposer les sorties de docker compose config sans --quiet. Ne jamais supprimer les volumes avec down -v.

## 5. Initialiser le registre sur la base neuve

Une seule fois. La commande génère dix dossiers et des identifiants propres au VPS. Conserver les secrets dans un gestionnaire de mots de passe, ne pas partager de capture. Le bloc filtre la sortie pour ne montrer que l’agent et le superviseur. Les comptes du PC ne sont pas copiés.

~~~bash
# Entrer dans la pile de recette.
cd /opt/nzila-test
# Lire les seules identités nécessaires à la démonstration.
docker compose -p nzila-test exec -T nzila-app php artisan nzila:exercise --agent-test | python3 -c 'import sys,json; a=json.load(sys.stdin)["accounts"]; print("Agent",a["agent"]); print("Superviseur",a["supervisor"])'
~~~

## 6. HTTPS et vérification hors Wi-Fi

~~~bash
# Activer le proxy privé persistant vers le port local.
tailscale serve --bg http://127.0.0.1:18080
# Relever le nom HTTPS exact attribué à ce VPS.
tailscale serve status
~~~

Avec Tailscale actif sur le téléphone, désactiver le Wi-Fi et vérifier en 4G https://nom-du-vps.reseau.ts.net/api/v1/ready en remplaçant le nom par celui affiché. La route /admin ouvre le back-office. Hors du réseau privé ces routes doivent être inaccessibles. Ne jamais désactiver la vérification du certificat. Pour le second facteur, exécuter depuis le VPS dans /opt/nzila-test la commande ci-dessous.

~~~bash
# Saisir l’adresse du superviseur de cette base, sans afficher son mot de passe.
read -r -p 'Courriel du superviseur : ' email
# Utiliser le code reçu dans les trois minutes.
docker compose -p nzila-test exec -T nzila-app php artisan nzila:otp "$email"
~~~

## 7. Construire l’APK depuis Windows

Conserver les adaptations Gradle locales. Si Git indique un conflit, arrêter et sauvegarder les changements avant de poursuivre. Remplacer l’origine par le nom HTTPS affiché, sans /admin ni /api. Une autre cible nécessite une nouvelle compilation. Aucun mot de passe ne doit figurer dans --dart-define.

~~~powershell
# Utiliser le dossier Flutter déjà configuré.
Set-Location C:\dev\projects\nzila-agent-test
# Récupérer les références Git.
git fetch origin
# Sélectionner la version comprenant le client HTTPS.
git switch --detach origin/feature/agent-api-https
# Protéger les changements locaux si Git refuse la bascule.
if ($LASTEXITCODE -ne 0) { throw 'Vérifier git status avant de continuer' }
# Utiliser le répertoire contenant pubspec.yaml.
Set-Location apps\agent_mobile
# Définir uniquement le nom HTTPS du VPS.
$Api = 'https://nom-du-vps.reseau.ts.net'
# Résoudre les dépendances mobiles.
flutter pub get
# Construire le client de recette.
flutter build apk --debug "--dart-define=NZILA_API_ORIGIN=$Api"
# Empêcher l’installation d’un ancien APK en cas d’échec.
if ($LASTEXITCODE -ne 0) { throw 'Compilation échouée' }
# Installer sur le TECNO connecté pour cette étape.
& C:\Android\Sdk\platform-tools\adb.exe -s 1583415624007758 install -r .\build\app\outputs\flutter-apk\app-debug.apk
~~~

Débrancher le câble, laisser Tailscale actif, ouvrir NZILA avec les nouveaux accès agent. Tester CD0000000001 et 0001 ZZ 01. Vérifier le nouvel avis sur le back-office du VPS. Sans variable, la compilation conserve http://127.0.0.1:8080 pour la recette USB. Les adresses distantes HTTP sont refusées.

## Exploitation

Sauvegarder la base PostgreSQL et le fichier .env séparément dans un stockage chiffré hors VPS avant chaque mise à jour. Vérifier la restauration sur une instance isolée. Ne pas utiliser de données réelles. Pour arrêter uniquement cette pile, utiliser docker compose -p nzila-test stop depuis /opt/nzila-test. Pour la redémarrer, utiliser docker compose -p nzila-test start. La règle privée Tailscale reste active tant qu’elle n’est pas retirée.
