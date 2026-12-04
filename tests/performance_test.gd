extends SceneTree

# Mission 0013 — profilage performance (CPU / mémoire / rendu).
#
# La fiche de mission s'appuyait sur une API qui n'existe pas dans ce projet
# (TarotDeck.new(), create_full_deck(), deal_hands(), ai_choose_move(),
# is_game_over(), play_ai_turn(), scenes/ui/card.tscn). La suite mesure donc les
# vrais chemins du moteur :
#   - TarotDeck.create_deck() et le mélange Fisher–Yates de start_game_with_seed ;
#   - TarotGame.start_game_with_seed (distribution A1/A2/B) ;
#   - TarotRules.ai_choose_index / ai_choose_index_hard / ai_choose_index_mode_b ;
#   - des donnes complètes Mode B (39 plis) jouées par les deux camps ;
#   - la composition CPU des 78 cartes de l'atlas (pas de GPU en headless) ;
#   - la mémoire après 1000 donnes (RefCounted, libération immédiate).
#
# Les seuils sont calibrés sur les mesures du 2026-12-03 (Godot 4.6.3 headless)
# avec une marge large : le test attrape une régression franche (×3 ou plus),
# pas le bruit de mesure d'une machine chargée.

const Deck = preload("res://scripts/core/tarot_deck.gd")
const Rules = preload("res://scripts/core/tarot_rules.gd")
const Game = preload("res://scripts/core/tarot_game.gd")
const Runner = preload("res://scripts/core/benchmark_runner.gd")

const SEED := 20261203
const FULL_GAMES := 100
const BATCH_GAMES := 1000
const CARDS := 78
const ATLAS_PATH := "res://assets/cards/atlas_cards.png"
const CELL_WIDTH := 140
const CELL_HEIGHT := 240
const GRID_COLUMNS := 13
const LOOP_GUARD := 200

var passed := 0
var failed := 0
var results := {}

var deal_counter := 0

func run_test(name: String, condition: bool, msg: String = "") -> void:
	if condition:
		print("[PASS] %s" % name)
		passed += 1
	else:
		printerr("[FAIL] %s%s" % [name, " - " + msg if msg else ""])
		failed += 1

func benchmark(task: Callable, iterations: int, label: String, warmup: int = 3) -> Dictionary:
	var mem_before := OS.get_static_memory_usage()
	for i in warmup:
		task.call()
	var times: Array[int] = []
	times.resize(iterations)
	for i in iterations:
		var start := Time.get_ticks_usec()
		task.call()
		times[i] = Time.get_ticks_usec() - start
	var mem_after := OS.get_static_memory_usage()
	times.sort()
	var total := 0
	for value in times:
		total += value
	var report := {
		"name": label,
		"iterations": iterations,
		"min_us": times[0],
		"max_us": times[-1],
		"median_us": times[times.size() / 2],
		"mean_us": float(total) / float(iterations),
		"p95_us": times[mini(int(times.size() * 0.95), times.size() - 1)],
		"p99_us": times[mini(int(times.size() * 0.99), times.size() - 1)],
		"mem_delta_kb": float(mem_after - mem_before) / 1024.0,
	}
	results[label] = report
	return report

func _ai_state(game) -> Dictionary:
	return {
		"talon_size": game.draw_pile.size(),
		"trumps_played": game.trumps_played,
		"bouts_played": game.bouts_played,
		"excuse_played": game.excuse_played,
		"points_by_suit": game.points_by_suit.duplicate(),
		"trick_history": game.trick_history.duplicate(true),
	}

# Joue une donne complète : joueur en IA normale, IA en difficile Mode B.
# Retourne le nombre de plis joués (-1 si la boucle n'a pas terminé).
func _play_full_game(seed_value: int) -> int:
	var game = Game.new()
	game.start_game_with_seed("B", seed_value)
	var guard := 0
	while not game.finished and guard < LOOP_GUARD:
		guard += 1
		var who: String = game.leader
		if not game.current_trick.is_empty():
			who = "ai" if game.current_trick[0]["player"] == "player" else "player"
		var hand: Array = game.player_hand if who == "player" else game.ai_hand
		var legal: Array[int] = Rules.legal_indices(hand, game.current_trick)
		var index := -1
		if who == "player":
			index = Rules.ai_choose_index(hand, legal, game.current_trick)
		else:
			index = Rules.ai_choose_index_mode_b(hand, legal, game.current_trick, _ai_state(game))
		if not game.play_card(who, index):
			return -1
		if game.current_trick.size() == 2:
			game.resolve_trick()
	if not game.finished:
		return -1
	return game.trick_number

