#!/usr/bin/env bash
# Kit d'installation du Hackathon Zei — macOS et Linux
#
#   curl -fsSL https://raw.githubusercontent.com/Zei-hackathon/hackathon-starter/main/kit/install.sh | bash -s -- <organisation>/<dépôt>
#
# Installe ce qui manque (Git, Node.js, GitHub CLI, Claude Code), connecte GitHub, récupère le dépôt
# de l'équipe, installe ses dépendances et lance l'outil. Relancer la commande met tout à jour et relance l'outil.
# Variables facultatives : HK_DIR (dossier de travail, défaut ~/hackathon).

set -euo pipefail

REPO="${1:-${HK_REPO:-}}"
NODE_LINE="latest-v26.x"                  # Node.js LTS installé si besoin
HK_HOME="$HOME/.hackathon-zei"            # outils installés par le kit (sans droits administrateur)
WORKDIR="${HK_DIR:-$HOME/hackathon}"

# --- Affichage -----------------------------------------------------------------
if [ -t 1 ]; then G=$'\e[32m'; Y=$'\e[33m'; R=$'\e[31m'; B=$'\e[1m'; N=$'\e[0m'; else G=; Y=; R=; B=; N=; fi
step() { printf '\n%s▸ %s%s\n' "$B" "$*" "$N"; }
ok()   { printf '  %s✓%s %s\n' "$G" "$N" "$*"; }
warn() { printf '  %s!%s %s\n' "$Y" "$N" "$*"; }
die()  { printf '\n%s✗ %s%s\n\n' "$R" "$*" "$N" >&2; exit 1; }
have() { command -v "$1" >/dev/null 2>&1; }
# Les questions interactives lisent le clavier, pas le script reçu par « curl | bash »
tty_in() { if [ -r /dev/tty ]; then "$@" </dev/tty; else "$@"; fi; }

printf '\n%sHackathon Zei · kit d’installation%s\n' "$B" "$N"

case "$REPO" in
	*/*) ;;
	*) die "Indiquez le dépôt de l'équipe, par exemple : … | bash -s -- Zei-hackathon/hackathon-mon-equipe" ;;
esac
REPO_NAME="${REPO##*/}"
DEST="$WORKDIR/$REPO_NAME"

# --- Système -------------------------------------------------------------------
OS="$(uname -s)"
case "$OS" in
	Darwin) PLATFORM=darwin ;;
	Linux) PLATFORM=linux ;;
	*) die "Système non pris en charge : $OS. Sous Windows, utilisez la commande PowerShell." ;;
esac
case "$(uname -m)" in
	arm64 | aarch64) ARCH=arm64 ;;
	x86_64 | amd64) ARCH=x64 ;;
	*) die "Processeur non pris en charge : $(uname -m)" ;;
esac
mkdir -p "$HK_HOME/bin"
export PATH="$HK_HOME/bin:$HK_HOME/node/bin:$HOME/.local/bin:$PATH"

# Ajoute nos dossiers au PATH des prochains terminaux (une seule fois)
persist_path() {
	local line='export PATH="$HOME/.hackathon-zei/bin:$HOME/.hackathon-zei/node/bin:$HOME/.local/bin:$PATH" # hackathon-zei'
	local rc
	# Fichier du shell par défaut (zsh sur Mac, bash sur Linux), créé si besoin, plus ceux qui existent déjà
	local main="$HOME/.bashrc"
	[ "$PLATFORM" = darwin ] && main="$HOME/.zshrc"
	for rc in "$main" "$HOME/.zshrc" "$HOME/.bashrc" "$HOME/.bash_profile" "$HOME/.profile"; do
		[ "$rc" = "$main" ] || [ -f "$rc" ] || continue
		grep -q '# hackathon-zei' "$rc" 2>/dev/null || printf '\n%s\n' "$line" >>"$rc"
	done
}

sha256() { if have sha256sum; then sha256sum "$1" | awk '{print $1}'; else shasum -a 256 "$1" | awk '{print $1}'; fi; }

# --- 1. Git --------------------------------------------------------------------
step "Git"
if [ "$PLATFORM" = darwin ]; then
	if ! xcode-select -p >/dev/null 2>&1; then
		warn "Installation des outils de développement Apple : acceptez la fenêtre qui s'ouvre."
		xcode-select --install >/dev/null 2>&1 || true
		until xcode-select -p >/dev/null 2>&1; do sleep 5; done
	fi
elif ! have git; then
	warn "Installation de Git (votre mot de passe peut être demandé)"
	if have apt-get; then tty_in sudo apt-get update -qq && tty_in sudo apt-get install -y -qq git curl ca-certificates
	elif have dnf; then tty_in sudo dnf install -y -q git
	elif have yum; then tty_in sudo yum install -y -q git
	elif have pacman; then tty_in sudo pacman -Sy --noconfirm git
	elif have zypper; then tty_in sudo zypper -q install -y git
	else die "Installez Git avec le gestionnaire de paquets de votre distribution, puis relancez."
	fi
fi
ok "$(git --version)"

