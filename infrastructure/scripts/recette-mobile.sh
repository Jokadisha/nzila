#!/usr/bin/env bash
# Interrompre toute opération en cas d’erreur.
set -euo pipefail
# Protéger les sauvegardes et la clé éphémère.
umask 077
# Exécuter cette mise à jour seulement depuis l’archive de recette.
src="$(cd "$(dirname "$0")/../.." && pwd)"
# Réutiliser le projet Docker déjà configuré.
cd /opt/nzila-test
# Éviter une copie sur soi-même.
test "$src" != "$PWD"
# Vérifier le mode de recette et le port réservé.
grep -qx 'NZILA_DEMO=true' .env
# Conserver le tunnel privé.
grep -qx 'NZILA_PORT=18080' .env
# Ne pas remplacer une configuration Caddy multi-sites.
sudo grep -q '^staging-api.nzila.tech {' /etc/caddy/Caddyfile
# Exiger que le fichier soit dédié exclusivement au site de recette.
test "$(sudo grep -Ec '^[^[:space:]#}]' /etc/caddy/Caddyfile)" -eq 1
# Définir la commande de la pile existante.
compose() {
    # Conserver les mêmes volumes et réseaux.
    sudo docker compose --parallel 1 -p nzila-test -f docker-compose.yml -f docker-compose.private.yml "$@"
}
# Vérifier le Caddyfile avant toute modification.
sudo caddy validate --adapter caddyfile --config "$src/infrastructure/caddy/Caddyfile.mobile"
# Réserver une sauvegarde de retour arrière hors du contexte Docker.
backup="$(mktemp -d "$HOME/nzila-avant-mobile.XXXXXXXX")"
# Afficher le chemin uniquement, jamais les secrets.
echo "Sauvegarde privée dans $backup"
# Conserver le code original et ses paramètres privés.
tar -czf "$backup/source.tgz" apps infrastructure docker-compose.yml docker-compose.private.yml .dockerignore .env
# Sauvegarder le site existant.
sudo cp -a /etc/caddy/Caddyfile "$backup/Caddyfile"
# Exporter la base dans un format restaurable.
compose exec -T nzila-postgres sh -c 'pg_dump -Fc -U "$POSTGRES_USER" "$POSTGRES_DB"' > "$backup/nzila.dump"
# Contrôler la lisibilité de la table des matières.
compose exec -T nzila-postgres pg_restore --list < "$backup/nzila.dump" >/dev/null
# Conserver les droits nécessaires aux fichiers non secrets des images.
umask 022
# Copier les fichiers suivis uniquement, sans toucher aux secrets existants.
cp -a "$src"/{apps,infrastructure,docker-compose.yml,docker-compose.private.yml,.dockerignore} .
# Valider les variables sans révéler le contenu de la configuration.
compose config --quiet
# Construire avant de remplacer le moindre conteneur.
compose build
# Appliquer uniquement les nouvelles migrations avec la nouvelle image.
compose run --rm --no-deps -T nzila-app php artisan migrate --no-interaction
# Démarrer les six services en conservant les volumes du projet.
compose up -d --no-build --wait --wait-timeout 300
# Appliquer les contrôles communs à la mise à jour et à la reprise.
bash "$src/infrastructure/scripts/passerelle.sh"
