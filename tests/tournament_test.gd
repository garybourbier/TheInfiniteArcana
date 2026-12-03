extends SceneTree

# Mission 0018 — tournoi / ladder d'IA : registre, match unique, round-robin,
# élimination, ELO, série statistique, persistance, export et configuration.
#
# La fiche décrivait une API d'un autre moteur (AIRandom/AIGreedy/AIMinimax/
# AIMCTS sur des coups abstraits, setup_mode_b(), ai_choose_move()). Ce jeu
# expose l'IA comme un index de carte (scripts/core/tarot_rules.gd) et n'a pas
# de simulateur complet : un Minimax/MCTS sur l'information cachée n'aurait
# rien à évaluer. La suite passe donc par les vrais chemins :
#   - agents de scripts/ai/ (AIRandom, AIFirstLegal, AIGreedy, AIPointHunter,
#     AIHard, AIHardModeB) enregistrés dans AIRegistry ;
#   - Tournament joue sur TarotGame.start_game_with_seed() + play_card(), les
#     deux camps pilotés par des agents ;
#   - ELORating et TournamentConfig (scripts/tools/) ;
#   - export CSV/JSON et sauvegarde/reprise du tournoi.
# Les écritures disque ne sont pas testées ici : save_state()/load_state()
# travaillent sur un dictionnaire (la persistance fichier existe déjà en 0017).

const RegistryScript = preload("res://scripts/ai/ai_registry.gd")
const TournamentScript = preload("res://scripts/tools/tournament.gd")
const ELOScript = preload("res://scripts/tools/elo_rating.gd")
const ConfigScript = preload("res://scripts/tools/tournament_config.gd")
const RandomAIScript = preload("res://scripts/ai/ai_random.gd")
const FirstLegalAIScript = preload("res://scripts/ai/ai_first_legal.gd")
const GreedyAIScript = preload("res://scripts/ai/ai_greedy.gd")
const PointHunterAIScript = preload("res://scripts/ai/ai_point_hunter.gd")
const HardAIScript = preload("res://scripts/ai/ai_hard.gd")
const HardModeBAIScript = preload("res://scripts/ai/ai_hard_mode_b.gd")

var passed := 0
var failed := 0

func run_test(name: String, condition: bool, msg: String = "") -> void:
	if condition:
		print("[PASS] %s" % name)
		passed += 1
	else:
		printerr("[FAIL] %s%s" % [name, " - " + msg if msg else ""])
		failed += 1

func _new_tournament(cfg = null):
	var tournament = TournamentScript.new(cfg)
	tournament.setup_mode_b()
	return tournament

# Type volontairement implicite : `class_name` n'entre dans le cache des
# classes qu'après un passage par l'éditeur, et la PREUVE lance le script
# directement avec --script (même contrainte que la suite 0017).
func _registry():
	var registry = RegistryScript.new()
	registry.register("random", RandomAIScript.new(7), {"name": "Aléatoire", "version": "1.0", "author": "system"})
	registry.register("first_legal", FirstLegalAIScript.new(), {"name": "Premier légal", "version": "0.9", "author": "system"})
	registry.register("greedy", GreedyAIScript.new(), {"name": "Glouton", "version": "1.0", "author": "system"})
	registry.register("point_hunter", PointHunterAIScript.new(), {"name": "Chasseur de points", "version": "1.0", "author": "system"})
	registry.register("hard", HardAIScript.new(), {"name": "Difficile", "version": "1.1", "author": "system"})
	registry.register("hard_mode_b", HardModeBAIScript.new(), {"name": "Difficile mode B", "version": "2.0", "author": "system"})
	return registry

func test_ai_registry() -> void:
	var registry = _registry()

	run_test("Registry: 6 AIs registered", registry.count() == 6)
	run_test("Registry: get by id", registry.get_agent("hard") != null)
	run_test("Registry: unknown id", registry.get_agent("inconnu") == null)
	run_test("Registry: metadata", registry.get_metadata("point_hunter")["version"] == "1.0")
	run_test("Registry: list all", registry.list_all().size() == 6)
	run_test("Registry: ids order kept", registry.ids() == ["random", "first_legal", "greedy", "point_hunter", "hard", "hard_mode_b"])
	run_test("Registry: duplicate id refused", not registry.register("hard", HardAIScript.new(), {}))
	run_test("Registry: null agent refused", not registry.register("vide", null, {}))
	run_test("Registry: create from spec", RegistryScript.create("hard_mode_b", {}).get_id() == "hard_mode_b")
	run_test("Registry: create keeps params", RegistryScript.create("random", {"seed": 42}).get_params()["seed"] == 42)
	run_test("Registry: unregister", registry.unregister("random") and registry.count() == 5)

