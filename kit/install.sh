#!/usr/bin/env bash
# Kit d'installation du Hackathon Zei — macOS et Linux
#
# Chef d'équipe (lien personnel copié depuis Mon espace, aucun compte GitHub nécessaire) :
#   curl -fsSL https://raw.githubusercontent.com/Zei-hackathon/hackathon-starter/main/kit/install.sh | bash -s -- https://<plateforme>/kit/<secret>
# Avec un compte GitHub invité au dépôt :
#   curl -fsSL https://raw.githubusercontent.com/Zei-hackathon/hackathon-starter/main/kit/install.sh | bash -s -- <organisation>/<dépôt>
#
# Installe ce qui manque (Git, Node.js, Claude Code, et GitHub CLI en mode compte GitHub), récupère le dépôt
# de l'équipe, installe ses dépendances, télécharge les données de Zei (lien personnel) et lance l'outil. Relancer la commande met tout à jour et relance l'outil.
# Variables facultatives : HK_DIR (dossier de travail, défaut ~/hackathon).

set -euo pipefail

TARGET="${1:-${HK_KIT:-${HK_REPO:-}}}"
NODE_LINE="latest-v26.x"                  # Node.js LTS installé si besoin
HK_HOME="$HOME/.hackathon-zei"            # outils et clés installés par le kit (sans droits administrateur)
WORKDIR="${HK_DIR:-$HOME/hackathon}"

# Clés officielles des serveurs SSH de GitHub (https://api.github.com/meta), port 443 compris
GITHUB_HOST_KEYS='ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIOMqqnkVzrm0SdG6UOoqKLsabgH5C9okWi0dh2l9GKJl
ecdsa-sha2-nistp256 AAAAE2VjZHNhLXNoYTItbmlzdHAyNTYAAAAIbmlzdHAyNTYAAABBBEmKSENjQEezOmxkZMy7opKgwFB9nkt5YRrYMjNuG5N87uRgg6CLrbo5wAdT/y6v0mKV0U2w0WZ2YB/++Tpockg=
ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAABgQCj7ndNxQowgcQnjshcLrqPEiiphnt+VTTvDP6mHBL9j1aNUkY4Ue1gvwnGLVlOhGeYrnZaMgRK6+PKCUXaDbC7qtbW8gIkhL7aGCsOr/C56SJMy/BCZfxd1nWzAOxSDPgVsmerOBYfNqltV9/hWCqBywINIR+5dIg6JTJ72pcEpEjcYgXkE2YEFXV1JHnsKgbLWNlhScqb2UmyRkQyytRLtL+38TGxkxCflmO+5Z8CSSNY7GidjMIZ7Q4zMjA2n1nGrlTDkzwDCsw+wqFPGQA179cnfGWOWRVruj16z6XyvxvjJwbz0wQZ75XK5tKSb7FNyeIEs4TT4jk+S4dhPeAUC5y+bDYirYgM4GC7uEnztnZyaVWQ7B381AK4Qdrwt51ZqExKbQpTUNn+EjqoTwvqNj4kqx5QUCI0ThS/YkOxJCXmPUWZbhjpCg56i+2aB6CmK2JGhn57K5mj0MNdBXA4/WnwH6XoPWJzK5Nyu2zB3nAZp+S5hpQs+p1vN1/wsjk='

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

# --- Mode : lien personnel (clé de déploiement) ou compte GitHub ---------------
case "$TARGET" in
	http://*/kit/* | https://*/kit/*) MODE=key; TARGET="${TARGET%/}" ;;
	*/*) MODE=gh; REPO="$TARGET" ;;
	*) die "Copiez la commande complète depuis Mon espace (elle se termine par votre lien d'installation)." ;;
esac

if [ "$MODE" = key ]; then
	step "Lien d'installation"
	KIT="$(curl -fsSL "$TARGET")" || die "Lien d'installation invalide ou remplacé : recopiez la commande depuis Mon espace."
	REPO="$(printf '%s\n' "$KIT" | sed -n 's/^REPO=//p' | head -1)"
	GIT_NAME="$(printf '%s\n' "$KIT" | sed -n 's/^NAME=//p' | head -1)"
	GIT_EMAIL="$(printf '%s\n' "$KIT" | sed -n 's/^EMAIL=//p' | head -1)"
	case "$REPO" in */*) ;; *) die "Réponse inattendue du lien d'installation." ;; esac
	ok "Dépôt de l'équipe : $REPO"
