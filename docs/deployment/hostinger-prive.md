# NZILA sur Hostinger · recette privée HTTPS

Ce guide suppose Ubuntu avec Docker Engine maintenu (28 ou supérieur), Compose v2, Python 3, OpenSSL, SSH et un compte administrateur du VPS. Les commandes VPS supposent le compte root. Ne pas réinstaller un VPS existant. Vérifier la sauvegarde et les ressources avant de lancer les compilations. Un KVM1 partagé avec n8n peut manquer de mémoire. Ne pas arrêter les autres projets pour faire de la place.

La pile est réservée aux dossiers fictifs, avec NZILA_DEMO=true, APP_ENV=local et APP_DEBUG=false. Les routes du démonstrateur sont volontairement fermées en production. Ne pas rendre ces routes publiques. Tailscale Serve publie le site et l’API uniquement dans le réseau privé autorisé. Le téléphone et le PC qui consulte le back-office doivent utiliser Tailscale. Ne pas activer Funnel. N’autoriser que les appareils de test, avec un compte protégé par MFA. Vérifier les règles d’accès, en particulier sur un réseau partagé. Le certificat peut rendre public le nom DNS du VPS dans les journaux de transparence. Choisir un nom sans information sensible.

## 0. Ubuntu 24.04 neuf

Utiliser le terminal du navigateur Hostinger depuis le compte administrateur protégé par MFA. Garder cet accès de secours ouvert. Exécuter ces commandes en root sur Ubuntu Noble vierge uniquement. Si Docker est déjà installé, ne pas le réinstaller sans diagnostic.

~~~bash
# Interrompre le bloc si une commande échoue.
set -e
# Vérifier la distribution et les privilèges.
. /etc/os-release
# Refuser un autre système ou une autre version.
test "$ID" = ubuntu && test "$VERSION_CODENAME" = noble || exit 1
# Vérifier le compte administrateur.
test "$(id -u)" = 0
# Mettre à jour le système et les certificats.
apt-get update
# Appliquer les mises à jour de sécurité disponibles.
apt-get upgrade -y
# Préparer le transfert et la génération des secrets.
apt-get install -y ca-certificates curl openssl python3
# Préparer la clé dédiée au dépôt Docker.
install -m 0755 -d /etc/apt/keyrings
# Télécharger la clé officielle de Docker.
curl -fsSL https://download.docker.com/linux/ubuntu/gpg -o /etc/apt/keyrings/docker.asc
# Autoriser la lecture de la clé publique.
chmod a+r /etc/apt/keyrings/docker.asc
# Limiter la clé aux paquets du dépôt Docker pour Ubuntu Noble.
echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/ubuntu noble stable" > /etc/apt/sources.list.d/docker.list
# Installer la clé publique du dépôt Tailscale.
curl -fsSL https://pkgs.tailscale.com/stable/ubuntu/noble.noarmor.gpg -o /usr/share/keyrings/tailscale-archive-keyring.gpg
# Utiliser le canal stable de Tailscale.
curl -fsSL https://pkgs.tailscale.com/stable/ubuntu/noble.tailscale-keyring.list -o /etc/apt/sources.list.d/tailscale.list
# Relire les index signés.
apt-get update
# Installer les services et Compose.
apt-get install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin tailscale
# Démarrer les services à chaque redémarrage du serveur.
systemctl enable --now docker tailscaled
~~~

Si /var/run/reboot-required existe, redémarrer le VPS puis rouvrir le terminal avant de continuer. Activer le pare-feu Hostinger. Garder un accès de secours fonctionnel. Utiliser une clé SSH, tester une deuxième connexion avant toute restriction de SSH et ne jamais envoyer la clé privée.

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
ss -lnt | grep -E ':1808[01] ' || true
~~~

Si 18080 ou 18081 est occupé, arrêter ici et identifier le service. Conserver le pare-feu Hostinger, les ports des applications existantes et l’accès SSH. Ne pas ouvrir de port public pour NZILA, Redis, PostgreSQL ou PHP-FPM. N’ajouter aucune règle Traefik ou Nginx publique pour ce projet.

## 2. Installer Tailscale sur le VPS

Utiliser un réseau Tailscale dédié aux essais NZILA et protéger le compte avec MFA. Activer Device approval avant de connecter les appareils.

~~~bash
# Ouvrir le lien de connexion affiché dans un navigateur de confiance.
tailscale up
# Vérifier les appareils autorisés.
tailscale status
# Vérifier qu’aucun service existant n’utilise déjà la cible HTTPS envisagée.
tailscale serve status
~~~

Installer Tailscale sur Android et Windows et connecter les appareils au même réseau privé. Activer MagicDNS et les certificats HTTPS dans la console DNS Tailscale si demandé. Si un service utilise déjà 443 ou 8443 dans Tailscale Serve, ne pas l’écraser.