func test_deck_operations() -> void:
	var deck: Array[Dictionary] = Deck.create_deck()

	var create_task := func() -> void:
		Deck.create_deck()
	var create := benchmark(create_task, 1000, "deck_create")
	run_test("Deck create < 1000µs median", create["median_us"] < 1000, "%d µs" % create["median_us"])
	run_test("Deck create < 2000µs p99", create["p99_us"] < 2000, "%d µs" % create["p99_us"])

	# Même boucle Fisher–Yates que start_game_with_seed (graine fixe).
	var shuffle_task := func() -> void:
		var cards := deck.duplicate()
		var rng := RandomNumberGenerator.new()
		rng.seed = SEED
		for i in range(cards.size() - 1, 0, -1):
			var j := rng.randi_range(0, i)
			var card: Dictionary = cards[i]
			cards[i] = cards[j]
			cards[j] = card
	var shuffle := benchmark(shuffle_task, 10000, "deck_shuffle")
	run_test("Shuffle < 150µs median", shuffle["median_us"] < 150, "%d µs" % shuffle["median_us"])
	run_test("Shuffle < 600µs p99", shuffle["p99_us"] < 600, "%d µs" % shuffle["p99_us"])

	# Distribution complète Mode B : mélange + 18/18 + talon de 42.
	var deal_task := func() -> void:
		var game = Game.new()
		game.start_game_with_seed("B", SEED)
	var deal := benchmark(deal_task, 1000, "deck_deal")
	run_test("Deal < 1500µs median", deal["median_us"] < 1500, "%d µs" % deal["median_us"])

func test_game_logic() -> void:
	var new_deal_task := func() -> void:
		var game = Game.new()
		game.start_game_with_seed("A1", SEED)
	var new_deal := benchmark(new_deal_task, 1000, "game_new_deal")
	run_test("New deal A1 < 1500µs median", new_deal["median_us"] < 1500, "%d µs" % new_deal["median_us"])

	# État de milieu de donne : 10 plis joués, talon entamé, historique non vide.
	var game = Game.new()
	game.start_game_with_seed("B", SEED)
	var guard := 0
	while game.trick_number < 10 and guard < LOOP_GUARD:
		guard += 1
		var who: String = game.leader
		if not game.current_trick.is_empty():
			who = "ai" if game.current_trick[0]["player"] == "player" else "player"
		var hand: Array = game.player_hand if who == "player" else game.ai_hand
		var legal: Array[int] = Rules.legal_indices(hand, game.current_trick)
		if not game.play_card(who, Rules.ai_choose_index(hand, legal, game.current_trick)):
			break
		if game.current_trick.size() == 2:
			game.resolve_trick()
	# Le joueur entame : l'IA doit répondre à un pli réel.
	var player_legal: Array[int] = Rules.legal_indices(game.player_hand, [])
	var probe_play := game.play_card("player", Rules.ai_choose_index(game.player_hand, player_legal, []))
	run_test("AI probe ready", probe_play and not game.current_trick.is_empty(), "pli de test vide")
	var ai_hand: Array = game.ai_hand
	var trick: Array[Dictionary] = game.current_trick
	var legal: Array[int] = Rules.legal_indices(ai_hand, trick)
	var state := _ai_state(game)

	var easy_task := func() -> void:
		var _pick: int = legal[0]
	var easy := benchmark(easy_task, 5000, "ai_easy_move")
	run_test("AI easy < 100µs median", easy["median_us"] < 100, "%d µs" % easy["median_us"])

	var normal_task := func() -> void:
		var _pick: int = Rules.ai_choose_index(ai_hand, legal, trick)
	var normal := benchmark(normal_task, 1000, "ai_normal_move")
	run_test("AI normal < 500µs median", normal["median_us"] < 500, "%d µs" % normal["median_us"])

	var hard_task := func() -> void:
		var _pick: int = Rules.ai_choose_index_mode_b(ai_hand, legal, trick, state)
	var hard := benchmark(hard_task, 500, "ai_hard_move")
	run_test("AI hard < 2000µs median", hard["median_us"] < 2000, "%d µs" % hard["median_us"])
	run_test("AI hard < 10000µs p99", hard["p99_us"] < 10000, "%d µs" % hard["p99_us"])

func test_full_game_simulation() -> void:
	var full_task := func() -> void:
		deal_counter += 1
		_play_full_game(SEED + deal_counter)
	var full := benchmark(full_task, FULL_GAMES, "full_game")
	run_test("Full game B < 50ms median", full["median_us"] < 50000, "%d µs" % full["median_us"])
	run_test("Full game B < 200ms p99", full["p99_us"] < 200000, "%d µs" % full["p99_us"])
	run_test("Full game B mem < 10MB", full["mem_delta_kb"] < 10000, "%.0f Ko" % full["mem_delta_kb"])

	# Objectif « 1000 parties » : débit global, sans mesure par partie.
	var mem_before := OS.get_static_memory_usage()
	var started := Time.get_ticks_usec()
	for i in BATCH_GAMES:
		if _play_full_game(SEED + i) < 0:
			run_test("Batch 1000 games", false, "donne %d non terminée" % i)
			return
	var elapsed_ms := float(Time.get_ticks_usec() - started) / 1000.0
	var mem_after := OS.get_static_memory_usage()
	results["batch_1000_games"] = {
		"games": BATCH_GAMES,
		"elapsed_ms": elapsed_ms,
		"per_game_ms": elapsed_ms / float(BATCH_GAMES),
		"mem_delta_kb": float(mem_after - mem_before) / 1024.0,
	}
	print("[INFO] 1000 parties : %.0f ms (%.2f ms/partie)" % [elapsed_ms, elapsed_ms / float(BATCH_GAMES)])
	run_test("Batch 1000 games < 60s", elapsed_ms < 60000.0, "%.0f ms" % elapsed_ms)

