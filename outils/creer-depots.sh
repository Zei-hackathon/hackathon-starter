#!/usr/bin/env bash
# Crée les dépôts des équipes à partir du dépôt modèle et configure leur publication.
#
# Usage :
#   ./creer-depots.sh <organisation> <depot-modele> <nom1> [nom2 ...]
# Exemple :
#   ./creer-depots.sh zei-hackathon hackathon-starter test-pierre
#   ./creer-depots.sh zei-hackathon hackathon-starter equipe-compta equipe-rh equipe-csm
#
# Prérequis : GitHub CLI (gh) connecté avec un compte propriétaire de l'organisation
#             (gh auth login, puis gh auth refresh -s workflow).
set -euo pipefail

ORG="${1:?Organisation GitHub manquante (ex : zei-hackathon)}"
MODELE="${2:?Dépôt modèle manquant (ex : hackathon-starter)}"
shift 2
[ "$#" -ge 1 ] || { echo "Indique au moins un nom de dépôt à créer."; exit 1; }

ORG_MIN="$(echo "$ORG" | tr '[:upper:]' '[:lower:]')"

# Le dépôt modèle doit être marqué comme "template" pour pouvoir être copié.
gh repo edit "$ORG/$MODELE" --template >/dev/null

for REPO in "$@"; do
  echo "== $ORG/$REPO"

  if gh repo view "$ORG/$REPO" >/dev/null 2>&1; then
    echo "   existe déjà : on (re)configure seulement la publication"
  else
    # Public : nécessaire pour GitHub Pages sur une organisation gratuite.
    gh repo create "$ORG/$REPO" --template "$ORG/$MODELE" --public >/dev/null
    echo "   dépôt créé"
    sleep 5   # laisse GitHub finir la copie du modèle
  fi

  # 1. Active GitHub Pages en mode "GitHub Actions".
  gh api -X POST "repos/$ORG/$REPO/pages" -f build_type=workflow >/dev/null 2>&1 \
    || gh api -X PUT "repos/$ORG/$REPO/pages" -f build_type=workflow >/dev/null
  echo "   publication activée"

  # 2. Autorise la publication depuis toutes les branches
  #    (l'agent pousse sur des branches "claude/...", pas sur main).
  echo '{"deployment_branch_policy": null}' \
    | gh api -X PUT "repos/$ORG/$REPO/environments/github-pages" --input - >/dev/null
  echo "   toutes les branches autorisées à publier"

  # 3. Premier déploiement.
  sleep 3
  if gh workflow run publier.yml -R "$ORG/$REPO" >/dev/null 2>&1; then
    echo "   premier déploiement lancé"
  else
    echo "   ⚠ premier déploiement à lancer à la main : onglet Actions > Publier l'outil > Run workflow"
  fi

  echo "   -> https://$ORG_MIN.github.io/$REPO/  (disponible d'ici 1 à 2 minutes)"
done
