# The Infinite Arcana

[![Godot 4.6](https://img.shields.io/badge/Godot-4.6-blue)](https://godotengine.org)
[![License](https://img.shields.io/badge/License-Proprietary-red)](LICENSE.md)
[![Status](https://img.shields.io/badge/Status-Prototype-yellow)](docs/ROADMAP.md)

Prototype 2D de duel de tarot français (78 cartes) contre une IA. Godot 4.6.

Le projet sert à valider la boucle de jeu — distribution, plis, pioche et
adversaire — avant de produire les graphismes et d'ajouter du contenu. Les
règles du duel 1 contre 1 sont des hypothèses de prototype, documentées dans
[`docs/REGLES_DUEL.md`](docs/REGLES_DUEL.md) ; elles ne reproduisent pas le
règlement officiel du tarot, qui se joue à 3–5 joueurs, mais utilisent bien la
structure et les valeurs des cartes françaises.

## 🎮 Jouer

```bash
# Ouvrir le projet dans Godot 4.6 (ou ouvrir project.godot depuis l'éditeur)
godot --path .

# Ou lancer les tests sans interface graphique
./scripts/ia-modal.sh test
```

Dans le jeu : choisis le mode (A1, A2 ou B) et le niveau de l'IA en haut de
l'écran, puis clique sur une carte non grisée pour la jouer. Les cartes
illégales sont grisées, la souris fait défiler les grandes mains et « Nouvelle
donne » relance une distribution. Chaque donne affiche sa graine : « Rejouer
cette graine » reproduit la même distribution, et une graine saisie à la main
permet de comparer A1, A2 et B sur des cartes identiques.

## 🎯 Modes de jeu

| Mode | Cartes | Pioche | Plis | Description |
|------|--------|--------|------|-------------|
| **B** ⭐ | 18 + talon 42 | 1/pli (gagnant 1er) | 39 | **Mode principal** |
| A1 | 18 (sous-paquet 36) | Non | 18 | Court |
| A2 | 39 (paquet complet) | Non | 39 | Complet |

- **A1** : 18 cartes par joueur, tirées d'un sous-paquet de 36 ; les 42 autres
  restent hors de la donne.
- **A2** : les 78 cartes sont distribuées, 39 par joueur.
- **B** : 18 cartes initiales chacun, puis le gagnant du pli pioche en premier
  et chaque joueur reprend une carte jusqu'à épuisement du talon, soit 39 plis.

## 🤖 IA

Trois niveaux, sélectionnables en jeu :

- **Facile** : coups légaux aléatoires ;
- **Normale** : gagne le pli au moindre coût, heuristique simple ;
- **Difficile** : mémoire des cartes jouées, estimation des points et
  anticipation de la pioche (spécifique au Mode B).

L'IA ne triche pas : elle ne voit que sa main, le pli courant et l'historique
public. Le simulateur de benchmark oppose deux IA « normales ».

## 📦 Installation

1. Installer Godot 4.6 (version standard, rendu GL Compatibility).
2. Cloner le dépôt.
3. Ouvrir `project.godot` dans l'éditeur, ou lancer `godot --path .`.
4. La scène principale est `scenes/main.tscn`.

Aucun asset externe n'est requis pour ce prototype : les cartes sont dessinées
par le code. Le dossier `assets/` ne contient que des placeholders documentés
(atlas de cartes, sons de 0,1 s, polices DejaVu Sans, deux shaders) : chaque
sous-dossier a un README qui décrit le format et la régénération.

| Dossier | Contenu | Documentation |
|---------|---------|---------------|
| `assets/cards/` | `atlas_cards.png`, `card_back.png`, `card_definitions.json` | `assets/cards/README.md` |
| `assets/sounds/` | 5 effets OGG (pioche, pli, talon vide) | `assets/sounds/README.md` |
| `assets/fonts/` | DejaVu Sans Regular et Bold | `assets/fonts/README.md` |
| `assets/shaders/` | `card_hover.gdshader`, `card_draw.gdshader` | `assets/shaders/README.md` |

## 🧪 Tests & Benchmark

```bash
# Tests unitaires (import headless + tests des règles et des donnes)
./scripts/ia-modal.sh test

# Benchmark local : 100 donnes reproductibles dans A1, A2 et B (CSV, sans GPU)
./scripts/ia-modal.sh benchmark 100 20261202

# Missions IA (Modal + Freebuff), une mission à la fois
./scripts/ia-modal.sh run 09
```

Le benchmark produit les colonnes `mode`, `seed_start`, `games`,
`avg_tricks`, `avg_player_points`, `avg_ai_points`, `ties_percent`,
`avg_player_bouts`, `avg_ai_bouts` et `avg_duration_ms`.

Mesures brutes observées sur `benchmark 100 20261202` :

- **A1** : 18,00 plis, 20,83 vs 22,07 pts, 3,00 % d'égalités, 0,71 vs 0,90 bouts ;
- **A2** : 39,00 plis, 46,39 vs 44,61 pts, 2,00 % d'égalités, 1,59 vs 1,41 bouts ;
- **B** : 39,00 plis, 44,89 vs 46,11 pts, 3,00 % d'égalités, 1,43 vs 1,57 bouts.

Limites : le simulateur oppose deux IA heuristiques simples, sans mémoire des
plis ni stratégie d'atout avancée, et le joueur 1 entame toujours le premier
pli. Ces mesures ne suffisent pas à conclure qu'une variante est équilibrée.

## 📁 Structure

```text
infinite-arcana/
├── scripts/core/       # Moteur (deck, règles, partie, benchmark)
├── scripts/ui/         # Interface (contrôleur, sélection, graines)
├── scripts/tools/      # Entrée CLI du benchmark
├── scripts/ia-modal.sh # Tests, benchmark et missions
├── scenes/             # Scènes Godot (main)
├── assets/             # Placeholders : cartes, sons, polices, shaders
├── tests/              # Tests (test_game.gd et tests/proofs/)
├── docs/               # Règles, feuille de route, décisions, missions
├── LICENSE.md          # Licence propriétaire
├── export_presets.cfg  # Presets d'export (Linux, Windows, Web)
└── project.godot       # Projet Godot 4.6
```

## 📚 Documentation

- [Règles du duel](docs/REGLES_DUEL.md) — format 1 contre 1, plis, pioche, score ;
- [Décisions de règles ouvertes](docs/DECISIONS_DE_REGLES_OUVERTES.md) — points
  encore à arbitrer ;
- [Feuille de route](docs/ROADMAP.md) — prochaines étapes gameplay ;
- [Missions terminées](docs/MISSIONS_TERMINEES.md) — historique des missions 01–08
  et suivi des missions Mode B ;
- [Missions IA locales](docs/missions-ia-locale/00-lire-moi.md) — fiches jouées
  par l'orchestrateur Modal.

## 🕹️ Jouabilité actuelle

- paquet logique complet, couleurs, atouts, bouts et valeur de score ;
- obligation de fournir la couleur, couper si l'on n'a pas la couleur,
  surcouper à l'atout si possible ;
- résolution des plis, total des points et récapitulatif de donne ;
- journal des plis consultable, tri de la main, aide aux règles ;
- donne complète jouable dans les trois modes, avec graines reproductibles.

Pas encore de construction de deck, reliques, personnages, boss,
modificateurs, multijoueur ni illustrations finales.

## 🖥️ IA / Modal

Le projet réutilise le script déjà présent sur la machine :
`~/bin/ai gpu-cloud modal ...`. Aucun serveur ni secret Modal n'est dupliqué
dans ce dépôt. La commande projet est [`scripts/ia-modal.sh`](scripts/ia-modal.sh) ;
les missions séquentielles sont dans `docs/missions-ia-locale/`.

Modèle conseillé : `qwen3-coder:30b` sur le L40S Modal déjà utilisé par
l'orchestrateur. Le modèle Ollama fait environ 19 GB en Q4 et est conçu pour les
tâches agentiques de code ; il tient donc dans les 48 GB du L40S. Le script ne
lit ni n'affiche les jetons ; la configuration reste dans
`~/ai-orchestrator/state/modal-ollama.env`.

Les 30 $ sont un crédit mensuel, pas 30 heures réservées. Le tarif Modal du
L40S est d'environ 1,95 $/h, soit environ 15 heures GPU brutes si aucun autre
coût n'est compté ; le CPU, la mémoire et les autres projets de l'espace de travail
consomment aussi le crédit. Les missions sont estimées à 5,2 heures GPU au
maximum théorique (environ 10,15 $ de GPU seul) : ce sont des estimations, pas
des limites techniques. Avant usage, vérifie le budget mensuel dur de 30 $ dans
l'espace de travail Modal, qui couvre tous ses projets. Le déploiement demandé par le
script arrête un conteneur après 3 heures et réduit après 3 minutes
d'inactivité ; aucune mission n'est lancée automatiquement.

## 📜 Licence

Code propriétaire, tous droits commerciaux réservés. Voir
[`LICENSE.md`](LICENSE.md). Les poids du modèle et leurs licences restent
soumis à la licence du fournisseur ; le modèle n'est pas ajouté au dépôt.
