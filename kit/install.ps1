# Kit d'installation du Hackathon Zei — Windows (PowerShell)
#
# Chef d'équipe (lien personnel copié depuis Mon espace, aucun compte GitHub nécessaire) :
#   $env:HK_KIT='https://<plateforme>/kit/<secret>'; irm https://raw.githubusercontent.com/Zei-hackathon/hackathon-starter/main/kit/install.ps1 | iex
# Avec un compte GitHub invité au dépôt :
#   $env:HK_KIT='<organisation>/<dépôt>'; irm https://raw.githubusercontent.com/Zei-hackathon/hackathon-starter/main/kit/install.ps1 | iex
#
# Installe ce qui manque (Git, Node.js, Claude Code, et GitHub CLI en mode compte GitHub), récupère le dépôt
# de l'équipe, installe ses dépendances, télécharge les données de Zei (lien personnel) et lance l'outil. Relancer la commande met tout à jour et relance l'outil.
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

# Clés officielles des serveurs SSH de GitHub (https://api.github.com/meta), port 443 compris
$GitHubHostKeys = @(
	'ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIOMqqnkVzrm0SdG6UOoqKLsabgH5C9okWi0dh2l9GKJl',
	'ecdsa-sha2-nistp256 AAAAE2VjZHNhLXNoYTItbmlzdHAyNTYAAAAIbmlzdHAyNTYAAABBBEmKSENjQEezOmxkZMy7opKgwFB9nkt5YRrYMjNuG5N87uRgg6CLrbo5wAdT/y6v0mKV0U2w0WZ2YB/++Tpockg=',
	'ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAABgQCj7ndNxQowgcQnjshcLrqPEiiphnt+VTTvDP6mHBL9j1aNUkY4Ue1gvwnGLVlOhGeYrnZaMgRK6+PKCUXaDbC7qtbW8gIkhL7aGCsOr/C56SJMy/BCZfxd1nWzAOxSDPgVsmerOBYfNqltV9/hWCqBywINIR+5dIg6JTJ72pcEpEjcYgXkE2YEFXV1JHnsKgbLWNlhScqb2UmyRkQyytRLtL+38TGxkxCflmO+5Z8CSSNY7GidjMIZ7Q4zMjA2n1nGrlTDkzwDCsw+wqFPGQA179cnfGWOWRVruj16z6XyvxvjJwbz0wQZ75XK5tKSb7FNyeIEs4TT4jk+S4dhPeAUC5y+bDYirYgM4GC7uEnztnZyaVWQ7B381AK4Qdrwt51ZqExKbQpTUNn+EjqoTwvqNj4kqx5QUCI0ThS/YkOxJCXmPUWZbhjpCg56i+2aB6CmK2JGhn57K5mj0MNdBXA4/WnwH6XoPWJzK5Nyu2zB3nAZp+S5hpQs+p1vN1/wsjk='
)
$HkHome = Join-Path $HOME '.hackathon-zei'

