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
# Réserver un espace isolé pour le certificat temporaire.
tmp="$(mktemp -d)"
# Retirer la clé de test à la sortie.
trap 'rm -f "$tmp/key" "$tmp/cert"; rmdir "$tmp"' EXIT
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
# Vérifier le nouveau contrôleur du portail.
compose exec -T nzila-app php artisan route:list --path=demo/exercise/terminals | grep 'terminals' >/dev/null
# Vérifier que Nginx transmet le vrai port interne.
compose exec -T nzila-nginx grep -q 'NZILA_LISTENER' /etc/nginx/app.inc
# Vérifier la disponibilité de Laravel.
curl -fsS http://127.0.0.1:18081/api/v1/ready
# Contrôler les deux faces de l’administration.
curl -fsS http://127.0.0.1:18080/admin -o /dev/null
# Garantir la séparation entre les deux ports.
test "$(curl -sS -o /dev/null -w '%{http_code}' http://127.0.0.1:18081/admin)" = 404
# Créer une identité locale sans l’inscrire dans la base.
openssl req -x509 -newkey ec -pkeyopt ec_paramgen_curve:prime256v1 -nodes -days 1 -subj /CN=Test -keyout "$tmp/key" -out "$tmp/cert"
# Tester le vrai site avec validation du certificat serveur.
site=https://staging-api.nzila.tech
# Comparer chaque statut en empêchant les redirections silencieuses.
probe() {
    # Récupérer le statut attendu.
    local expected="$1"
    # Récupérer le chemin à contrôler.
    local path="$2"
    # Transmettre les options spécifiques à curl.
    shift 2
    # Borner la durée des sondes.
    local actual
    # Ne pas transmettre les réponses au journal.
    actual="$(curl --max-time 15 -sS -o /dev/null -w '%{http_code}' "$@" "$site$path")" || return 1
    # Afficher un résultat dépourvu de données sensibles.
    echo "$path HTTP $actual (attendu $expected)"
    # Échouer à la première différence.
    test "$actual" = "$expected"
}
# Définir le certificat de la sonde positive.
client=(--cert "$tmp/cert" --key "$tmp/key")
# Installer la passerelle seulement après validation du backend.
sudo install -m 644 infrastructure/caddy/Caddyfile.mobile /etc/caddy/Caddyfile
# Revenir à la configuration initiale si un contrôle échoue.
if sudo systemctl reload caddy &&
    probe 200 /health &&
    probe 404 /admin &&
    probe 403 /api/v1/ready -H "X-Nzila-Certificate: $(printf '%064d' 1)" &&
    probe 200 /api/v1/ready "${client[@]}" &&
    probe 404 /api/v1/demo/exercise/terminals "${client[@]}" &&
    probe 422 /api/v1/demo/agent/session "${client[@]}" -H 'Content-Type: application/json' -d '{}'
then
    # Confirmer les contrôles sans créer d’utilisateur.
    echo "Passerelle prête. Ouvrir Terminaux POS dans la console privée."
else
    # Restaurer le fichier précédent.
    sudo cp -a "$backup/Caddyfile" /etc/caddy/Caddyfile
    # Fermer le service si le rechargement de secours échoue.
    sudo systemctl reload caddy || sudo systemctl stop caddy
    # Signaler la panne au terminal.
    exit 1
fi