### Politique privée obligatoire avant la publication

Dans Machines, approuver uniquement le VPS, le PC et le téléphone. Dans Access controls, remplacer la politique permissive uniquement sur ce nouveau réseau dédié. Les règles sont additives. Ne pas conserver une autorisation générale. Remplacer les trois adresses d’exemple par les IPv4 Tailscale de ces appareils, jamais par les adresses publiques. Ici .10 représente le VPS, .11 le TECNO et .12 le PC. Le port 22 suppose un serveur OpenSSH standard sur ce port.

~~~json
{
  "grants": [
    {"src":["100.90.0.11"],"dst":["100.90.0.10"],"ip":["tcp:443"]},
    {"src":["100.90.0.12"],"dst":["100.90.0.10"],"ip":["tcp:8443","tcp:22"]}
  ]
}
~~~

### Clé SSH depuis PowerShell Windows

Si aucune clé dédiée n’est déjà configurée, choisir une phrase secrète et conserver le fichier privé sur le PC.

~~~powershell
# Préparer le dossier de clés.
New-Item -ItemType Directory -Force "$HOME\.ssh" | Out-Null
# Choisir un nom distinct.
$Key = "$HOME\.ssh\nzila_vps"
# Refuser d’écraser une clé existante.
if (Test-Path $Key) { throw 'Clé déjà présente. Utiliser la clé existante.' }
# Générer la paire Ed25519 protégée par une phrase secrète.
ssh-keygen -t ed25519 -f $Key -C "nzila-vps"
# Afficher seulement la clé publique pour hPanel.
Get-Content "$Key.pub"
~~~

Dans Hostinger, sélectionner le VPS puis Paramètres et Clés SSH. Ajouter uniquement la ligne publique affichée. Pour contrôler l’empreinte du serveur, dans le terminal hPanel exécuter la commande suivante.

~~~bash
# Afficher l’empreinte publique Ed25519 du serveur.
ssh-keygen -lf /etc/ssh/ssh_host_ed25519_key.pub
~~~

~~~powershell
# Comparer l’empreinte avant de confirmer la connexion privée.
ssh -i "$HOME\.ssh\nzila_vps" root@IP_TAILSCALE_DU_VPS
~~~

Utiliser depuis Windows une connexion SSH par clé vers l’adresse Tailscale du serveur. Après vérification de l’accès privé et du terminal de secours, restreindre le SSH public dans le pare-feu Hostinger. Ne pas toucher aux règles locales de l’interface Tailscale. Ne pas autoriser de trafic entrant public vers les ports applicatifs. Retirer l’accès d’un appareil perdu dans Machines et modifier les règles associées.

## 3. Transférer uniquement les fichiers versionnés depuis PowerShell

Utiliser l’adresse IPv4 privée Tailscale du VPS. Vérifier l’empreinte SSH à la première connexion. Utiliser le compte SSH autorisé et le port de son serveur si différents. Cette archive ne contient ni le fichier agent.env, ni agent.xml, ni les données PostgreSQL du PC.

~~~powershell
# Partir d’une copie Git existante.
Set-Location C:\dev\projects\nzila-admin
# Récupérer le code de la branche dédiée.
git fetch origin
# Désigner le compte SSH du VPS.
$Vps = 'root@IP_TAILSCALE_DU_VPS'
# Créer l’archive depuis Git, sans fichiers locaux.
git -c core.autocrlf=false archive --format=tar.gz -o "$env:TEMP\nzila-test.tar.gz" origin/feature/vps-prive docker-compose.yml docker-compose.private.yml .dockerignore infrastructure/docker infrastructure/scripts/init-env.sh apps/backend
# Arrêter si Git n’a pas pu créer l’archive.
if ($LASTEXITCODE -ne 0) { throw 'Archive non créée' }
# Envoyer dans le dossier personnel du compte SSH.
scp -i "$HOME\.ssh\nzila_vps" "$env:TEMP\nzila-test.tar.gz" "${Vps}:nzila-test.tar.gz"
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
docker compose -f docker-compose.yml -f docker-compose.private.yml -p nzila-test config --quiet
# Limiter les constructions simultanées sur un petit VPS.
docker compose -f docker-compose.yml -f docker-compose.private.yml -p nzila-test --parallel 1 up -d --build --wait
# Appliquer les migrations sans réinitialisation.
docker compose -f docker-compose.yml -f docker-compose.private.yml -p nzila-test exec -T nzila-app php artisan migrate
# Vérifier les conteneurs et le port lié à 127.0.0.1.
docker compose -f docker-compose.yml -f docker-compose.private.yml -p nzila-test ps
# Vérifier la disponibilité de Laravel, Redis et PostgreSQL.
curl -fsS http://127.0.0.1:18080/api/v1/ready
~~~

