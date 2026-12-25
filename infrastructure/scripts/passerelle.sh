#!/usr/bin/env bash
# Ne jamais ignorer une erreur de validation.
set -euo pipefail
# Protéger les fichiers temporaires.
umask 077
# Réutiliser le même jeu de tests dans la CI et sur le VPS.
if [[ "${1:-}" == --probe ]]; then
    # Retirer le drapeau avant de lire l’adresse.
    shift
    # Limiter les identités éphémères à cet utilisateur.
    tmp="$(mktemp -d)"
    # Nettoyer uniquement les fichiers créés par cette sonde.
    trap 'rm -f "$tmp/key" "$tmp/cert"; rmdir "$tmp"' EXIT
    # Créer une identité locale sans l’inscrire dans la base.
    openssl req -x509 -newkey ec -pkeyopt ec_paramgen_curve:prime256v1 -nodes -days 1 -subj /CN=Test -keyout "$tmp/key" -out "$tmp/cert"
    # Tester le vrai site avec validation du certificat serveur.
    site="$1"
    # Passer les paramètres TLS du site local ou du runner.
    shift
    # Garder chaque argument séparé.
    options=("$@" -H "Accept: application/json" --noproxy "*")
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
        actual="$(curl -q "${options[@]}" --max-time 15 -sS -o /dev/null -w '%{http_code}' "$@" "$site$path")" || actual=transport
        # Afficher un résultat dépourvu de données sensibles.
        echo "$path HTTP $actual (attendu $expected)"
        # Échouer à la première différence.
        test "$actual" = "$expected"
    }
    # Définir le certificat de la sonde positive.
    client=(--cert "$tmp/cert" --key "$tmp/key")
    # Cumuler les erreurs sans masquer les contrôles suivants.
    failed=0
    # Contrôler /health avec le statut attendu.
    probe 200 /health || failed=1
    # Contrôler /admin avec le statut attendu.
    probe 404 /admin || failed=1
    # Vérifier le refus sans certificat même sans aucun en-tête déclaré.
    probe 403 /api/v1/ready || failed=1
    # Exiger le même refus face à deux valeurs déclarées.
    probe 403 /api/v1/ready -H 'X-Nzila-Serial: 1' -H "X-Nzila-Certificate: $(printf '%064d' 1)" || failed=1
    # Contrôler le cas initial du VPS.
    probe 403 /api/v1/ready -H "X-Nzila-Certificate: $(printf '%064d' 1)" || failed=1
    # Contrôler /api/v1/ready avec le statut attendu.
    probe 200 /api/v1/ready "${client[@]}" || failed=1
    # Contrôler /api/v1/demo/exercise/terminals avec le statut attendu.
    probe 404 /api/v1/demo/exercise/terminals "${client[@]}" || failed=1
    # Contrôler /api/v1/demo/agent/session avec le statut attendu.
    probe 422 /api/v1/demo/agent/session "${client[@]}" -H 'Content-Type: application/json' -d '{}' || failed=1
    # Exiger le succès de toutes les sondes.
    exit "$failed"
fi
# Retrouver ce script même après changement de répertoire.
script="$(realpath "$0")"
# Réutiliser le déploiement existant sans modifier les volumes.
cd /opt/nzila-test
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
# Vérifier la migration avant d’autoriser le trafic.
compose exec -T nzila-app php artisan migrate:status --no-ansi | grep -E 'create_demo_terminals.*Ran'
# Écarter une ancienne passerelle non filtrée.
grep -Fq 'request_header X-Nzila-Serial {http.request.tls.client.serial}' infrastructure/caddy/Caddyfile.mobile
# Sauvegarder le seul fichier qui sera modifié.
backup="$(mktemp -d "$HOME/nzila-caddy.XXXXXXXX")"
# Garder le site précédent à portée de restauration.
sudo cp -a /etc/caddy/Caddyfile "$backup/Caddyfile"
# Afficher la version et la sauvegarde sans divulguer de secret.
caddy version
# Signaler l’emplacement de secours.
echo "Sauvegarde $backup/Caddyfile"
# Vérifier le fichier candidat avant installation.
sudo caddy validate --adapter caddyfile --config infrastructure/caddy/Caddyfile.mobile
# Rétablir la configuration précédente à la moindre erreur ou interruption.
rollback() {
    # Ne pas remplacer les données applicatives.
    sudo cp -a "$backup/Caddyfile" /etc/caddy/Caddyfile
    # Refermer la passerelle si la restauration échoue.
    sudo systemctl reload caddy || sudo systemctl stop caddy
    # Signaler explicitement le retour arrière.
    echo "Configuration Caddy précédente restaurée." >&2
}
# Garder un garde-fou jusqu’à la fin des contrôles.
trap rollback EXIT
# Installer exclusivement la configuration mobile versionnée.
sudo install -m 644 infrastructure/caddy/Caddyfile.mobile /etc/caddy/Caddyfile
# Remplacer les routes sans interrompre les autres services.
sudo systemctl reload caddy
# Joindre Caddy directement sans détour DNS tout en vérifiant le nom TLS.
bash "$script" --probe https://staging-api.nzila.tech --resolve staging-api.nzila.tech:443:127.0.0.1
# Retirer le retour arrière seulement après tous les contrôles.
trap - EXIT
# Confirmer le résultat au responsable de test.
echo "Passerelle prête. Ouvrir Terminaux POS."
