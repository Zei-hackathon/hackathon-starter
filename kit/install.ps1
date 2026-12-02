# Kit d'installation du Hackathon Zei — Windows (PowerShell)
#
#   $env:HK_REPO='<organisation>/<dépôt>'; irm https://raw.githubusercontent.com/Zei-hackathon/hackathon-starter/main/kit/install.ps1 | iex
#
# Installe ce qui manque (Git, Node.js, GitHub CLI, Claude Code), connecte GitHub, récupère le dépôt
# de l'équipe, installe ses dépendances et lance l'outil. Relancer la commande met tout à jour et relance l'outil.
# Variables facultatives : HK_DIR (dossier de travail, défaut %USERPROFILE%\hackathon).

# 'Continue' : sous Windows PowerShell 5.1, 'Stop' transforme en erreur fatale tout message que Git ou npm
# écrivent sur la sortie d'erreur. Les échecs sont vérifiés un par un ($LASTEXITCODE) et arrêtent le script (Die).
$ErrorActionPreference = 'Continue'
$ProgressPreference = 'SilentlyContinue'
[Console]::OutputEncoding = [Text.Encoding]::UTF8

function Step($t) { Write-Host "`n> $t" -ForegroundColor White }
function Ok($t) { Write-Host "  OK  $t" -ForegroundColor Green }
function Warn($t) { Write-Host "  !   $t" -ForegroundColor Yellow }
function Die($t) { Write-Host "`nERREUR : $t`n" -ForegroundColor Red; throw $t }
function Have($c) { [bool](Get-Command $c -ErrorAction SilentlyContinue) }
function Refresh-Path {
	$env:Path = [Environment]::GetEnvironmentVariable('Path', 'Machine') + ';' +
		[Environment]::GetEnvironmentVariable('Path', 'User') + ";$HOME\.local\bin"
}
function Winget-Install($id, $label) {
	if (-not (Have winget)) { Die "winget est introuvable : installez « App Installer » depuis le Microsoft Store, puis relancez." }
	Warn "Installation de $label (acceptez la demande d'autorisation Windows si elle apparaît)"
	winget install --id $id -e --silent --accept-package-agreements --accept-source-agreements | Out-Null
	# -1978335135 : déjà installé
	if ($LASTEXITCODE -ne 0 -and $LASTEXITCODE -ne -1978335135) { Die "L'installation de $label a échoué (code $LASTEXITCODE)." }
	Refresh-Path
}

Write-Host "`nHackathon Zei - kit d'installation" -ForegroundColor White

$Repo = $env:HK_REPO
if (-not $Repo -or $Repo -notmatch '^[\w.-]+/[\w.-]+$') {
	Die "Indiquez le dépôt de l'équipe : `$env:HK_REPO='Zei-hackathon/hackathon-mon-equipe'; irm … | iex"
}
$RepoName = $Repo.Split('/')[1]
$WorkDir = if ($env:HK_DIR) { $env:HK_DIR } else { Join-Path $HOME 'hackathon' }
$Dest = Join-Path $WorkDir $RepoName
Refresh-Path

# --- 1. Git --------------------------------------------------------------------
Step 'Git'
if (-not (Have git)) { Winget-Install 'Git.Git' 'Git' }
if (-not (Have git)) { Die 'Git est installé mais introuvable : fermez PowerShell, rouvrez-le et relancez la commande.' }
Ok (git --version)

# --- 2. Node.js ----------------------------------------------------------------
Step 'Node.js'
function Node-Ok {
	if (-not (Have node)) { return $false }
	node -e "const [a,b]=process.versions.node.split('.').map(Number);process.exit(a>22||(a===22&&b>=13)?0:1)"
	return ($LASTEXITCODE -eq 0)
}
if (-not (Node-Ok)) {
	if (Have node) {
		Warn 'Mise à jour de Node.js'
		winget upgrade --id OpenJS.NodeJS.LTS -e --silent --accept-package-agreements --accept-source-agreements | Out-Null
		Refresh-Path
	}
	if (-not (Node-Ok)) { Winget-Install 'OpenJS.NodeJS.LTS' 'Node.js' }
	if (-not (Node-Ok)) { Die 'Node.js 22.13 ou plus récent est nécessaire : fermez PowerShell, rouvrez-le et relancez la commande.' }
}
Ok "Node.js $(node -v)"

