#!/usr/bin/env bash
# Réserver ce test à la machine jetable de CI.
set -euo pipefail
# Ne jamais réutiliser une clé réelle.
test "${GITHUB_ACTIONS:-}" = true
# Isoler les clés éphémères.
dir="$(mktemp -d)"
# Nettoyer la passerelle de test dans tous les cas.
trap 'docker rm -f nzila-caddy-test >/dev/null 2>&1 || true; rm -rf "$dir"' EXIT
# Générer la paire de test du serveur sans utiliser le DNS public.
openssl req -x509 -newkey ec -pkeyopt ec_paramgen_curve:prime256v1 -nodes -days 1 -subj /CN=localhost -addext subjectAltName=DNS:localhost -keyout "$dir/key" -out "$dir/cert"
# Simuler un client Android indépendant.
openssl req -x509 -newkey ec -pkeyopt ec_paramgen_curve:prime256v1 -nodes -days 1 -subj /CN=Test -keyout "$dir/device.key" -out "$dir/device.crt"
# Conserver les règles de production de la recette sur une écoute locale.
sed -e 's/^staging-api.nzila.tech {/localhost:9443 {/' -e 's@^\ttls {@\ttls /test/cert /test/key {@' infrastructure/caddy/Caddyfile.mobile > "$dir/Caddyfile"
# Utiliser la même version que sur le VPS Hostinger.
image=caddy:2.11.9-alpine
# Démarrer une passerelle indépendante sur le runner.
docker run -d --name nzila-caddy-test --network host -v "$dir:/test:ro" "$image" caddy run --config /test/Caddyfile
# Attendre le chargement de la configuration.
curl --retry 5 --retry-connrefused --cacert "$dir/cert" -fsS https://localhost:9443/health || { docker logs nzila-caddy-test; exit 1; }
# Montrer les statuts en cas d’échec sur le runner sans données métier.
trap 'docker logs nzila-caddy-test' ERR
# Limiter la trace au test de certificats jetables.
set -x
# Refuser une empreinte déclarée sans possession TLS.
test "$(curl --cacert "$dir/cert" -sS -o /dev/null -w '%{http_code}' -H "X-Nzila-Certificate: $(printf '%064d' 1)" https://localhost:9443/api/v1/ready)" = 403
# Vérifier la présence de la preuve jusque dans le premier proxy.
curl --cacert "$dir/cert" --cert "$dir/device.crt" --key "$dir/device.key" -fsS https://localhost:9443/api/v1/ready
# Refuser la vue privée même avec un certificat.
test "$(curl --cacert "$dir/cert" --cert "$dir/device.crt" --key "$dir/device.key" -sS -o /dev/null -w '%{http_code}' https://localhost:9443/admin)" = 404
# Rejouer tous les contrôles réels du VPS, y compris la validation E-01.
bash infrastructure/scripts/passerelle.sh --probe https://localhost:9443 --cacert "$dir/cert"
