#!/bin/sh
# Interrompre le script sur erreur ou variable absente.
set -eu
# Réserver au propriétaire la lecture des fichiers créés.
umask 077
# Empêcher l’écrasement d’un fichier de secrets existant.
set -C
# Générer 32 octets aléatoires pour la clé Laravel.
key=$(openssl rand -base64 32)
# Créer un mot de passe PostgreSQL indépendant.
db=$(openssl rand -hex 32)
# Créer un mot de passe Redis distinct.
redis=$(openssl rand -hex 32)
# Écrire les secrets localement sans les afficher.
printf 'APP_KEY=base64:%s\nDB_PASSWORD=%s\nREDIS_PASSWORD=%s\n' "$key" "$db" "$redis" > .env