$Target = if ($env:HK_KIT) { $env:HK_KIT } else { $env:HK_REPO }
if ($Target -match '^https?://.+/kit/[\w-]+/?$') {
	$Mode = 'key'
	$Target = $Target.TrimEnd('/')
	Step "Lien d'installation"
	try { $Kit = (Invoke-WebRequest -UseBasicParsing $Target).Content } catch { Die "Lien d'installation invalide ou remplacé : recopiez la commande depuis Mon espace." }
	if ($Kit -is [byte[]]) { $Kit = [Text.Encoding]::UTF8.GetString($Kit) }
	$Lines = $Kit -split "`r?`n"
	$Repo = ($Lines | Where-Object { $_ -like 'REPO=*' } | Select-Object -First 1) -replace '^REPO=', ''
	$GitName = ($Lines | Where-Object { $_ -like 'NAME=*' } | Select-Object -First 1) -replace '^NAME=', ''
	$GitEmail = ($Lines | Where-Object { $_ -like 'EMAIL=*' } | Select-Object -First 1) -replace '^EMAIL=', ''
	$KeyPem = [regex]::Match($Kit, '-----BEGIN[\s\S]+?-----END[^\n]+').Value
	if ($Repo -notmatch '^[\w.-]+/[\w.-]+$' -or -not $KeyPem) { Die "Réponse inattendue du lien d'installation." }
	Ok "Dépôt de l'équipe : $Repo"
} elseif ($Target -match '^[\w.-]+/[\w.-]+$') {
	$Mode = 'gh'
	$Repo = $Target
} else {
	Die "Copiez la commande complète depuis Mon espace (elle contient votre lien d'installation)."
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

# --- 3. Accès au dépôt ---------------------------------------------------------
if ($Mode -eq 'key') {
	Step 'Accès au dépôt'
	$KeyDir = Join-Path $HkHome 'keys'
	New-Item -ItemType Directory -Force -Path $KeyDir | Out-Null
	$KeyPath = Join-Path $KeyDir $RepoName
	$KnownPath = Join-Path $HkHome 'known_hosts'
	[IO.File]::WriteAllText($KeyPath, ($KeyPem -replace "`r`n", "`n") + "`n", [Text.Encoding]::ASCII)
	# Clé lisible par l'utilisateur seul (exigé par OpenSSH)
	icacls $KeyPath /inheritance:r /grant:r "$($env:USERNAME):(R,W)" | Out-Null
	[IO.File]::WriteAllText($KnownPath, (($GitHubHostKeys | ForEach-Object { "[ssh.github.com]:443 $_" }) -join "`n") + "`n", [Text.Encoding]::ASCII)
	# Chemins au format Git (barres obliques) ; SSH par le port 443, qui passe les réseaux d'entreprise
	$K = $KeyPath -replace '\\', '/'
	$KH = $KnownPath -replace '\\', '/'
	$SshCmd = "ssh -i '$K' -o IdentitiesOnly=yes -o UserKnownHostsFile='$KH' -o StrictHostKeyChecking=yes"
	$Remote = "ssh://git@ssh.github.com:443/$Repo.git"
	$env:GIT_SSH_COMMAND = $SshCmd
	git ls-remote $Remote HEAD 2>$null | Out-Null
	if ($LASTEXITCODE -ne 0) { Die "GitHub refuse l'accès au dépôt. Demandez aux organisateurs de régénérer votre accès, puis recopiez la commande." }
	Ok 'Accès personnel au dépôt installé'
} else {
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
	gh repo view $Repo --json name 2>$null | Out-Null
	if ($LASTEXITCODE -ne 0) {
		Die "Pas d'accès à $Repo. Acceptez l'invitation GitHub (https://github.com/$Repo/invitations), puis relancez la commande."
	}
}

# --- 4. Dépôt de l'équipe ------------------------------------------------------
Step "Dépôt de l'équipe : $Repo"
New-Item -ItemType Directory -Force -Path $WorkDir | Out-Null
$Fresh = $false
if (-not (Test-Path (Join-Path $Dest '.git'))) {
	if ($Mode -eq 'key') { git clone -q $Remote $Dest } else { gh repo clone $Repo $Dest -- -q }
	if ($LASTEXITCODE -ne 0) { Die 'La récupération du dépôt a échoué.' }
	Ok "Dépôt récupéré dans $Dest"
	$Fresh = $true
}
if ($Mode -eq 'key') {
	# Le dépôt utilise toujours cette clé : git (et donc Claude) peut sauvegarder sans compte GitHub
	git -C $Dest config core.sshCommand $SshCmd
	git -C $Dest remote set-url origin $Remote
	if ($GitName) { git -C $Dest config user.name $GitName }
	if ($GitEmail) { git -C $Dest config user.email $GitEmail }
}
if (-not $Fresh) {
	git -C $Dest pull --ff-only -q
	if ($LASTEXITCODE -eq 0) { Ok 'Dépôt mis à jour' } else { Warn "Mise à jour impossible (modifications locales) : on garde la version de l'ordinateur." }
}

# --- 5. Dépendances de l'outil -------------------------------------------------
Step "Dépendances de l'outil"
Push-Location $Dest
# npm.cmd et non npm : la stratégie d'exécution de PowerShell peut bloquer npm.ps1
npm.cmd install --no-audit --no-fund --loglevel=error
if ($LASTEXITCODE -ne 0) { Pop-Location; Die "L'installation des dépendances a échoué." }
Pop-Location
Ok 'Prêtes'

# --- 6. Données de Zei ---------------------------------------------------------
# Exports réels (CRM…) publiés par les organisateurs : une base SQLite par source dans data\ (jamais envoyé
# sur GitHub), plus leur documentation data\DONNEES.md, que Claude lit grâce à CLAUDE.md.
$ClaudeDoc = @'

## Les données de Zei

Le kit d'installation dépose de **vraies données de Zei** (CRM…) dans `data/` : une base SQLite par source, décrite dans `data/DONNEES.md` (tables, colonnes, comment les relier, pièges). Lis cette documentation avant de t'en servir et respecte ses règles : lecture seule, aucune valeur recopiée dans le code, rien ne sort de l'ordinateur.

@data/DONNEES.md
'@
function Sha256($f) { (Get-FileHash -Algorithm SHA256 -LiteralPath $f).Hash.ToLowerInvariant() }
if ($Mode -eq 'key') {
	$DataLines = @($Lines | Where-Object { $_ -like 'DATA=*' } | ForEach-Object { $_ -replace '^DATA=', '' })
	if ($DataLines.Count -gt 0) {
		Step 'Données de Zei'
		$DataDir = Join-Path $Dest 'data'
		New-Item -ItemType Directory -Force -Path $DataDir | Out-Null
		foreach ($d in $DataLines) {
			$slug, $sum, $size = $d -split '\s+'
			if ($slug -notmatch '^[a-z0-9-]+$' -or $sum -notmatch '^[a-f0-9]{64}$') { continue }
			$file = Join-Path $DataDir "$slug.db"
			if ((Test-Path $file) -and (Sha256 $file) -eq $sum) { Ok "$slug : déjà à jour (data\$slug.db)"; continue }
			$mo = if ($size -match '^\d+$') { [math]::Floor([double]$size / 1048576) } else { '?' }
			Write-Host "  Téléchargement de $slug ($mo Mo)"
			$part = "$file.part"
			try {
				Invoke-WebRequest -UseBasicParsing "$Target/donnees/$slug.db" -OutFile $part -ErrorAction Stop
				if ((Sha256 $part) -ne $sum) { throw 'empreinte inattendue' }
				Move-Item -Force $part $file -ErrorAction Stop
				Ok "$slug : data\$slug.db"
			} catch {
				Remove-Item -Force -ErrorAction SilentlyContinue $part
				Warn "Téléchargement de $slug impossible : relancez la commande plus tard."
			}
		}
		try {
			$doc = Join-Path $DataDir 'DONNEES.md'
			Invoke-WebRequest -UseBasicParsing "$Target/donnees" -OutFile "$doc.part" -ErrorAction Stop
			Move-Item -Force "$doc.part" $doc -ErrorAction Stop
			$ClaudeMd = Join-Path $Dest 'CLAUDE.md'
			if (-not (Select-String -Quiet -SimpleMatch 'data/DONNEES.md' -Path $ClaudeMd -ErrorAction SilentlyContinue)) {
				[IO.File]::AppendAllText($ClaudeMd, ($ClaudeDoc -replace "`r`n", "`n") + "`n", (New-Object Text.UTF8Encoding $false))
			}
			Ok 'Documentation pour Claude : data\DONNEES.md'
		} catch {
			Remove-Item -Force -ErrorAction SilentlyContinue "$doc.part"
			Warn 'Documentation des données indisponible : relancez la commande plus tard.'
		}
	}
} else {
	Step 'Données de Zei'
	Warn "Avec un compte GitHub, téléchargez les données depuis la page Données de la plateforme et rangez-les dans $Dest\data\"
}

# --- 7. Claude Code ------------------------------------------------------------
Step 'Claude Code'
if (-not (Have claude)) {
	Warn 'Installation de Claude Code'
	try { Invoke-RestMethod https://claude.ai/install.ps1 | Invoke-Expression } catch { Warn $_.Exception.Message }
	Refresh-Path
}
if (Have claude) { Ok 'Claude Code installé' } else { Warn "Claude Code n'a pas pu être installé : voyez avec votre mentor." }

# --- 8. Lancement --------------------------------------------------------------
Write-Host "`nTout est prêt !`n" -ForegroundColor Green
Write-Host "  L'outil s'ouvre dans votre navigateur : http://localhost:5173"
Write-Host '  Laissez cette fenêtre ouverte pendant le hackathon (Ctrl+C pour arrêter).'
Write-Host "`n  Pour coder avec Claude, ouvrez une NOUVELLE fenêtre PowerShell et tapez :"
Write-Host "      cd `"$Dest`"; claude" -ForegroundColor White
Write-Host '  (première fois : connectez-vous avec votre compte Claude)'
Write-Host "`n  Pour relancer l'outil plus tard : relancez la même commande d'installation."
Write-Host "  Elle met aussi à jour les données de Zei (dossier data, jamais envoyé sur GitHub).`n"
if ($env:HK_NO_START) { return }
Set-Location $Dest
npm.cmd run dev