# --- 2. Node.js ----------------------------------------------------------------
step "Node.js"
node_ok() { have node && node -e 'const [a,b]=process.versions.node.split(".").map(Number);process.exit(a>22||(a===22&&b>=13)?0:1)' 2>/dev/null; }
if ! node_ok; then
	warn "Installation de Node.js (version LTS) dans $HK_HOME/node"
	tmp="$(mktemp -d)"
	file="$(curl -fsSL "https://nodejs.org/dist/$NODE_LINE/SHASUMS256.txt" | awk -v p="-$PLATFORM-$ARCH.tar.gz" '$2 ~ p"$" {print $1" "$2}')"
	[ -n "$file" ] || die "Impossible de trouver Node.js pour $PLATFORM-$ARCH."
	sum="${file%% *}"; name="${file##* }"
	curl -fSL --progress-bar "https://nodejs.org/dist/$NODE_LINE/$name" -o "$tmp/$name"
	[ "$(sha256 "$tmp/$name")" = "$sum" ] || die "Le téléchargement de Node.js est corrompu, relancez la commande."
	rm -rf "$HK_HOME/node" && mkdir -p "$HK_HOME/node"
	tar -xzf "$tmp/$name" -C "$HK_HOME/node" --strip-components=1
	rm -rf "$tmp"
	hash -r
	node_ok || die "Node.js ne démarre pas après installation."
fi
ok "Node.js $(node -v)"

# --- 3. GitHub CLI -------------------------------------------------------------
step "GitHub"
if ! have gh; then
	warn "Installation de GitHub CLI dans $HK_HOME/bin"
	tag="$(curl -fsSLI -o /dev/null -w '%{url_effective}' https://github.com/cli/cli/releases/latest)"
	ver="${tag##*/v}"
	tmp="$(mktemp -d)"
	if [ "$PLATFORM" = darwin ]; then
		ghArch=$([ "$ARCH" = arm64 ] && echo arm64 || echo amd64)
		curl -fsSL "https://github.com/cli/cli/releases/download/v$ver/gh_${ver}_macOS_${ghArch}.zip" -o "$tmp/gh.zip"
		unzip -q "$tmp/gh.zip" -d "$tmp"
	else
		ghArch=$([ "$ARCH" = arm64 ] && echo arm64 || echo amd64)
		curl -fsSL "https://github.com/cli/cli/releases/download/v$ver/gh_${ver}_linux_${ghArch}.tar.gz" | tar -xz -C "$tmp"
	fi
	cp "$tmp"/gh_*/bin/gh "$HK_HOME/bin/gh" && chmod +x "$HK_HOME/bin/gh"
	rm -rf "$tmp"
	hash -r
fi
if ! gh auth status -h github.com >/dev/null 2>&1; then
	warn "Connexion à GitHub : un code s'affiche, puis le navigateur s'ouvre pour le saisir."
	tty_in gh auth login -h github.com -p https -w
fi
gh auth setup-git -h github.com >/dev/null
login="$(gh api user --jq .login)"
ok "Connecté à GitHub : $login"
if [ -z "$(git config --global user.name || true)" ]; then
	git config --global user.name "$(gh api user --jq '.name // .login')"
	git config --global user.email "$(gh api user --jq '"\(.id)+\(.login)@users.noreply.github.com"')"
fi

# --- 4. Dépôt de l'équipe ------------------------------------------------------
step "Dépôt de l'équipe : $REPO"
if ! gh repo view "$REPO" --json name >/dev/null 2>&1; then
	die "Pas d'accès à $REPO. Acceptez l'invitation GitHub (https://github.com/$REPO/invitations), puis relancez la commande."
fi
mkdir -p "$WORKDIR"
if [ -d "$DEST/.git" ]; then
	git -C "$DEST" pull --ff-only -q && ok "Dépôt mis à jour" || warn "Mise à jour impossible (modifications locales) : on garde la version de l'ordinateur."
else
	gh repo clone "$REPO" "$DEST" -- -q
	ok "Dépôt récupéré dans $DEST"
fi

# --- 5. Dépendances de l'outil -------------------------------------------------
step "Dépendances de l'outil"
(cd "$DEST" && npm install --no-audit --no-fund --loglevel=error)
ok "Prêtes"

# --- 6. Claude Code ------------------------------------------------------------
step "Claude Code"
if ! have claude; then
	warn "Installation de Claude Code"
	curl -fsSL https://claude.ai/install.sh | bash
	hash -r
fi
have claude && ok "Claude Code installé" || warn "Claude Code n'a pas pu être installé : voyez avec votre mentor."

persist_path

# --- 7. Lancement --------------------------------------------------------------
cat <<EOF

${G}${B}Tout est prêt !${N}

  L'outil s'ouvre dans votre navigateur : ${B}http://localhost:5173${N}
  Laissez cette fenêtre ouverte pendant le hackathon (Ctrl+C pour arrêter).

  ${B}Pour coder avec Claude${N}, ouvrez un ${B}nouveau${N} terminal et tapez :
      cd "$DEST" && claude
  (première fois : connectez-vous avec votre compte Claude)

  Pour relancer l'outil plus tard : relancez la même commande d'installation.

EOF
[ -n "${HK_NO_START:-}" ] && exit 0
cd "$DEST"
# Le clavier (et non le script reçu par « curl | bash ») pour pouvoir arrêter avec Ctrl+C
if [ -r /dev/tty ]; then exec npm run dev </dev/tty; else exec npm run dev; fi