fi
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
	if have apt-get; then tty_in sudo apt-get update -qq && tty_in sudo apt-get install -y -qq git openssh-client curl ca-certificates
	elif have dnf; then tty_in sudo dnf install -y -q git openssh-clients
	elif have yum; then tty_in sudo yum install -y -q git openssh-clients
	elif have pacman; then tty_in sudo pacman -Sy --noconfirm git openssh
	elif have zypper; then tty_in sudo zypper -q install -y git openssh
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

# --- 3. Accès au dépôt ---------------------------------------------------------
if [ "$MODE" = key ]; then
	step "Accès au dépôt"
	KEY="$HK_HOME/keys/$REPO_NAME"
	KNOWN="$HK_HOME/known_hosts"
	mkdir -p "$HK_HOME/keys" && chmod 700 "$HK_HOME/keys"
	(umask 077 && printf '%s\n' "$KIT" | sed -n '/-----BEGIN/,/-----END/p' >"$KEY")
	grep -q 'PRIVATE KEY' "$KEY" || die "Réponse inattendue du lien d'installation (clé absente)."
	printf '%s\n' "$GITHUB_HOST_KEYS" | sed 's/^/[ssh.github.com]:443 /' >"$KNOWN"
	# SSH par le port 443 (celui du web) : passe aussi les réseaux d'entreprise qui bloquent le port 22
	SSH_CMD="ssh -i '$KEY' -o IdentitiesOnly=yes -o UserKnownHostsFile='$KNOWN' -o StrictHostKeyChecking=yes"
	REMOTE="ssh://git@ssh.github.com:443/$REPO.git"
	GIT_SSH_COMMAND="$SSH_CMD" git ls-remote "$REMOTE" HEAD >/dev/null 2>&1 \
		|| die "GitHub refuse l'accès au dépôt. Demandez aux organisateurs de régénérer votre accès, puis recopiez la commande."
	ok "Accès personnel au dépôt installé"
else
	step "GitHub"
	if ! have gh; then
		warn "Installation de GitHub CLI dans $HK_HOME/bin"
		tag="$(curl -fsSLI -o /dev/null -w '%{url_effective}' https://github.com/cli/cli/releases/latest)"
		ver="${tag##*/v}"
		ghArch=$([ "$ARCH" = arm64 ] && echo arm64 || echo amd64)
		tmp="$(mktemp -d)"
		if [ "$PLATFORM" = darwin ]; then
			curl -fsSL "https://github.com/cli/cli/releases/download/v$ver/gh_${ver}_macOS_${ghArch}.zip" -o "$tmp/gh.zip"
			unzip -q "$tmp/gh.zip" -d "$tmp"
		else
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
	ok "Connecté à GitHub : $(gh api user --jq .login)"
	if [ -z "$(git config --global user.name || true)" ]; then
		git config --global user.name "$(gh api user --jq '.name // .login')"
		git config --global user.email "$(gh api user --jq '"\(.id)+\(.login)@users.noreply.github.com"')"
	fi
	gh repo view "$REPO" --json name >/dev/null 2>&1 \
		|| die "Pas d'accès à $REPO. Acceptez l'invitation GitHub (https://github.com/$REPO/invitations), puis relancez la commande."
fi

# --- 4. Dépôt de l'équipe ------------------------------------------------------
step "Dépôt de l'équipe : $REPO"
mkdir -p "$WORKDIR"
if [ ! -d "$DEST/.git" ]; then
	if [ "$MODE" = key ]; then
		GIT_SSH_COMMAND="$SSH_CMD" git clone -q "$REMOTE" "$DEST"
	else
		gh repo clone "$REPO" "$DEST" -- -q
	fi
	ok "Dépôt récupéré dans $DEST"
	FRESH=1
fi
if [ "$MODE" = key ]; then
	# Le dépôt utilise toujours cette clé : git (et donc Claude) peut sauvegarder sans compte GitHub
	git -C "$DEST" config core.sshCommand "$SSH_CMD"
	git -C "$DEST" remote set-url origin "$REMOTE"
	[ -n "$GIT_NAME" ] && git -C "$DEST" config user.name "$GIT_NAME"
	[ -n "$GIT_EMAIL" ] && git -C "$DEST" config user.email "$GIT_EMAIL"
fi
if [ -z "${FRESH:-}" ]; then
	git -C "$DEST" pull --ff-only -q && ok "Dépôt mis à jour" || warn "Mise à jour impossible (modifications locales) : on garde la version de l'ordinateur."