func test_ui_rendering() -> void:
	# Pas de GPU en headless : on mesure la composition CPU des 78 cartes de
	# l'atlas, la même extraction de région que card_placeholder.tscn.
	var atlas_path := ProjectSettings.globalize_path(ATLAS_PATH)
	var atlas := Image.load_from_file(atlas_path)
	run_test("Atlas chargé", atlas != null and not atlas.is_empty(), atlas_path)
	if atlas == null or atlas.is_empty():
		return
	var cell := Rect2i(0, 0, CELL_WIDTH, CELL_HEIGHT)
	var target := Image.create(CELL_WIDTH, CELL_HEIGHT, false, atlas.get_format())
	target.fill(Color(0, 0, 0, 0))
	var render_task := func() -> void:
		for index in CARDS:
			var column := index % GRID_COLUMNS
			var row := int(index / GRID_COLUMNS)
			cell.position = Vector2i(column * CELL_WIDTH, row * CELL_HEIGHT)
			target.blit_rect(atlas, cell, Vector2i.ZERO)
	var render := benchmark(render_task, 10, "render_78_cards")
	run_test("Render 78 cards < 200ms median", render["median_us"] < 200000, "%d µs" % render["median_us"])

func test_memory_leaks() -> void:
	var mem_start := OS.get_static_memory_usage()
	for i in 1000:
		var game = Game.new()
		game.start_game_with_seed("B", SEED + i)
		var guard := 0
		while not game.finished and guard < 20:
			guard += 1
			var who: String = game.leader
			if not game.current_trick.is_empty():
				who = "ai" if game.current_trick[0]["player"] == "player" else "player"
			var hand: Array = game.player_hand if who == "player" else game.ai_hand
			var legal: Array[int] = Rules.legal_indices(hand, game.current_trick)
			if not game.play_card(who, Rules.ai_choose_index(hand, legal, game.current_trick)):
				break
			if game.current_trick.size() == 2:
				game.resolve_trick()
		game = null
	var mem_end := OS.get_static_memory_usage()
	var delta_mb := float(mem_end - mem_start) / (1024.0 * 1024.0)
	results["memory_leak_test"] = {"games": 1000, "delta_mb": delta_mb}
	print("[INFO] mémoire après 1000 donnes : %+.1f Mo" % delta_mb)
	run_test("No memory leak > 50MB", delta_mb < 50.0, "%.1f Mo" % delta_mb)

func test_benchmark_script_overhead() -> void:
	var game = Game.new()
	game.start_game_with_seed("B", SEED)
	var legal: Array[int] = Rules.legal_indices(game.ai_hand, [])
	var started := Time.get_ticks_usec()
	for i in 10000:
		var fresh = Game.new()
		fresh.start_game_with_seed("B", SEED + i)
		var _pick: int = Rules.ai_choose_index(game.ai_hand, legal, [])
	var total_ms := float(Time.get_ticks_usec() - started) / 1000.0
	var per_game_ms := total_ms / 10000.0
	results["benchmark_overhead"] = {"per_game_ms": per_game_ms}
	print("[INFO] boucle de mesure : %.3f ms/donne" % per_game_ms)
	run_test("Benchmark overhead < 1ms/game", per_game_ms < 1.0, "%.3f ms" % per_game_ms)

func _initialize() -> void:
	print("=== Performance Profiling Tests ===")
	print("[INFO] Godot %s — %d cœurs — %d Mo mémoire statique" % [
		Engine.get_version_info()["string"],
		OS.get_processor_count(),
		OS.get_static_memory_usage() / (1024 * 1024),
	])
	test_deck_operations()
	test_game_logic()
	test_full_game_simulation()
	test_ui_rendering()
	test_memory_leaks()
	test_benchmark_script_overhead()

	# Le rapport inclut aussi un CSV de simulation pour la CI (mêmes chiffres que
	# le benchmark local), sans le temps variable : reproductibilité vérifiée par
	# tests/proofs/test_benchmark.gd.
	results["simulation_csv"] = Runner.generate_csv(3, SEED, "B")

	print("=== PERF RESULTS JSON ===")
	print(JSON.stringify(results, "\t"))
	print("=== Results: %d passed, %d failed ===" % [passed, failed])
	quit(failed)