Si le terminal a été rouvert, revenir dans /opt/nzila-test. Vérifier le statut ready avant de poursuivre. Ne pas exposer les sorties de docker compose config sans --quiet. Ne jamais supprimer les volumes avec down -v.

Avant de créer des comptes, vérifier la séparation locale depuis le serveur.

~~~bash
# Vérifier le point d’entrée mobile.
curl -fsS http://127.0.0.1:18081/api/v1/ready
# Attendre un refus de la vue sur le port mobile.
test "$(curl -sS -o /dev/null -w '%{http_code}' http://127.0.0.1:18081/admin)" = 404
# Vérifier le portail sur le port réservé au PC.
curl -fsS http://127.0.0.1:18080/admin -o /dev/null
~~~

## 5. Initialiser le registre sur la base neuve

Une seule fois. La commande génère dix dossiers et des identifiants propres au VPS. Conserver les secrets dans un gestionnaire de mots de passe, ne pas partager de capture. Le bloc filtre la sortie pour ne montrer que l’agent et le superviseur. Les comptes du PC ne sont pas copiés.

~~~bash
# Entrer dans la pile de recette.
cd /opt/nzila-test
# Lire les seules identités nécessaires à la démonstration.
docker compose -f docker-compose.yml -f docker-compose.private.yml -p nzila-test exec -T nzila-app php artisan nzila:exercise --agent-test | python3 -c 'import sys,json; a=json.load(sys.stdin)["accounts"]; print("Agent",a["agent"]); print("Superviseur",a["supervisor"])'
~~~

## 6. HTTPS et vérification hors Wi-Fi

~~~bash
# Activer le proxy privé persistant vers le port local.
tailscale serve --bg --https=443 http://127.0.0.1:18081
# Isoler le back-office sur le port privé réservé au PC.
tailscale serve --bg --https=8443 http://127.0.0.1:18080
# Relever le nom HTTPS exact attribué à ce VPS.
tailscale serve status
~~~

Avec Tailscale actif sur le téléphone, désactiver le Wi-Fi et vérifier en 4G https://nom-du-vps.reseau.ts.net/api/v1/ready en remplaçant le nom par celui affiché. Depuis le PC autorisé, utiliser https://nom-du-vps.reseau.ts.net:8443/admin pour le back-office. Depuis le téléphone, /admin sur 443 doit répondre 404 et le port 8443 doit être inaccessible. Depuis le PC, le port mobile 443 doit être inaccessible avec cette politique. Hors du réseau privé ces routes doivent être inaccessibles. Ne jamais désactiver la vérification du certificat. Pour le second facteur, exécuter depuis le VPS dans /opt/nzila-test la commande ci-dessous.

~~~bash
# Saisir l’adresse du superviseur de cette base, sans afficher son mot de passe.
read -r -p 'Courriel du superviseur : ' email
# Utiliser le code reçu dans les trois minutes.
docker compose -f docker-compose.yml -f docker-compose.private.yml -p nzila-test exec -T nzila-app php artisan nzila:otp "$email"
~~~

## 7. Construire l’APK depuis Windows

Conserver les adaptations Gradle locales. Si Git indique un conflit, arrêter et sauvegarder les changements avant de poursuivre. Remplacer l’origine par le nom HTTPS affiché, sans /admin ni /api. Une autre cible nécessite une nouvelle compilation. Aucun mot de passe ne doit figurer dans --dart-define.

~~~powershell
# Utiliser le dossier Flutter déjà configuré.
Set-Location C:\dev\projects\nzila-agent-test
# Récupérer les références Git.
git fetch origin
# Sélectionner la version comprenant le client HTTPS.
git switch --detach origin/feature/vps-prive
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

Sauvegarder la base PostgreSQL et le fichier .env séparément dans un stockage chiffré hors VPS avant chaque mise à jour. Vérifier la restauration sur une instance isolée. Ne pas utiliser de données réelles. Pour arrêter uniquement cette pile, utiliser docker compose -f docker-compose.yml -f docker-compose.private.yml -p nzila-test stop depuis /opt/nzila-test. Pour la redémarrer, utiliser docker compose -f docker-compose.yml -f docker-compose.private.yml -p nzila-test start. La règle privée Tailscale reste active tant qu’elle n’est pas retirée.


## Références

- [Docker Engine pour Ubuntu](https://docs.docker.com/engine/install/ubuntu/)
- [Installation Tailscale Ubuntu](https://tailscale.com/docs/install/linux)
- [HTTPS privé](https://tailscale.com/docs/features/tailscale-serve)
- [Autorisations réseau](https://tailscale.com/docs/reference/syntax/grants)
- [Approbation des appareils](https://tailscale.com/docs/features/access-control/device-management/device-approval)
