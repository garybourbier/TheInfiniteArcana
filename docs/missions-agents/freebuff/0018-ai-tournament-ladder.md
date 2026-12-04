# Mission 0018 — Système tournoi/ladder IA (évaluation, classement)
PREUVE: test -f tests/tournament_test.gd && godot --headless --path . --script res://tests/tournament_test.gd
MÉTHODE: docs/missions-agents/freebuff/0000-methode.md
DUREE: 1.5
TYPE: feature

## Objectif
Implémenter et valider un système de tournoi/ladder pour évaluer les IA entre elles : round-robin, élimination, ELO, statistiques, export résultats.

## Contenu du fichier `tests/tournament_test.gd`

```gdscript
extends SceneTree

var passed = 0
var failed = 0

func _init():
    pass

func run_test(name: String, condition: bool, msg: String = "") -> void:
    if condition:
        print("[PASS] %s" % name)
        passed += 1
    else:
        printerr("[FAIL] %s%s" % [name, " - " + msg if msg else ""])
        failed += 1

func test_ai_registry() -> void:
    # Registre des IA disponibles avec métadonnées
    var registry = AIRegistry.new()
    
    registry.register("random", AIRandom.new(), {"name": "Aléatoire", "version": "1.0", "author": "system"})
    registry.register("greedy", AIGreedy.new(), {"name": "Glouton", "version": "1.0", "author": "system"})
    registry.register("minimax_1", AIMinimax.new(1), {"name": "Minimax d=1", "version": "1.0", "author": "system"})
    registry.register("minimax_3", AIMinimax.new(3), {"name": "Minimax d=3", "version": "1.1", "author": "system"})
    registry.register("mcts_100", AIMCTS.new(100), {"name": "MCTS 100", "version": "1.0", "author": "system"})
    registry.register("hard_mode_b", AIHardModeB.new(), {"name": "Mode B Difficile", "version": "2.0", "author": "system"})
    
    run_test("Registry: 6 AIs registered", registry.count() == 6)
    run_test("Registry: get by id", registry.get("minimax_3") != null)
    run_test("Registry: metadata", registry.get_metadata("mcts_100")["version"] == "1.0")
    run_test("Registry: list all", registry.list_all().size() == 6)

func test_single_match() -> void:
    # Match unique entre 2 IA
    var tournament = Tournament.new()
    tournament.setup_mode_b()
    tournament.set_seed(12345)
    
    var ai1 = AIGreedy.new()
    var ai2 = AIMinimax.new(2)
    
    var result = tournament.play_match(ai1, ai2)
    
    run_test("Match: returns result", result != null)
    run_test("Match: has winner", result.has("winner"))
    run_test("Match: winner 0 or 1", result["winner"] in [0, 1])
    run_test("Match: has scores", result.has("scores"))
    run_test("Match: scores array[2]", result["scores"].size() == 2)
    run_test("Match: has moves", result.has("moves"))
    run_test("Match: has seed", result["seed"] == 12345)
    run_test("Match: duration recorded", result.has("duration_ms"))

func test_round_robin() -> void:
    # Round-robin : chaque IA contre chaque autre (aller-retour)
    var registry = AIRegistry.new()
    registry.register("a", AIRandom.new(), {})
    registry.register("b", AIGreedy.new(), {})
    registry.register("c", AIMinimax.new(1), {})
    registry.register("d", AIMinimax.new(2), {})
    
    var tournament = Tournament.new()
    tournament.setup_mode_b()
    
    var results = tournament.run_round_robin(registry.list_all(), matches_per_pairing=2)
    
    # 4 IA → 4*3 = 12 paires × 2 = 24 matchs
    run_test("Round-robin: 24 matches", results["matches"].size() == 24)
    run_test("Round-robin: standings", results["standings"].size() == 4)
    
    # Vérifier classement trié par points
    var prev_points = 999
    for standing in results["standings"]:
        run_test("Standings sorted", standing["points"] <= prev_points)
        prev_points = standing["points"]
        run_test("Standing has fields", standing.has("ai_id") and standing.has("wins") and standing.has("losses") and standing.has("draws") and standing.has("points"))

func test_elimination_bracket() -> void:
    # Tableau à élimination directe (power of 2)
    var registry = AIRegistry.new()
    for i in 8:
        registry.register("ai_%d" % i, AIRandom.new(), {})
    
    var tournament = Tournament.new()
    tournament.setup_mode_b()
    
    var bracket = tournament.run_elimination(registry.list_all())
    
    run_test("Elimination: 8 → 4 → 2 → 1", bracket["rounds"].size() == 3)
    run_test("Elimination: round 1 has 4 matches", bracket["rounds"][0]["matches"].size() == 4)
    run_test("Elimination: round 2 has 2 matches", bracket["rounds"][1]["matches"].size() == 2)
    run_test("Elimination: final has 1 match", bracket["rounds"][2]["matches"].size() == 1)
    run_test("Elimination: champion crowned", bracket["champion"] != null)
    run_test("Elimination: 3rd place match", bracket.has("third_place_match"))

func test_elo_rating() -> void:
    # Système ELO pour ladder persistant
    var elo = ELORating.new()
    
    # Ratings initiaux
    elo.set_rating("random", 1000)
    elo.set_rating("greedy", 1200)
    elo.set_rating("minimax", 1500)
    elo.set_rating("mcts", 1600)
    
    # Match: minimax (1500) bat random (1000)
    elo.record_match("minimax", "random", winner="minimax")
    
    run_test("ELO: winner gains", elo.get_rating("minimax") > 1500)
    run_test("ELO: loser loses", elo.get_rating("random") < 1000)
    run_test("ELO: sum conserved", abs((elo.get_rating("minimax") + elo.get_rating("random")) - 2500) < 1)
    
    # Match nul
    elo.record_match("greedy", "mcts", winner="draw")
    run_test("ELO: draw adjusts both", elo.get_rating("greedy") != 1200 and elo.get_rating("mcts") != 1600)
    
    # Historique
    var history = elo.get_history("minimax")
    run_test("ELO: history tracked", history.size() > 0)
    run_test("ELO: history has delta", history[0].has("delta"))

func test_statistical_significance() -> void:
    # Test significativité statistique (bootstrap / test t)
    var tournament = Tournament.new()
    tournament.setup_mode_b()
    
    var ai_strong = AIMinimax.new(3)
    var ai_weak = AIGreedy.new()
    
    # 100 matchs
    var results = tournament.run_match_series(ai_strong, ai_weak, 100, seed_base=42)
    
    run_test("Series: 100 matches", results["total"] == 100)
    run_test("Series: winrate recorded", results.has("winrate"))
    run_test("Series: confidence interval", results.has("ci_95"))
    
    var ci = results["ci_95"]
    run_test("CI: lower < winrate < upper", ci[0] < results["winrate"] and results["winrate"] < ci[1])
    
    # Significativité : winrate > 50% avec p < 0.05
    var p_value = tournament.binomial_test(results["wins"], results["total"], 0.5)
    run_test("Significance: p-value computed", p_value >= 0 and p_value <= 1)
    run_test("Significance: strong beats weak", p_value < 0.05)

func test_tournament_persistence() -> void:
    # Sauvegarde/chargement tournoi en cours
    var tournament = Tournament.new()
    tournament.setup_mode_b()
    tournament.set_seed(999)
    
    var registry = AIRegistry.new()
    registry.register("a", AIGreedy.new(), {})
    registry.register("b", AIMinimax.new(2), {})
    registry.register("c", AIMCTS.new(50), {})
    
    tournament.start_round_robin(registry.list_all(), matches_per_pairing=4)
    
    # Jouer quelques matchs
    for _ in 3:
        tournament.play_next_match()
    
    var save = tournament.save_state()
    run_test("Tournament save: has progress", save["progress"] > 0)
    run_test("Tournament save: has results", save["partial_results"].size() > 0)
    
    # Reprendre
    var tournament2 = Tournament.new()
    tournament2.load_state(save)
    
    run_test("Tournament resume: same progress", tournament2.get_progress() == tournament.get_progress())
    run_test("Tournament resume: same results", tournament2.get_results() == tournament.get_results())
    
    # Finir
    while not tournament2.is_complete():
        tournament2.play_next_match()
    
    run_test("Tournament completed after resume", tournament2.is_complete())

func test_export_results() -> void:
    # Export CSV/JSON pour analyse externe
    var tournament = Tournament.new()
    tournament.setup_mode_b()
    
    var registry = AIRegistry.new()
    registry.register("x", AIRandom.new(), {"name": "Random"})
    registry.register("y", AIGreedy.new(), {"name": "Greedy"})
    
    tournament.run_round_robin(registry.list_all(), matches_per_pairing=10)
    
    var csv = tournament.export_csv()
    run_test("Export CSV: has header", csv.contains("ai_id,opponent,winner,score"))
    run_test("Export CSV: has data rows", csv.count("\n") > 2)
    
    var json = tournament.export_json()
    var parsed = JSON.parse_string(json)
    run_test("Export JSON: valid", parsed.error == OK)
    run_test("Export JSON: has metadata", parsed.result.has("metadata"))
    run_test("Export JSON: has matches", parsed.result.has("matches"))
    run_test("Export JSON: has standings", parsed.result.has("standings"))

func test_custom_tournament_config() -> void:
    # Configuration tournoi personnalisée
    var config = TournamentConfig.new()
    config.mode = "B"
    config.seed_policy = "fixed_per_match"  # ou "fixed_tournament", "random"
    config.matches_per_pairing = 4
    config.time_limit_ms = 5000
    config.allow_draws = true
    config.scoring = {"win": 3, "draw": 1, "loss": 0}
    config.tiebreakers = ["head_to_head", "score_diff", "total_score"]
    
    var tournament = Tournament.new(config)
    
    run_test("Config: mode B", tournament.config.mode == "B")
    run_test("Config: scoring", tournament.config.scoring["win"] == 3)
    run_test("Config: tiebreakers", tournament.config.tiebreakers.size() == 3)

func _initialize() -> void:
    print("=== AI Tournament/Ladder Tests ===")
    test_ai_registry()
    test_single_match()
    test_round_robin()
    test_elimination_bracket()
    test_elo_rating()
    test_statistical_significance()
    test_tournament_persistence()
    test_export_results()
    test_custom_tournament_config()
    print("=== Results: %d passed, %d failed ===" % [passed, failed])
    quit(failed)

func _main() -> void:
    _initialize()
```

