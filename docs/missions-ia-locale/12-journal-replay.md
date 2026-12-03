# Mission 12 — Journal de plis exportable + Replay
DUREE: 0.7
PREUVE: scripts/ia-modal.sh proof log

## Objectif
Journal complet de la donne, export JSON, replay pas-à-pas.

## Structure journal (JSON)
```json
{
  "seed": 20261203,
  "mode": "B",
  "first_player": "player",
  "tricks": [
    {
      "number": 1,
      "leader": "player",
      "player_card": {"id": "hearts_14", "name": "Roi ♥", "points": 9},
      "ai_card": {"id": "trump_05", "name": "Atout 5", "points": 1},
      "winner": "ai",
      "trick_points": 10,
      "player_draw": "spades_07",
      "ai_draw": "trump_12",
      "bouts_captured": {"player": [], "ai": []}
    }
  ],
  "final_score": {"player": 42.5, "ai": 48.5},
  "bouts": {"player": ["Petit"], "ai": ["21", "Excuse"]},
  "duration_ms": 185000
}
```

## Fonctionnalités

### Enregistrement automatique
- Dans `tarot_game.gd` : `trick_history.append(trick_data)` à chaque pli
- `trick_data` : tout ce qu'il faut pour replay + analyse

### Export JSON
- Bouton "Exporter" en fin de donne
- Fichier : `user://infinite_arcana/replays/seed_<mode>_<timestamp>.json`
- Compatible re-import pour replay

### Replay pas-à-pas
- Bouton "Rejouer cette graine" → charge seed, mode, rejoue
- Mode replay : auto-play avec pause 1s/pli, ou manuel (flèches)
- Affichage pli courant, cartes jouées, gagnant, points cumulés

### Affichage bouts
- Icônes Petit/21/Excuse capturés par pli
- Résumé fin : bouts joueur vs IA

## Fichiers à modifier
- `scripts/core/tarot_game.gd` : `trick_history`, `export_replay()`, `load_replay()`
- `scripts/ui/replay_controls.gd` (nouveau) : UI rejouer, pause, step
- `scenes/main.tscn` : boutons export/replay en fin de donne
- `game_controller.gd` : brancher export + replay

## Validation
- Partir Mode B, finir donne
- Cliquer "Exporter" → fichier JSON créé, structure valide
- Cliquer "Rejouer" → même donne se rejoue identiquement
- Step forward/backward fonctionne
- Export JSON rechargeable