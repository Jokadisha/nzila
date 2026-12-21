# Demander explicitement la conversion des anciens secrets de test.
param([switch]$Raccourcir)
# Stopper la recette si une étape locale échoue.
$ErrorActionPreference = 'Stop'
# Limiter la sauvegarde chiffrée au compte Windows courant.
if ($env:OS -ne 'Windows_NT') { throw 'Windows requis pour DPAPI.' }
# Travailler dans le monorepo sélectionné.
Push-Location (Join-Path $PSScriptRoot '../..')
# Restaurer le dossier initial même en cas de problème Docker.
try {
    # Stocker les paramètres hors du dépôt et les réutiliser entre deux lancements.
    $folder = Join-Path $env:LOCALAPPDATA 'NzilaAgentTest'
    # Créer le dossier utilisateur si nécessaire.
    New-Item -ItemType Directory -Force -Path $folder | Out-Null
    # Isoler les secrets de cette base du reste des projets.
    $config = Join-Path $folder 'agent.env'
    # Réserver au compte Windows la relecture des preuves agent.
    $file = Join-Path $folder 'agent.xml'
    # Refuser les substitutions accidentelles par un environnement existant.
    foreach ($name in 'APP_KEY','DB_PASSWORD','REDIS_PASSWORD','NZILA_PORT','NZILA_DEMO') {
        # Éviter de démarrer avec la mauvaise configuration.
        if (Test-Path "Env:$name") { throw "Variable déjà définie dans cette console : $name" }
    }
    # Générer les secrets au premier démarrage.
    if (!(Test-Path $config)) {
        # Utiliser le générateur cryptographique du système.
        $rng = [Security.Cryptography.RandomNumberGenerator]::Create()
        # Préparer les trois secrets indépendants.
        $values = foreach ($i in 1..3) {
            # Réserver 256 bits par valeur.
            $bytes = New-Object byte[] 32
            # Tirer les octets indépendamment.
            $rng.GetBytes($bytes)
            # Éviter les caractères d’interpolation de Compose.
            [Convert]::ToBase64String($bytes)
        }
        # Libérer le générateur.
        $rng.Dispose()
        # Verrouiller le port USB et activer uniquement les routes de recette.
        @("APP_KEY=base64:$($values[0])","DB_PASSWORD=$($values[1])","REDIS_PASSWORD=$($values[2])",'NZILA_PORT=8080','NZILA_DEMO=true') | Out-File $config -Encoding ascii -NoClobber
    }
    # Utiliser des volumes distincts du projet de développement habituel.
    $options = @('compose','--env-file',$config,'-f','docker-compose.yml','-p','nzila-agent-test')
    # Construire les six services et attendre leur disponibilité.
    docker @options up --build --wait
    # Ne jamais initialiser une pile incomplète.
    if ($LASTEXITCODE -ne 0) { throw 'Démarrage impossible. Vérifier Docker Desktop et le port 8080.' }
    # Appliquer les migrations sans effacer les données.
    docker @options exec -T nzila-app php artisan migrate
    # Refuser un schéma incomplet.
    if ($LASTEXITCODE -ne 0) { throw 'Migration interrompue.' }
    # Charger les dix dossiers une seule fois.
    if (!(Test-Path $file)) {
        # Capturer les identifiants sans journaliser les autres comptes.
        $json = docker @options exec -T nzila-app php artisan nzila:exercise --agent-test
        # Éviter tout remplacement de comptes déjà attribués.
        if ($LASTEXITCODE -ne 0) { throw 'Registre indisponible ou déjà initialisé. Conserver le volume et récupérer agent.xml.' }
        # Ne garder que le profil terrain.
        $agent = ($json | ConvertFrom-Json).accounts.agent
        # Protéger la sauvegarde avec DPAPI.
        ConvertTo-SecureString ($agent | ConvertTo-Json -Compress) -AsPlainText -Force | Export-Clixml -Path $file -NoClobber
    }
    # Relire les données de connexion du compte Windows.
    $secure = Import-Clixml -Path $file
    # Lire le matricule exact sans le ressaisir.
    $agent = [System.Net.NetworkCredential]::new('', $secure).Password | ConvertFrom-Json
    # Éviter une nouvelle rotation si le compte est déjà au format court.
    if ($Raccourcir -and ($agent.password.Length -gt 10 -or $agent.pos.Length -gt 10)) {
        # Refuser une sauvegarde sans matricule valide.
        if ($agent.matricule -cnotmatch '^DEMO-[A-Z0-9]{8}$') { throw 'Matricule local invalide.' }
        # Conserver le même compte et révoquer sa session précédente.
        $json = docker @options exec -T nzila-app php artisan nzila:agent-reset $agent.matricule
        # Ne jamais effacer la sauvegarde en cas de refus.
        if ($LASTEXITCODE -ne 0) { throw 'Rotation refusée. Vérifier le terminal et la base de test.' }
        # Vérifier le résultat avant de remplacer la sauvegarde.
        $updated = $json | ConvertFrom-Json
        # Refuser toute substitution de profil.
        if ($updated.matricule -cne $agent.matricule -or $updated.password.Length -ne 10 -or $updated.pos.Length -ne 10) { throw 'Réponse inattendue.' }
        # Préparer une sauvegarde temporaire protégée par DPAPI.
        $temp = Join-Path $folder ([IO.Path]::GetRandomFileName())
        # Écrire uniquement des données chiffrées sur le disque.
        ConvertTo-SecureString ($updated | ConvertTo-Json -Compress) -AsPlainText -Force | Export-Clixml -Path $temp -NoClobber
        # Remplacer le fichier original sur le même volume.
        [IO.File]::Replace($temp, $file, "$temp.previous")
        # Retirer la copie chiffrée obsolète après remplacement réussi.
        Remove-Item -LiteralPath "$temp.previous"
        # Afficher uniquement le compte mis à jour.
        $agent = $updated
    }
    # Présenter les trois valeurs dans la console locale uniquement.
    $agent | Format-List matricule,password,pos
} finally {
    # Restaurer le dossier de travail.
    Pop-Location
}
