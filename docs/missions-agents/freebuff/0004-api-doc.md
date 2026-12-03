# Mission F4 — Documentation API GDScript
PREUVE: test -f docs/API.md && echo OK
MÉTHODE: docs/missions-agents/freebuff/0000-methode.md
DUREE: 0.5
TYPE: documentation

## Objectif
Documentation API complète des classes publiques GDScript.

## Fichier cible : `docs/API.md`

## Contenu requis

### `class_name TarotDeck`
```gdscript
static func create_deck() -> Array[Dictionary]
# Retourne paquet 78 cartes (Dict: id, suit, rank, name, label, points)
```

### `class_name TarotRules`
```gdscript
static func legal_indices(hand: Array, current_trick: Array) -> Array[int]
# Indices cartes jouables selon règles fourniture/coupe/surcoupe

static func winner_index(card_a: Dictionary, card_b: Dictionary) -> int
# 0 si card_a gagne, 1 si card_b gagne

static func ai_choose_index(hand: Array, legal: Array[int], current_trick: Array) -> int
# IA normale

static func ai_choose_index_hard(hand: Array, legal: Array[int], trick: Array) -> int
# IA difficile (mémoire, estimation)

static func ai_choose_index_mode_b(hand: Array, legal: Array[int], trick: Array, game_state: Dictionary) -> int
# IA Mode B spécialisée
```

### `class_name TarotGame`
```gdscript
func setup_mode_a1(seed: int, diff_p1: String, diff_p2: String) -> void
func setup_mode_a2(seed: int, diff_p1: String, diff_p2: String) -> void
func setup_mode_b(seed: int, diff_p1: String, diff_p2: String) -> void

func play_trick(player_card_idx: int) -> Dictionary
# Retourne: winner, cards, points, draws

func play_full_game() -> void
# Joue partie complète (pour benchmark)

func export_replay() -> String
# JSON replay

func load_replay(json: String) -> void
```

## Validation
- `docs/API.md` créé, format Markdown
- Toutes méthodes publiques documentées
- Types params/retour indiqués
- Exemples d'usage pour chaque classe