# --- 3. GitHub CLI -------------------------------------------------------------
Step 'GitHub'
if (-not (Have gh)) { Winget-Install 'GitHub.cli' 'GitHub CLI' }
if (-not (Have gh)) { Die 'GitHub CLI est installé mais introuvable : fermez PowerShell, rouvrez-le et relancez la commande.' }
gh auth status -h github.com 2>$null | Out-Null
if ($LASTEXITCODE -ne 0) {
	Warn "Connexion à GitHub : un code s'affiche, puis le navigateur s'ouvre pour le saisir."
	gh auth login -h github.com -p https -w
	if ($LASTEXITCODE -ne 0) { Die 'La connexion à GitHub a échoué, relancez la commande.' }
}
gh auth setup-git -h github.com | Out-Null
$GhUser = gh api user | ConvertFrom-Json
Ok "Connecté à GitHub : $($GhUser.login)"
if (-not (git config --global user.name)) {
	$DisplayName = if ($GhUser.name) { $GhUser.name } else { $GhUser.login }
	git config --global user.name $DisplayName
	git config --global user.email "$($GhUser.id)+$($GhUser.login)@users.noreply.github.com"
}

# --- 4. Dépôt de l'équipe ------------------------------------------------------
Step "Dépôt de l'équipe : $Repo"
gh repo view $Repo --json name 2>$null | Out-Null
if ($LASTEXITCODE -ne 0) {
	Die "Pas d'accès à $Repo. Acceptez l'invitation GitHub (https://github.com/$Repo/invitations), puis relancez la commande."
}
New-Item -ItemType Directory -Force -Path $WorkDir | Out-Null
if (Test-Path (Join-Path $Dest '.git')) {
	git -C $Dest pull --ff-only -q
	if ($LASTEXITCODE -eq 0) { Ok 'Dépôt mis à jour' } else { Warn "Mise à jour impossible (modifications locales) : on garde la version de l'ordinateur." }
} else {
	gh repo clone $Repo $Dest -- -q
	if ($LASTEXITCODE -ne 0) { Die 'La récupération du dépôt a échoué.' }
	Ok "Dépôt récupéré dans $Dest"
}

# --- 5. Dépendances de l'outil -------------------------------------------------
Step "Dépendances de l'outil"
Push-Location $Dest
# npm.cmd et non npm : la stratégie d'exécution de PowerShell peut bloquer npm.ps1
npm.cmd install --no-audit --no-fund --loglevel=error
if ($LASTEXITCODE -ne 0) { Pop-Location; Die "L'installation des dépendances a échoué." }
Pop-Location
Ok 'Prêtes'

# --- 6. Claude Code ------------------------------------------------------------
Step 'Claude Code'
if (-not (Have claude)) {
	Warn 'Installation de Claude Code'
	try { Invoke-RestMethod https://claude.ai/install.ps1 | Invoke-Expression } catch { Warn $_.Exception.Message }
	Refresh-Path
}
if (Have claude) { Ok 'Claude Code installé' } else { Warn "Claude Code n'a pas pu être installé : voyez avec votre mentor." }

# --- 7. Lancement --------------------------------------------------------------
Write-Host "`nTout est prêt !`n" -ForegroundColor Green
Write-Host "  L'outil s'ouvre dans votre navigateur : http://localhost:5173"
Write-Host '  Laissez cette fenêtre ouverte pendant le hackathon (Ctrl+C pour arrêter).'
Write-Host "`n  Pour coder avec Claude, ouvrez une NOUVELLE fenêtre PowerShell et tapez :"
Write-Host "      cd `"$Dest`"; claude" -ForegroundColor White
Write-Host '  (première fois : connectez-vous avec votre compte Claude)'
Write-Host "`n  Pour relancer l'outil plus tard : relancez la même commande d'installation.`n"
if ($env:HK_NO_START) { return }
Set-Location $Dest
npm.cmd run dev
