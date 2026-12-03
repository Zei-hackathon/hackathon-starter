# Design system Zei : règles d'interface

L'outil doit ressembler à un écran de la plateforme Zei. Ce fichier résume les règles du **design system Zei** qui s'appliquent à une application. La référence complète, accessible avec un compte Zei, est ici : https://claude.ai/artifact/JfhBSHtsQzTg3QgH5ccvdn

Si une demande de l'équipe va contre ces règles (bouton violet, titre en couleur, émojis…), propose la version conforme et explique en une phrase pourquoi. Si elle insiste, fais ce qu'elle demande.

## Le principe

- Style **application**, pas site marketing : fond blanc uni, interface calme et dense, pensée comme un tableau de bord. Pas de dégradé, pas de bandeau sombre, pas de photo.
- Les couleurs, rayons et classes sont déjà dans `src/app.css`. **Réutilise ses classes et ses variables** (`var(--vert)`, `var(--bordure)`…). N'écris pas de couleur en dur (`#…`) dans une page. S'il manque un style, ajoute une classe dans `src/app.css` avec les variables existantes.

## Couleurs

| Rôle | Variable | Valeur | Règle |
|---|---|---|---|
| Action principale | `--vert` (survol `--vert-fonce`) | `#58b897` | Pour le bouton principal et la donnée à mettre en avant. **Un seul élément vert dominant par zone.** Jamais de texte vert sur blanc (contraste trop faible), jamais de vert décoratif. |
| Texte sur le vert | `--marine` | `#0b1628` | Le texte posé sur du vert est bleu marine, **jamais blanc**. |
| Texte | `--marine` / `--texte` | `#0b1628` / `#5d6b80` | Marine pour le texte principal et les titres, `--texte` pour le texte secondaire (`.muted`). |
| Neutres | `--slate-50` à `--slate-300`, `--gris-clair`, `--bordure` | `#f6fafd` → `#dce6f2` | Gamme froide, légèrement bleutée. **Jamais de gris chaud** (beige, gris pur). |
| Liens | `--neon` | `#4347e8` | Liens texte uniquement. **Jamais de bouton bleu néon ou violet.** |
| Alerte, erreur | `--jaune` → `--orange` → `--rouge` | `#ecc238` → `#ed9038` → `#e55549` | Les niveaux d'alerte vont de l'ambre au rouge, pas du vert au rouge. Rouge pour les erreurs et les suppressions. |
| Piliers ESG | `--vert`, `--violet`, `--bleu` | env. `#58b897`, social `#c470cf`, gouv. `#6c84f1` | Seulement pour distinguer Environnement, Social et Gouvernance. |
| IA | `--ia` | `#d85fe0` | Réservé à ce qui parle d'IA. |

**Graphiques** : la série principale en vert, les autres en slate (`--slate-300`) ou en bleu néon. Les couleurs ESG ne servent que pour les trois piliers.

## Typographie

- **Poppins** uniquement (déjà chargée). Pas d'autre police, pas d'empattements.
- Titres en **Semi Bold (600)**, couleur marine. **Jamais de titre en couleur.** Pour mettre une partie du titre en valeur : de l'italique, en fin de phrase (`<h1>Nos demandes, <em>en un coup d'œil</em></h1>`).
- Texte courant : 16 px, interligne 1,5.
- **Surtitre** (`.eyebrow`) : petites majuscules espacées en bleu néon, au-dessus d'un titre. C'est la seule place pour du texte coloré.
- **Casse de phrase** partout : « Ajouter un fournisseur », pas « Ajouter Un Fournisseur ». Majuscules réservées aux noms propres (Zei, CSRD…).

## Formes

- Cartes (`.card`) : fond blanc, bordure slate de 1 px, coins arrondis à **17 px** (`--rayon`). Ombre absente ou très légère (`--ombre`).
- Surfaces atténuées (zone vide, survol de ligne) : `--gris-clair`. **Pas de cartes blanches dans un grand bloc gris** : c'est la carte elle-même qui porte le fond.
- Champs (`.input`) : coins à 6 px.
- Boutons : **carré arrondi** (10 px), hauteur 40 px. La **pilule** (`.pill`) est réservée aux étiquettes, statuts et filtres, pas aux boutons.

## Boutons

- `.btn .btn-primary` : action principale, en vert. **Un seul par écran ou par zone.**
- `.btn .btn-secondary` : actions d'outil (filtrer, exporter, annuler, modifier), en slate.
- `.btn .btn-danger` : suppression ou action irréversible.
- `.btn .btn-ghost` : action discrète dans une ligne de tableau.
- Jamais de bouton en dégradé, bleu néon ou violet.

## Icônes et images

- Icônes d'interface : la librairie **Lucide** (`npm install @lucide/svelte`), au trait, de 16 à 24 px.
- **Aucun émoji dans l'interface.**
- Logo : `static/logo-zei.svg`, en haut à gauche, sans le déformer ni le recolorer.

## Les textes de l'interface

- En français, courts et concrets.
- Boutons : un verbe d'action (« Ajouter », « Exporter en Excel », « Relancer le client »).
- Menus et titres qui concernent l'utilisateur : à la première personne (« Mes demandes », « Ma semaine »). Messages et aides : au « vous ».
- État vide : une phrase qui dit quoi faire (« Aucune demande pour l'instant. Ajoutez la première avec le bouton ci-dessus. »).

## Vérification avant de dire « c'est prêt »

- Un seul bouton vert par zone, les autres en slate.
- Titres en marine, Semi Bold, sans couleur ; casse de phrase partout.
- Aucune couleur en dur dans les pages, aucun émoji, aucun gris chaud.