func test_single_match() -> void:
	var tournament = _new_tournament()
	tournament.set_seed(12345)

	var result = tournament.play_match(GreedyAIScript.new(), HardAIScript.new())
	run_test("Match: returns result", result is Dictionary and not result.is_empty())
	run_test("Match: has winner", result.has("winner"))
	run_test("Match: winner is 0, 1 or draw", int(result["winner"]) in [-1, 0, 1])
	run_test("Match: has scores", result.has("scores") and (result["scores"] as Array).size() == 2)
	run_test("Match: has moves", result.has("moves") and (result["moves"] as Array).size() > 0)
	run_test("Match: moves carry card ids", str(result["moves"][0].get("card", "")) != "")
	run_test("Match: has seed", int(result["seed"]) > 0)
	run_test("Match: duration recorded", result.has("duration_ms") and int(result["duration_ms"]) >= 0)
	run_test("Match: completed legally", bool(result["completed"]) and int(result["illegal_moves"]) == 0 and not bool(result["timeout"]))
	run_test("Match: score conserved",
		bool(result["score_conserved"]) and int(result["scores"][0]) + int(result["scores"][1]) == int(result["total_points"]),
		"scores=%s total=%d" % [str(result["scores"]), int(result["total_points"])])

	var seeded_once = tournament.play_match(GreedyAIScript.new(), HardAIScript.new(), 424242)
	var seeded_twice = tournament.play_match(GreedyAIScript.new(), HardAIScript.new(), 424242)
	run_test("Match: same seed replays the same game", seeded_once["moves"] == seeded_twice["moves"])
	run_test("Match: explicit seed kept", int(seeded_once["seed"]) == 424242)
	run_test("Match: modes agree", str(seeded_once["mode"]) == "B")

func test_round_robin() -> void:
	var registry = RegistryScript.new()
	registry.register("a", RandomAIScript.new(1), {})
	registry.register("b", GreedyAIScript.new(), {})
	registry.register("c", HardAIScript.new(), {})
	registry.register("d", PointHunterAIScript.new(), {})

	var tournament = _new_tournament()
	var results = tournament.run_round_robin(registry.list_all(), 2)

	# 4 IA → 4×3 paires ordonnées × 2 = 24 matchs.
	run_test("Round-robin: 24 matches", (results["matches"] as Array).size() == 24, "obtenu %d" % (results["matches"] as Array).size())
	run_test("Round-robin: standings", (results["standings"] as Array).size() == 4)
	run_test("Round-robin: progress complete", is_equal_approx(float(results["progress"]), 1.0))

	var previous_points := 999999
	var sorted := true
	for standing in results["standings"]:
		var entry: Dictionary = standing
		if int(entry["points"]) > previous_points:
			sorted = false
		previous_points = int(entry["points"])
		run_test("Standing has fields", entry.has("ai_id") and entry.has("wins") and entry.has("losses") and entry.has("draws") and entry.has("points"))
		run_test("Standing counts all matches", int(entry["played"]) == 12, "%s : %d matchs" % [entry["ai_id"], int(entry["played"])])
		run_test("Standing records are coherent", int(entry["wins"]) + int(entry["losses"]) + int(entry["draws"]) == int(entry["played"]))
	run_test("Standings sorted by points", sorted)

	# Sièges équilibrés : chaque IA joue 6 matchs au siège « player ».
	var seats := {}
	for standing in results["standings"]:
		seats[str(standing["ai_id"])] = 0
	for match in results["matches"]:
		var entry: Dictionary = match
		if seats.has(entry["a"]):
			seats[entry["a"]] = int(seats[entry["a"]]) + 1
	var balanced := true
	for id in seats:
		if int(seats[id]) != 6:
			balanced = false
	run_test("Round-robin: 6 matches per AI per seat", balanced, "sièges : %s" % str(seats))

func test_elimination_bracket() -> void:
	var registry = RegistryScript.new()
	for index in range(8):
		var agent = RandomAIScript.new(100 + index) if index % 2 == 0 else GreedyAIScript.new()
		registry.register("ai_%d" % index, agent, {})

	var tournament = _new_tournament()
	var bracket = tournament.run_elimination(registry.list_all())

	run_test("Elimination: 8 → 4 → 2 → 1", (bracket["rounds"] as Array).size() == 3)
	run_test("Elimination: round 1 has 4 matches", bracket["rounds"][0]["matches"].size() == 4)
	run_test("Elimination: round 2 has 2 matches", bracket["rounds"][1]["matches"].size() == 2)
	run_test("Elimination: final has 1 match", bracket["rounds"][2]["matches"].size() == 1)
	run_test("Elimination: champion crowned", bracket["champion"] != null)
	run_test("Elimination: champion won the final", str(bracket["rounds"][2]["matches"][0]["winner"]) != "-1")
	run_test("Elimination: 3rd place match", bracket["third_place_match"] != null)
	run_test("Elimination: 3rd place decided", str(bracket["third_place_match"]["winner"]) == str(bracket["third_place_match"]["a"]) or str(bracket["third_place_match"]["winner"]) == str(bracket["third_place_match"]["b"]))
	run_test("Elimination: 8 matches (7 + 3rd place)", (bracket["matches"] as Array).size() == 8, "obtenu %d" % (bracket["matches"] as Array).size())

