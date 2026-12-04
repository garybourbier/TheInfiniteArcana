# Relecture orthographe et grammaire

Relecture du 3 décembre 2026, mission F9.

## Outils

Aucun correcteur automatique français n'a pu être utilisé :

- **LanguageTool** : absent de la machine (`languagetool` introuvable) ;
- **cspell** : absent (aucun binaire local, aucun `node_modules/.bin/cspell`) ;
- **hunspell** : binaire présent, mais **aucun dictionnaire français installé**
  (`fr_FR` introuvable dans `/usr/share/hunspell` et `/usr/share/myspell`) ;
- **aspell** et les modules Python `language_tool_python` / `spellchecker` :
  absents.

La relecture est donc **manuelle**, fichier par fichier. Aucune vérification
automatique n'est affirmée.

## Périmètre relu

- `README.md` ;
- `docs/*.md` : `API.md`, `DECISIONS_DE_REGLES_OUVERTES.md`, `export.md`,
  `MISSIONS_TERMINEES.md`, `REGLES_DUEL.md`, `ROADMAP.md` ;
- `docs/missions-ia-locale/*.md` (dont `00-lire-moi.md`) ;
- `docs/missions-agents/freebuff/*.md` (fiches de mission, aucune correction
  nécessaire) ;
- `scripts/**/*.gd` : commentaires et chaînes d'interface ;
- `scripts/ia-modal.sh` : messages d'usage et d'erreur ;
- `scenes/main.tscn` : aucun texte d'interface (l'interface est construite par
  `scripts/ui/game_controller.gd`).

## Corrections appliquées

| Fichier | Avant | Après |
| --- | --- | --- |
| `README.md` | `100 donnes seedées dans A1, A2 et B` | `100 donnes reproductibles dans A1, A2 et B` |
| `README.md` | Anglicisme anglais pour « espace de travail » (première occurrence) | `les autres projets de l'espace de travail` |
| `README.md` | Même anglicisme, deuxième occurrence | `le budget mensuel dur de 30 $ dans l'espace de travail Modal` |
| `docs/export.md` | `Binaires générés dans build/, ignoré par Git.` (accord fautif) | `Les binaires sont générés dans build/, un dossier ignoré par Git.` |
| `docs/export.md` | Verbe anglais pour « téléverser » | `Sur itch.io : téléverser index.html…` |
| `docs/API.md` | `les cartes de l'As à 10 valent 1` | `les cartes de l'As au 10 valent 1` |
| `docs/API.md` | `Symbole unicode par couleur` | `Symbole Unicode par couleur` |
| `docs/API.md` | `piques, cœurs, carreaux, trèfle, atouts` | `piques, cœurs, carreaux, trèfles, atouts` |
| `docs/REGLES_DUEL.md` | `Pas d'enchères, chien, contrat, appel au Roi ni primes` | `Pas d'enchères, de chien, de contrat, d'appel au Roi ni de primes` |
| `docs/DECISIONS_DE_REGLES_OUVERTES.md` | `**Premier entameur** :` | `**Entame du premier pli** :` |
| `docs/missions-ia-locale/00-lire-moi.md` | Même anglicisme que dans le README | `crédit mensuel à l'espace de travail` |
| `scripts/core/tarot_rules.gd` | Commentaire d'en-tête en anglais (`Two-player prototype rules…`) | `Règles du prototype à deux joueurs, dérivées des obligations du tarot français…` |
| `scripts/core/tarot_game.gd` | `(Excuse 4.5 pts conservée par %s)` | `(Excuse 4,5 pts conservée par %s)` |
| `scripts/ui/game_controller.gd` | `couper si l'on est chicane` (construction fautive) | `couper si l'on n'a pas la couleur` |

## Points laissés en suspens

- **Termes techniques conservés** : `preset`, `asset`, `gameplay`, `replay`,
  `stub`, `no-op` et les noms de colonnes CSV restent tels quels. Ils
  appartiennent au vocabulaire Godot, au nom des dossiers (`assets/`,
  `export_presets.cfg`) ou à l'API documentée ; les traduire casserait les
  correspondances avec le code.
- **Ponctuation** : les espaces avant `:` et `;` sont présents et homogènes ;
  aucune espace insécable n'a été introduite, Markdown ne la préservant pas de
  façon fiable.
- **`chicane`** : le mot existe au jeu de cartes, mais « être chicane » est
  fautif ; la formulation explicite « ne pas avoir la couleur » a été préférée
  dans l'interface.
- La fiche de mission mentionne `docs/missions-freebuff/*.md` : ce dossier
  n'existe pas dans le dépôt, rien à relire.
