# Mission 10 — IA Mode B "Difficile" réelle
DUREE: 1.0
PREUVE: scripts/ia-modal.sh proof difficulty

## Objectif
Créer une IA difficile spécialisée Mode B qui utilise mémoire, estimation et anticipation.

## Spécifications techniques

### Nouvelles structures de données (dans `tarot_game.gd` ou état partie)
```gdscript
# Historique plis pour IA
var trick_history: Array[Dictionary] = []
# Cartes sorties connues
var known_played_cards: Array[String] = []  # card_id
# Compteurs pour estimation
var trumps_played: int = 0
var bouts_played: int = 0
var excuse_played: bool = false
var points_by_suit: Dictionary = {"spades": 0, "hearts": 0, "diamonds": 0, "clubs": 0}
```

### Fonction `ai_choose_index_mode_b(hand, legal, trick, game_state) -> int`

**Phase 1 — Début de donne (talon > 30 cartes)**
- Économie atouts : ne jouer atout que si forcé ou pour gagner pli important
- Forcer IA à couper : jouer couleurs où IA n'a pas la couleur
- Préserver bouts (Petit, 21, Excuse) sauf gain décisif

**Phase 2 — Milieu de donne (talon 10-30 cartes)**
- Estimer distribution restante : `(cartes_inconnues - talon) / 2` ≈ main IA
- Compter atouts restants : `21 - trumps_played`
- Si IA a peu d'atouts restants → ne pas surcouper inutilement
- Contrôler tempo : gagner plis avec cartes faibles quand possible

**Phase 3 — Fin de donne (talon < 10 cartes)**
- Comptage exact : connaître main IA par déduction
- Jouer "parfait" : maximiser points, capturer bouts adverses
- Excuse : jouer si pli perdu inévitablement (garde 4,5 pts)

### Heuristiques interdites
- ❌ Lire `human_hand` ou `talon_order`
- ❌ Connaître carte exacte qui sera piochée
- ❌ Utiliser graine pour prédire

### Heuristiques autorisées
- ✅ `known_played_cards` (cartes réellement jouées)
- ✅ `trick_history` (plis passés complets)
- ✅ `talon.size()` (nombre cartes restantes)
- ✅ Probabilités : `P(atout | cartes_inconnues) = atouts_restants / cartes_inconnues`

## Fichiers à modifier
- `scripts/core/tarot_rules.gd` : ajouter `ai_choose_index_mode_b()`
- `scripts/core/tarot_game.gd` : tracker `known_played_cards`, `trick_history`
- `scripts/core/tarot_game.gd` : appeler IA difficile en Mode B difficulté "hard"
- `tests/proofs/test_ai_difficulty.gd` : étendre avec 200 parties Mode B

## Test de validation (benchmark)
```bash
scripts/ia-modal.sh benchmark 200 20261203
```
**Critères** : IA difficile Mode B > 60 % de victoires contre l'IA normale sur 200 parties.