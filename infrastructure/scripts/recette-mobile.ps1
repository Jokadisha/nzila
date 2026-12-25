# Limiter les arguments au compte, au serveur et au fichier de cle.
param(
    # Utiliser le compte sudo dedie au VPS de test.
    [string]$Server = 'nzila-admin@staging-api.nzila.tech',
    # Conserver la cle sur Windows.
    [string]$Identity = "$HOME\.ssh\nzila_vps"
)
# Interrompre les erreurs PowerShell.
$ErrorActionPreference = 'Stop'
# Verifier le code de sortie des commandes natives sous Windows PowerShell.
function Assert-NzilaResult {
    # Ne jamais reutiliser une archive apres un echec.
    if ($LASTEXITCODE -ne 0) { throw "Arret NZILA (code $LASTEXITCODE)." }
}
# Calculer un nom de transfert unique.
$id = [guid]::NewGuid().ToString('N')
# Conserver le fichier en dehors du depot.
$archive = Join-Path $env:TEMP "nzila-$id.tar.gz"
# Lire la branche distante sans ecraser Gradle ni changer le worktree.
$revision = git rev-parse --verify 'origin/feature/mobile-mtls^{commit}'
# Refuser une branche absente.
Assert-NzilaResult
# Afficher la revision pour le suivi.
Write-Host "NZILA - recette $revision"
# Exporter les seuls fichiers serveur avec fins de ligne Linux.
git -c core.autocrlf=false archive --format=tar.gz -o $archive $revision docker-compose.yml docker-compose.private.yml .dockerignore apps/backend infrastructure/docker infrastructure/caddy infrastructure/scripts/recette-mobile.sh infrastructure/scripts/passerelle.sh
# Ne pas transferer un fichier partiel.
Assert-NzilaResult
# Verifier ensuite que le transfert est integral.
$digest = (Get-FileHash $archive -Algorithm SHA256).Hash.ToLowerInvariant()
# Utiliser exclusivement la cle deja validee sur le poste.
$opts = @('-i', $Identity, '-o', 'IdentitiesOnly=yes', '-o', 'StrictHostKeyChecking=yes')
# Ne transmettre aucune cle privee ni fichier de configuration local.
scp @opts $archive "${Server}:nzila-$id.tar.gz"
# Arreter avant toute operation distante sur erreur.
Assert-NzilaResult
# Comparer le fichier recu et travailler dans un repertoire isole.
$remote = "set -e; umask 022; echo '$digest  nzila-$id.tar.gz' | sha256sum -c -; mkdir -m 700 nzila-$id; tar -xzf nzila-$id.tar.gz -C nzila-$id; bash nzila-$id/infrastructure/scripts/recette-mobile.sh"
# Garder un terminal interactif pour sudo.
ssh @opts -t $Server $remote
# Rapporter tout echec sans annoncer de succes premature.
Assert-NzilaResult
