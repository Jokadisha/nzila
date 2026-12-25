# Recette Android privée sans câble

Branche `feature/mobile-mtls`. Cette procédure remplace les instructions réseau du guide historique. Elle cible exclusivement le VPS de démonstration, une base PostgreSQL avec les dix dossiers fictifs existants et le site unique staging-api.nzila.tech. Le tunnel de la console reste inchangé. Aucun port Docker supplémentaire ne doit être ouvert.

## Mise à jour sur Windows

Depuis le dépôt local, exécuter dans PowerShell avec la clé SSH et l’adresse déjà vérifiées. Vérifier le contenu du script avant sa première exécution. Ne jamais copier la clé sur le serveur.

~~~powershell
# Ouvrir le dépôt sans changer de branche.
Set-Location C:\dev\projects\nzila-agent-test
# Récupérer la version distante.
git fetch origin
# Extraire le script versionné dans un fichier temporaire.
git show origin/feature/mobile-mtls:infrastructure/scripts/recette-mobile.ps1 | Set-Content -Encoding ascii "$env:TEMP\nzila-recette.ps1"
# Déployer après vérification du serveur et du script, dans ce processus uniquement.
powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File "$env:TEMP\nzila-recette.ps1" -Server nzila-admin@191.45.14.118
~~~

Le script archive les sources côté Windows, contrôle le SHA-256 après transfert, sauvegarde la base et les fichiers sous un dossier privé du compte puis reconstruit les services. La migration est additive. Un bref arrêt applicatif est possible. La copie locale au VPS contient les secrets et les données de test. Conserver une sauvegarde chiffrée distincte hors VPS. Ne jamais relancer nzila:exercise sur cette base. Le script ne touche pas aux règles SSH ou UFW. Il restaure le Caddyfile précédent en cas d’échec des sondes. Une erreur antérieure peut laisser la nouvelle version du code sur disque. Conserver le chemin de sauvegarde affiché.

## Appairage

1. Installer l’APK de l’artefact nzila-agent-staging dans GitHub Actions sur Android 6 ou plus récent. Si la signature diffère de l’installation Windows, compiler localement avec la même clé ou désinstaller uniquement après avoir sauvegardé les données locales utiles. Ne pas réutiliser l’ancien APK. Le mode debug est réservé à des données fictives.
2. Dans le portail privé déjà connecté au tunnel, actualiser avec Ctrl+F5. Se connecter comme superviseur puis ouvrir Système → Terminaux POS. Générer un code pour le bon matricule. Cette action ferme l’ancienne session et remplace immédiatement toute liaison antérieure.
3. Sur le téléphone, saisir matricule, mot de passe, clé POS et code de dix chiffres dans E-01 sous dix minutes. Le téléphone génère sa clé localement. Après la première connexion laisser le champ temporaire vide. La connexion suivante fonctionne sur les données mobiles même si le PC est éteint.
4. Vérifier le statut actif puis rechercher CD0000000001 et 0001 ZZ 01. Suspendre le terminal et vérifier le refus au prochain appel. Réactiver puis ouvrir une nouvelle session. Révoquer en cas de perte et renouveler les secrets de l’agent avant de réaffecter.
5. En cas de code expiré, de changement de téléphone, de réinstallation ou après 90 jours, générer une nouvelle invitation. Une révocation supprime la liaison et les jetons, une nouvelle activation reste possible sur décision du superviseur.

## Modèle de confiance limité à la démonstration

TLS vérifie le nom du serveur et sa chaîne publique. Caddy demande le certificat client auto-signé et exige sa présence sur les routes mobiles. Il écrase l’en-tête d’empreinte. La preuve de possession TLS et la comparaison applicative après activation remplacent une PKI de terminaux. Le mode request ne valide pas une chaîne client institutionnelle. Un certificat inconnu peut atteindre la sonde et le formulaire de connexion, jamais les dossiers par sa seule présentation. La première association exige les trois preuves de l’agent ainsi que le code. Toute requête métier vérifie le jeton, le POS et l’empreinte via PostgreSQL. Le port de gestion reste privé. Ne jamais publier 18080 ou 18081. Les processus locaux du VPS sont de confiance. L’attestation matérielle et le déploiement de production sont hors de cette recette.

## Retour arrière

En cas de doute, refermer immédiatement la passerelle avec le fichier sauvegardé avant la première mise à jour. Remplacer le chemin ci-dessous par le chemin réel.

~~~bash
# Utiliser le dossier de sauvegarde indiqué pendant l’installation.
backup="$HOME/nzila-avant-mobile.XXXXXXXX"
# Valider avant toute restauration.
sudo caddy validate --config "$backup/Caddyfile" --adapter caddyfile
# Rétablir uniquement le site de santé initial.
sudo cp -a "$backup/Caddyfile" /etc/caddy/Caddyfile && sudo systemctl reload caddy
~~~

Le fichier source.tgz permet de reconstruire l’ancienne version dans un répertoire neuf avec le même nom de projet Compose. Garder la passerelle fermée pendant cette opération. Ne pas restaurer automatiquement la base ni supprimer les volumes. Tester une restauration de nzila.dump dans une base isolée avant toute reprise.