fi

# --- 5. Dépendances de l'outil -------------------------------------------------
step "Dépendances de l'outil"
(cd "$DEST" && npm install --no-audit --no-fund --loglevel=error)
ok "Prêtes"

# --- 6. Données de Zei ---------------------------------------------------------
# Exports réels (CRM…) publiés par les organisateurs : une base SQLite par source dans data/ (jamais envoyé
# sur GitHub), plus leur documentation data/DONNEES.md, que Claude lit grâce à CLAUDE.md.
claude_doc() {
	grep -q 'data/DONNEES.md' "$DEST/CLAUDE.md" 2>/dev/null && return 0
	cat >>"$DEST/CLAUDE.md" <<'DOC'

## Les données de Zei

Le kit d'installation dépose de **vraies données de Zei** (CRM…) dans `data/` : une base SQLite par source, décrite dans `data/DONNEES.md` (tables, colonnes, comment les relier, pièges). Lis cette documentation avant de t'en servir et respecte ses règles : lecture seule, aucune valeur recopiée dans le code, rien ne sort de l'ordinateur.

@data/DONNEES.md
DOC
}
if [ "$MODE" = key ]; then
	DATA_LINES="$(printf '%s\n' "$KIT" | sed -n 's/^DATA=//p')"
	if [ -n "$DATA_LINES" ]; then
		step "Données de Zei"
		mkdir -p "$DEST/data"
		while read -r slug sum size; do
			case "$slug" in '' | *[!a-z0-9-]*) continue ;; esac
			case "$sum" in '' | *[!a-f0-9]*) continue ;; esac
			case "$size" in '' | *[!0-9]*) size=0 ;; esac
			file="$DEST/data/$slug.db"
			if [ -f "$file" ] && [ "$(sha256 "$file")" = "$sum" ]; then
				ok "$slug : déjà à jour (data/$slug.db)"
				continue
			fi
			printf '  Téléchargement de %s (%s Mo)\n' "$slug" "$((size / 1048576))"
			if curl -fSL --progress-bar "$TARGET/donnees/$slug.db" -o "$file.part" && [ "$(sha256 "$file.part")" = "$sum" ]; then
				mv -f "$file.part" "$file"
				ok "$slug : data/$slug.db"
			else
				rm -f "$file.part"
				warn "Téléchargement de $slug impossible : relancez la commande plus tard."
			fi
		done <<LISTE
$DATA_LINES
LISTE
		if curl -fsSL "$TARGET/donnees" -o "$DEST/data/DONNEES.md.part"; then
			mv -f "$DEST/data/DONNEES.md.part" "$DEST/data/DONNEES.md"
			claude_doc
			ok "Documentation pour Claude : data/DONNEES.md"
		else
			rm -f "$DEST/data/DONNEES.md.part"
			warn "Documentation des données indisponible : relancez la commande plus tard."
		fi
	fi
else
	step "Données de Zei"
	warn "Avec un compte GitHub, téléchargez les données depuis la page Données de la plateforme et rangez-les dans $DEST/data/"
fi

# --- 7. Claude Code ------------------------------------------------------------
step "Claude Code"
if ! have claude; then
	warn "Installation de Claude Code"
	curl -fsSL https://claude.ai/install.sh | bash
	hash -r
fi
have claude && ok "Claude Code installé" || warn "Claude Code n'a pas pu être installé : voyez avec votre mentor."

persist_path

# --- 8. Lancement --------------------------------------------------------------
cat <<EOF

${G}${B}Tout est prêt !${N}

  L'outil s'ouvre dans votre navigateur : ${B}http://localhost:5173${N}
  Laissez cette fenêtre ouverte pendant le hackathon (Ctrl+C pour arrêter).

  ${B}Pour coder avec Claude${N}, ouvrez un ${B}nouveau${N} terminal et tapez :
      cd "$DEST" && claude
  (première fois : connectez-vous avec votre compte Claude)

  Pour relancer l'outil plus tard : relancez la même commande d'installation.
  Elle met aussi à jour les données de Zei (dossier data/, jamais envoyé sur GitHub).

EOF
[ -n "${HK_NO_START:-}" ] && exit 0
cd "$DEST"
# Le clavier (et non le script reçu par « curl | bash ») pour pouvoir arrêter avec Ctrl+C
if [ -r /dev/tty ]; then exec npm run dev </dev/tty; else exec npm run dev; fi
