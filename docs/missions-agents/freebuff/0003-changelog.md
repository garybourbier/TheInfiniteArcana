# Mission F3 — CHANGELOG.md
PREUVE: test -f CHANGELOG.md && grep -q 'Keep a Changelog' CHANGELOG.md && echo OK
MÉTHODE: docs/missions-agents/freebuff/0000-methode.md
DUREE: 0.2
TYPE: documentation

## Objectif
CHANGELOG.md au format Keep a Changelog, retraçant les missions 01 à 17.

## Format
```markdown
# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/).

## [Unreleased]

### Added
- Mission 09-17: Mode B core rules, IA difficile, UX pioche, journal/replay, benchmark, aide, récapitulatif, tests, cartes visuelles
- Mission F1-F10: Freebuff missions (cleanup, README, CHANGELOG, API doc, tests, CI/CD, assets, spellcheck, benchmark local)

### Changed
- REGLES_DUEL.md: Excuse tarot officiel, gagnant pioche premier, alternance entameur

## [0.8.0] - 2026-12-03
### Added
- Mission 01-08: Donnes reproductibles, difficulté IA, tri main, récapitulatif, journal, simulateur, aide règles, revue finale
- tarot_deck.gd, tarot_rules.gd, tarot_game.gd: Moteur tarot complet
- 3 modes: A1, A2, B
- Tests unitaires, graines reproductibles
```

## Validation
- Format Keep a Changelog respecté
- Toutes missions 01-17 + F1-F10 listées
- Dates cohérentes