func test_elo_rating() -> void:
	var elo = ELOScript.new()
	elo.set_rating("random", 1000)
	elo.set_rating("greedy", 1200)
	elo.set_rating("minimax", 1500)
	elo.set_rating("mcts", 1600)

	run_test("ELO: ratings initialised", elo.get_rating("minimax") == 1500)
	run_test("ELO: unknown id defaults", elo.get_rating("inconnu") == 1000)

	elo.record_match("minimax", "random", "minimax")
	run_test("ELO: winner gains", elo.get_rating("minimax") > 1500)
	run_test("ELO: loser loses", elo.get_rating("random") < 1000)
	run_test("ELO: sum conserved", abs((elo.get_rating("minimax") + elo.get_rating("random")) - 2500) < 1)

	elo.record_match("greedy", "mcts", "draw")
	run_test("ELO: draw adjusts both", elo.get_rating("greedy") != 1200 and elo.get_rating("mcts") != 1600)
	run_test("ELO: draw is symmetric", abs((elo.get_rating("greedy") + elo.get_rating("mcts")) - 2800) < 1)

	var history = elo.get_history("minimax")
	run_test("ELO: history tracked", history.size() > 0)
	run_test("ELO: history has delta", history[0].has("delta") and int(history[0]["delta"]) > 0)
	run_test("ELO: history names the opponent", str(history[0]["opponent"]) == "random")

	# Un outsider qui gagne beaucoup doit dépasser le favori.
	var ladder = ELOScript.new()
	for pair in [["fort", "faible"], ["fort", "faible"], ["fort", "faible"], ["fort", "faible"], ["fort", "faible"]]:
		ladder.record_match(str(pair[0]), str(pair[1]), str(pair[1]))
	run_test("ELO: upsets raise the underdog", ladder.get_rating("faible") > ladder.get_rating("fort"))

func test_statistical_significance() -> void:
	var tournament = _new_tournament()
	# Mesuré sur 200 matchs : hard bat hard_mode_b à 65,5 % (p≈1e-5) ; c'est
	# l'écart le plus net du ladder, l'heuristique « mode B » du jeu étant plus
	# faible que la stratégie dure simple.
	var ai_strong = HardAIScript.new()
	var ai_weak = HardModeBAIScript.new()

	var results = tournament.run_match_series(ai_strong, ai_weak, 100, 42)

	run_test("Series: 100 matches", int(results["total"]) == 100)
	run_test("Series: 100 results kept", (results["matches"] as Array).size() == 100)
	run_test("Series: winrate recorded", results.has("winrate") and float(results["winrate"]) >= 0.0 and float(results["winrate"]) <= 1.0)
	run_test("Series: every match accounted", int(results["wins"]) + int(results["losses"]) + int(results["draws"]) == 100)
	run_test("Series: confidence interval", results.has("ci_95") and (results["ci_95"] as Array).size() == 2)

	var winrate := float(results["winrate"])
	var ci: Array = results["ci_95"]
	run_test("CI: lower < winrate < upper", float(ci[0]) < winrate and winrate < float(ci[1]), "ci=%s winrate=%.3f" % [str(ci), winrate])

	var p_value = tournament.binomial_test(int(results["wins"]), int(results["total"]), 0.5)
	run_test("Significance: p-value computed", p_value >= 0.0 and p_value <= 1.0)
	run_test("Significance: p-value is exact for 100/100", is_equal_approx(tournament.binomial_test(100, 100, 0.5), pow(0.5, 100) * 2.0))
	run_test("Significance: strong beats weak", p_value < 0.05, "p=%.4f winrate=%.2f" % [p_value, winrate])
	run_test("Series: winrate favours the strong AI", winrate > 0.5)

