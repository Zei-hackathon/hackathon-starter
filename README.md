# Hackathon IA Zei — votre outil

Une petite application web (SvelteKit + base de données SQLite) qui tourne sur l'ordinateur du chef d'équipe. Claude Code la transforme selon vos demandes.

## Installer (chef d'équipe)

Copiez la commande affichée dans **Mon espace** de la plateforme du hackathon : elle contient votre lien d'installation personnel (ne la partagez pas). Elle installe tout ce qu'il faut, récupère ce dépôt et ouvre l'outil dans le navigateur. **Aucun compte GitHub n'est nécessaire.**

- **Mac et Linux** (Terminal) :
  `curl -fsSL https://raw.githubusercontent.com/Zei-hackathon/hackathon-starter/main/kit/install.sh | bash -s -- <lien d'installation>`
- **Windows** (PowerShell) :
  `$env:HK_KIT='<lien d'installation>'; irm https://raw.githubusercontent.com/Zei-hackathon/hackathon-starter/main/kit/install.ps1 | iex`

La même commande sert à **relancer** l'outil le jour J. Avec un compte GitHub invité au dépôt, on peut aussi remplacer le lien par `<organisation>/<dépôt>`.

## Comment ça marche

1. L'outil est ouvert dans le navigateur : **http://localhost:5173**.
2. Dans un **second** terminal, allez dans le dossier de l'outil et tapez `claude` (ou ouvrez le dossier dans l'application Claude).
3. Décrivez à Claude, avec vos mots, ce que l'outil doit faire. Exemple :
   *« J'ai un fichier de suivi des demandes clients. Je veux voir le temps passé par client, et la liste des relances à faire cette semaine. »*
4. Claude modifie l'outil : la page se met à jour toute seule.
5. Recommencez : une amélioration à la fois.

## Les données de Zei

Le lien d'installation télécharge aussi de **vraies données de Zei** (CRM : affaires, entreprises, contacts…) dans le dossier `data/` de l'outil, avec leur documentation (`data/DONNEES.md`). Claude la lit : demandez-lui simplement ce que vous voulez voir (*« le chiffre d'affaires signé par mois »*). Relancer la commande récupère les mises à jour. La documentation est aussi sur la page **Données** de la plateforme du hackathon, d'où l'on peut télécharger les fichiers à la main.

Ces données sont **confidentielles** (les personnes y sont pseudonymisées) : elles restent sur l'ordinateur (le dossier `data/` n'est jamais envoyé sur GitHub) et ne se copient nulle part ailleurs.

## Les règles

- **Aucun mot de passe ni identifiant** dans vos demandes.
- **Les données restent sur l'ordinateur** : le dossier `data/` (base de l'outil, données de Zei) n'est jamais envoyé sur GitHub.
- **Petit à petit** : une demande claire à la fois, on regarde le résultat, on ajuste.

## Bloqué ?

Écrivez dans le canal du hackathon ou appelez votre mentor, qui passera vous voir.