## Classes requises

### `scripts/ai/ai_base.gd`
```gdscript
class_name AIBase
extends RefCounted

@abstract func choose_move(game_state: Dictionary, legal_moves: Array) -> int
@abstract func get_name() -> String
@abstract func get_version() -> String
```

### `scripts/ai/ai_random.gd`
```gdscript
class_name AIRandom
extends AIBase

func choose_move(game_state, legal_moves):
    return legal_moves.pick_random()

func get_name(): return "Random"
func get_version(): return "1.0"
```

### `scripts/ai/ai_greedy.gd`
```gdscript
class_name AIGreedy
extends AIBase

func choose_move(game_state, legal_moves):
    var best = legal_moves[0]
    var best_score = -INF
    for move in legal_moves:
        var score = _evaluate_move(game_state, move)
        if score > best_score:
            best_score = score
            best = move
    return best

func _evaluate_move(state, move): ...
func get_name(): return "Greedy"
func get_version(): return "1.0"
```

### `scripts/ai/ai_minimax.gd`
```gdscript
class_name AIMinimax
extends AIBase

var max_depth: int = 3

func _init(depth: int = 3):
    max_depth = depth

func choose_move(game_state, legal_moves):
    var best = legal_moves[0]
    var best_val = -INF
    for move in legal_moves:
        var val = _minimax(game_state, move, max_depth, false)
        if val > best_val:
            best_val = val
            best = move
    return best

func _minimax(state, move, depth, maximizing): ...
func get_name(): return "Minimax d=%d" % max_depth
func get_version(): return "1.0"
```

