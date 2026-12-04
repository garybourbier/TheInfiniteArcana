# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/).

## [Unreleased]

### Added

- Mission 09 : Règles du Mode B figées (talon de 42 cartes, pioche après chaque
  pli, gagnant du pli pioche en premier, alternance de l'entameur).
- Mission 10 : IA difficile réelle en Mode B (mémoire des cartes jouées,
  estimation des points, anticipation de la pioche).
- Mission 11 : UX de pioche visible et satisfaisante (animation, cartes piochées
  mises en évidence).
- Mission 12 : Journal de plis exportable et rejeu d'une donne par graine.
- Mission 13 : Benchmark Mode B sur graines fixes (export CSV sans GPU).
- Mission 14 : Aide aux règles contextuelle dans le jeu.
- Mission 15 : Récapitulatif de fin de donne amélioré (points, bouts, plis).
- Mission 16 : Tests de régression et validation finale (10 parties manuelles).
- Mission 17 : Cartes visuelles de base dessinées par le code à partir de
  `assets/cards/card_definitions.json`.
- Mission F1 : Nettoyage du dépôt pour distribution (`.gitignore`, fichiers de
  travail hors du suivi Git).
- Mission F2 : README complet (présentation, modes, IA, installation, tests,
  structure, documentation).
- Mission F3 : CHANGELOG.md au format Keep a Changelog.
- Mission F4 : Documentation de l'API du moteur (deck, règles, partie).
- Mission F5 : Tests unitaires du moteur et des donnes reproductibles.
- Mission F6 : Presets d'export Godot (`export_presets.cfg`, cible Linux).
- Mission F7 : Intégration continue (CI/CD) pour les tests headless.
- Mission F8 : Structure des assets documentée.
- Mission F9 : Relecture orthographique de la documentation.
- Mission F10 : Benchmark local reproductible (100 donnes seedées, CSV).

### Changed

- `docs/REGLES_DUEL.md` : Excuse conforme au tarot officiel (jouable à tout
  moment, dispense de fournir la couleur et de couper, garde ses points), le
  gagnant du pli pioche en premier, alternance de l'entameur entre les donnes.

## [0.8.0] - 2026-12-03

### Added

- Mission 01 : Donnes reproductibles (graines affichées, rejouables et
  saisissables à la main).
- Mission 02 : Difficulté de l'IA (Facile, Normale, Difficile), sélectionnable
  en jeu.
- Mission 03 : Tri de la main du joueur.
- Mission 04 : Récapitulatif de donne (points, bouts, vainqueur).
- Mission 05 : Journal consultable des plis.
- Mission 06 : Simulateur de variantes pour l'équilibrage.
- Mission 07 : Aide aux règles.
- Mission 08 : Revue finale du prototype gameplay.
- Moteur de tarot complet : `scripts/core/tarot_deck.gd`,
  `scripts/core/tarot_rules.gd`, `scripts/core/tarot_game.gd`.
- Trois modes de jeu : A1 (18 cartes, sous-paquet de 36), A2 (78 cartes,
  39 chacun) et B (18 cartes + talon de 42, 39 plis).
- Paquet français de 78 cartes avec couleurs, atouts, bouts et valeurs de score
  en demi-points.
- Résolution des plis (fournir la couleur, couper, surcouper) et calcul du
  total des points.
- Tests unitaires des règles et des donnes, avec graines reproductibles.
