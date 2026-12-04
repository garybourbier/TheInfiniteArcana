# Mission F2 — README.md complet & à jour
PREUVE: test -f README.md && grep -q 'The Infinite Arcana' README.md && grep -q 'Godot 4.6' README.md && echo OK
MÉTHODE: docs/missions-agents/freebuff/0000-methode.md
DUREE: 0.4
TYPE: documentation

## Objectif
README.md professionnel, complet, avec badges, installation, commandes, captures.

## Structure cible

```markdown
# The Infinite Arcana

[![Godot 4.6](https://img.shields.io/badge/Godot-4.6-blue)](https://godotengine.org)
[![License](https://img.shields.io/badge/License-Proprietary-red)](LICENSE.md)
[![Status](https://img.shields.io/badge/Status-Prototype-yellow)](ROADMAP.md)

Prototype 2D de duel de tarot français (78 cartes) contre une IA. Godot 4.6.

## 🎮 Jouer
```bash
# Ouvrir dans Godot 4.6
godot --path infinite-arcana

# Ou headless (tests)
./scripts/ia-modal.sh test
```

## 🎯 Modes de jeu
| Mode | Cartes | Pioche | Plis | Description |
|------|--------|--------|------|-------------|
| **B** ⭐ | 18 + talon 42 | 1/pli (gagnant 1er) | 39 | **Mode principal** |
| A1 | 18 (sous-paquet 36) | Non | 18 | Court |
| A2 | 39 (paquet complet) | Non | 39 | Complet |

## 🤖 IA
- **Facile** : coups légaux aléatoires
- **Normale** : gagne pli au moindre coût
- **Difficile** : mémoire, estimation, anticipation (Mode B)

## 📦 Installation
1. Installer Godot 4.6
2. Cloner le dépôt
3. Ouvrir `project.godot`
4. Lancer scène `scenes/main.tscn`

## 🧪 Tests & Benchmark
```bash
# Tests unitaires
./scripts/ia-modal.sh test

# Benchmark 100 parties Mode B
./scripts/ia-modal.sh benchmark 100 20261203

# Missions IA (Modal + Freebuff)
./scripts/ia-modal.sh run 09
```

## 📁 Structure
```
infinite-arcana/
├── scripts/core/      # Moteur (deck, rules, game)
├── scripts/ui/        # Interface
├── scripts/tools/     # Benchmark, export
├── scenes/            # Scènes Godot
├── assets/            # Cartes, sons, polices
├── tests/             # Tests unitaires
├── docs/              # Règles, missions, API
└── export_presets.cfg # Exports multiplateformes
```

## 📜 Licence
Code propriétaire. Voir `LICENSE.md`.
```

## Validation
- Badges affichés
- Commandes testées
- Structure reflétant repo réel
- Liens vers docs/MISSIONS_TERMINEES.md, ROADMAP.md