### `scripts/ai/ai_mcts.gd`
```gdscript
class_name AIMCTS
extends AIBase

var iterations: int = 100

func _init(iters: int = 100):
    iterations = iters

func choose_move(game_state, legal_moves):
    # MCTS standard
    var root = MCTSNode.new(game_state)
    for _ in iterations:
        var node = _select(root)
        var reward = _simulate(node)
        _backpropagate(node, reward)
    return _best_child(root).move

func get_name(): return "MCTS %d" % iterations
func get_version(): return "1.0"
```

### `scripts/ai/ai_hard_mode_b.gd`
```gdscript
class_name AIHardModeB
extends AIBase

func choose_move(game_state, legal_moves):
    # Utilise le moteur Mode B difficile existant
    var game = TarotGame.new()
    game.deserialize_state(game_state)
    return game.ai_choose_move()

func get_name(): return "Hard Mode B"
func get_version(): return "2.0"
```

### `scripts/tools/tournament.gd`
```gdscript
class_name Tournament
extends RefCounted

var config: TournamentConfig
var current_matches: Array
var results: Dictionary
var progress: float = 0.0

func _init(cfg: TournamentConfig = null):
    config = cfg or TournamentConfig.new()

func setup_mode_b(): ...
func set_seed(seed: int): ...

func play_match(ai1: AIBase, ai2: AIBase, seed: int = -1) -> Dictionary: ...

func run_round_robin(ais: Array[AIBase], matches_per_pairing: int = 2) -> Dictionary: ...

func run_elimination(ais: Array[AIBase]) -> Dictionary: ...

func run_match_series(ai1: AIBase, ai2: AIBase, count: int, seed_base: int = 0) -> Dictionary: ...

func start_round_robin(ais: Array, matches_per_pairing: int): ...
func play_next_match() -> bool: ...
func is_complete() -> bool: ...
func get_progress() -> float: ...
func get_results() -> Dictionary: ...

func save_state() -> Dictionary: ...
func load_state(state: Dictionary) -> void: ...

func export_csv() -> String: ...
func export_json() -> String: ...

func binomial_test(wins: int, total: int, p: float) -> float: ...
```