func test_tournament_persistence() -> void:
	var registry = RegistryScript.new()
	registry.register("a", GreedyAIScript.new(), {})
	registry.register("b", HardAIScript.new(), {})
	registry.register("c", HardModeBAIScript.new(), {})

	var tournament = _new_tournament()
	tournament.set_seed(999)
	tournament.start_round_robin(registry.list_all(), 4)
	run_test("Tournament: 24 matches scheduled", tournament.save_state()["total"] == 24)

	for _index in range(3):
		tournament.play_next_match()

	var state = tournament.save_state()
	run_test("Tournament save: has progress", float(state["progress"]) > 0.0)
	run_test("Tournament save: has results", (state["partial_results"] as Array).size() > 0)
	run_test("Tournament save: keeps agents", (state["agents"] as Array).size() == 3)
	run_test("Tournament save: not complete", not tournament.is_complete())

	var resumed = TournamentScript.new()
	resumed.load_state(state)
	run_test("Tournament resume: same progress", is_equal_approx(resumed.get_progress(), tournament.get_progress()))
	run_test("Tournament resume: same results", JSON.stringify(resumed.get_results()) == JSON.stringify(tournament.get_results()))

	var guard := 0
	while not resumed.is_complete() and guard < 100:
		guard += 1
		resumed.play_next_match()
	run_test("Tournament completed after resume", resumed.is_complete())
	run_test("Tournament completed: 24 results", (resumed.get_results()["matches"] as Array).size() == 24)
	run_test("Tournament completed: progress 1.0", is_equal_approx(resumed.get_progress(), 1.0))

func test_export_results() -> void:
	var registry = RegistryScript.new()
	registry.register("x", RandomAIScript.new(3), {"name": "Random"})
	registry.register("y", GreedyAIScript.new(), {"name": "Greedy"})

	var tournament = _new_tournament()
	tournament.run_round_robin(registry.list_all(), 10)

	var csv: String = tournament.export_csv()
	run_test("Export CSV: has header", csv.contains("ai_id,opponent,winner,score"))
	run_test("Export CSV: has data rows", csv.count("\n") > 2)
	run_test("Export CSV: one row per match", csv.count("\n") == 21, "lignes : %d" % csv.count("\n"))

	var json: String = tournament.export_json()
	var parsed = JSON.parse_string(json)
	run_test("Export JSON: valid", parsed is Dictionary)
	if not parsed is Dictionary:
		return
	run_test("Export JSON: has metadata", parsed.has("metadata"))
	run_test("Export JSON: has matches", parsed.has("matches") and (parsed["matches"] as Array).size() == 20)
	run_test("Export JSON: has standings", parsed.has("standings") and (parsed["standings"] as Array).size() == 2)
	run_test("Export JSON: metadata has agents", (parsed["metadata"] as Dictionary).has("agents"))
	run_test("Export JSON: metadata has mode", str(parsed["metadata"]["mode"]) == "B")
	run_test("Export JSON: standings coherent", int(parsed["standings"][0]["played"]) == 20)

func test_custom_tournament_config() -> void:
	var config = ConfigScript.new()
	config.mode = "B"
	config.seed_policy = "fixed_per_match"
	config.matches_per_pairing = 4
	config.time_limit_ms = 5000
	config.allow_draws = true
	config.scoring = {"win": 3, "draw": 1, "loss": 0}
	config.tiebreakers = ["head_to_head", "score_diff", "total_score"]

	var tournament = TournamentScript.new(config)
	run_test("Config: mode B", str(tournament.config.mode) == "B")
	run_test("Config: scoring", int(tournament.config.scoring["win"]) == 3)
	run_test("Config: tiebreakers", (tournament.config.tiebreakers as Array).size() == 3)

	var registry = RegistryScript.new()
	registry.register("a", GreedyAIScript.new(), {})
	registry.register("b", HardAIScript.new(), {})
	var results = tournament.run_round_robin(registry.list_all())
	run_test("Config: matches_per_pairing honoured", (results["matches"] as Array).size() == 8, "obtenu %d" % (results["matches"] as Array).size())
	# Barème 3/1/0 : un match donne 3 points (victoire) ou 2 (nul, 1 par camp).
	var expected_points := 0
	for match in results["matches"]:
		expected_points += 2 if int(match["winner"]) == -1 else 3
	var distributed_points := 0
	for standing in results["standings"]:
		distributed_points += int(standing["points"])
	run_test("Config: custom points scored", distributed_points == expected_points, "%d != %d" % [distributed_points, expected_points])

	# Scoring personnalisé : 1 point par victoire.
	var custom = ConfigScript.new()
	custom.mode = "B"
	custom.scoring = {"win": 1, "draw": 0, "loss": 0}
	custom.allow_draws = false
	var single = TournamentScript.new(custom)
	var result = single.play_match(HardAIScript.new(), FirstLegalAIScript.new(), 777)
	run_test("Config: draws refused leaves a decisive winner", int(result["winner"]) in [0, 1] and not bool(result["tie"]))
	run_test("Config: custom seed policy", str(single.config.seed_policy) == "fixed_per_match")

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