### `scripts/tools/elo_rating.gd`
```gdscript
class_name ELORating
extends RefCounted

const K_FACTOR = 32

var ratings: Dictionary = {}
var history: Dictionary = {}

func set_rating(id: String, rating: int): ...
func get_rating(id: String) -> int: ...

func record_match(id1: String, id2: String, winner: String) -> void:
    var r1 = get_rating(id1)
    var r2 = get_rating(id2)
    var e1 = 1.0 / (1.0 + pow(10, (r2 - r1) / 400.0))
    var e2 = 1.0 - e1
    
    var s1 = 1.0 if winner == id1 else (0.5 if winner == "draw" else 0.0)
    var s2 = 1.0 - s1
    
    var new_r1 = r1 + K_FACTOR * (s1 - e1)
    var new_r2 = r2 + K_FACTOR * (s2 - e2)
    
    ratings[id1] = round(new_r1)
    ratings[id2] = round(new_r2)
    
    _add_history(id1, round(new_r1 - r1), winner)
    _add_history(id2, round(new_r2 - r2), winner)

func get_history(id: String) -> Array: ...
func _add_history(id: String, delta: int, winner: String): ...
```

### `scripts/tools/tournament_config.gd`
```gdscript
class_name TournamentConfig
extends Resource

@export var mode: String = "B"
@export var seed_policy: String = "fixed_per_match"
@export var matches_per_pairing: int = 2
@export var time_limit_ms: int = 5000
@export var allow_draws: bool = true
@export var scoring: Dictionary = {"win": 3, "draw": 1, "loss": 0}
@export var tiebreakers: Array = ["head_to_head", "score_diff", "total_score"]
```

## Validation
- Registre IA : 6+ IA enregistrées avec métadonnées
- Match unique : résultat complet (winner, scores, moves, seed, duration)
- Round-robin : n×(n-1) matchs, classement trié par points
- Élimination : bracket power-of-2, champion + 3e place
- ELO : mise à jour correcte, conservation somme, historique
- Significativité : intervalle confiance 95%, test binomial p-value
- Persistance : save/resume tournoi en cours
- Export : CSV + JSON valides avec métadonnées
- Config personnalisable : mode, seed, scoring, tiebreakers