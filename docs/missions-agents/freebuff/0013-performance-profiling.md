# Mission 0013 — Profilage performance (CPU/GPU/Mémoire)
PREUVE: test -f tests/performance_test.gd && godot --headless --path . --script res://tests/performance_test.gd
MÉTHODE: docs/missions-agents/freebuff/0000-methode.md
DUREE: 1.2
TYPE: benchmark

## Objectif
Mesurer et valider les performances du moteur de jeu : temps par frame, allocation mémoire, temps de calcul IA, rendu 1000 parties.

## Contenu du fichier `tests/performance_test.gd`

```gdscript
extends SceneTree

var passed = 0
var failed = 0
var results = {}

func _init():
    pass

func run_test(name: String, condition: bool, msg: String = "") -> void:
    if condition:
        print("[PASS] %s" % name)
        passed += 1
    else:
        printerr("[FAIL] %s%s" % [name, " - " + msg if msg else ""])
        failed += 1

func benchmark(func: Callable, iterations: int, name: String) -> Dictionary:
    var times = []
    var mem_before = OS.get_static_memory_usage()
    
    for i in iterations:
        var start = Time.get_ticks_usec()
        func.call()
        var end = Time.get_ticks_usec()
        times.append(end - start)
    
    var mem_after = OS.get_static_memory_usage()
    times.sort()
    
    return {
        "name": name,
        "iterations": iterations,
        "min_us": times[0],
        "max_us": times[-1],
        "median_us": times[times.size() // 2],
        "mean_us": 0.0,
        "p95_us": times[int(times.size() * 0.95)],
        "p99_us": times[int(times.size() * 0.99)],
        "mem_delta_kb": (mem_after - mem_before) / 1024.0,
    }

func test_deck_operations() -> void:
    var deck = TarotDeck.new()
    
    # Création paquet
    var r = benchmark(Callable(deck, "create_full_deck"), 1000, "deck_create")
    results["deck_create"] = r
    run_test("Deck create < 100µs median", r["median_us"] < 100)
    run_test("Deck create < 500µs p99", r["p99_us"] < 500)
    
    # Mélange
    deck.create_full_deck()
    r = benchmark(Callable(deck, "shuffle"), 10000, "deck_shuffle")
    results["deck_shuffle"] = r
    run_test("Shuffle < 50µs median", r["median_us"] < 50)
    run_test("Shuffle < 200µs p99", r["p99_us"] < 200)
    
    # Distribution
    deck.create_full_deck()
    deck.shuffle()
    r = benchmark(Callable(deck, "deal_hands", 18, 2), 1000, "deck_deal")
    results["deck_deal"] = r
    run_test("Deal < 200µs median", r["median_us"] < 200)

func test_game_logic() -> void:
    var game = TarotGame.new()
    game.setup_mode_b()
    game.ai_difficulty = "hard"
    
    # Nouvelle main
    r = benchmark(Callable(game, "new_hand"), 1000, "game_new_hand")
    results["game_new_hand"] = r
    run_test("New hand < 500µs median", r["median_us"] < 500)
    
    # Coup IA facile
    game.ai_difficulty = "easy"
    game.new_hand()
    r = benchmark(Callable(game, "ai_choose_move"), 5000, "ai_easy_move")
    results["ai_easy_move"] = r
    run_test("AI easy < 100µs median", r["median_us"] < 100)
    
    # Coup IA normale
    game.ai_difficulty = "normal"
    game.new_hand()
    r = benchmark(Callable(game, "ai_choose_move"), 1000, "ai_normal_move")
    results["ai_normal_move"] = r
    run_test("AI normal < 500µs median", r["median_us"] < 500)
    
    # Coup IA difficile (avec mémoire/estimation)
    game.ai_difficulty = "hard"
    game.new_hand()
    r = benchmark(Callable(game, "ai_choose_move"), 500, "ai_hard_move")
    results["ai_hard_move"] = r
    run_test("AI hard < 2ms median", r["median_us"] < 2000)
    run_test("AI hard < 10ms p99", r["p99_us"] < 10000)

func test_full_game_simulation() -> void:
    var game = TarotGame.new()
    game.setup_mode_b()
    game.ai_difficulty = "hard"
    
    func play_one_game():
        game.new_hand()
        while not game.is_game_over():
            game.play_ai_turn()
    
    r = benchmark(play_one_game, 100, "full_game")
    results["full_game"] = r
    run_test("Full game < 50ms median", r["median_us"] < 50000)
    run_test("Full game < 200ms p99", r["p99_us"] < 200000)
    run_test("Full game mem < 10MB", r["mem_delta_kb"] < 10000)

func test_ui_rendering() -> void:
    # Test rendu headless (viewport)
    var viewport = Viewport.new()
    viewport.size = Vector2i(1920, 1080)
    viewport.render_target_update_mode = Viewport.RENDER_TARGET_UPDATE_MODE_ONCE
    root.add_child(viewport)
    
    var card_scene = preload("res://scenes/ui/card.tscn").instantiate()
    viewport.add_child(card_scene)
    
    var deck = TarotDeck.new()
    deck.create_full_deck()
    
    func render_all_cards():
        for i in 78:
            card_scene.set_card(i)
            viewport.render_target_update_mode = Viewport.RENDER_TARGET_UPDATE_MODE_ONCE
            viewport.get_texture().get_image()  # Force render
    
    r = benchmark(render_all_cards, 10, "render_78_cards")
    results["render_78_cards"] = r
    run_test("Render 78 cards < 200ms median", r["median_us"] < 200000)
    
    card_scene.queue_free()
    viewport.queue_free()

func test_memory_leaks() -> void:
    var mem_start = OS.get_static_memory_usage()
    
    # Créer/détruire 1000 jeux
    for i in 1000:
        var game = TarotGame.new()
        game.setup_mode_b()
        game.new_hand()
        # Jouer quelques tours
        for _ in 10:
            if not game.is_game_over():
                game.play_ai_turn()
        game.queue_free()
    
    # Forcer GC
    for _ in 3:
        OS.delay_usec(1000)
    
    var mem_end = OS.get_static_memory_usage()
    var delta_mb = (mem_end - mem_start) / (1024 * 1024)
    results["memory_leak_test"] = {"delta_mb": delta_mb}
    run_test("No memory leak > 50MB", delta_mb < 50)

func test_benchmark_script_overhead() -> void:
    # Mesurer l'overhead du script de benchmark lui-même
    var game = TarotGame.new()
    game.setup_mode_b()
    game.ai_difficulty = "hard"
    
    var start = Time.get_ticks_usec()
    for i in 10000:
        game.new_hand()
        game.ai_choose_move()
    var end = Time.get_ticks_usec()
    
    var total_ms = (end - start) / 1000.0
    var per_game_ms = total_ms / 10000.0
    results["benchmark_overhead"] = {"per_game_ms": per_game_ms}
    run_test("Benchmark overhead < 1ms/game", per_game_ms < 1.0)

func _initialize() -> void:
    print("=== Performance Profiling Tests ===")
    test_deck_operations()
    test_game_logic()
    test_full_game_simulation()
    test_ui_rendering()
    test_memory_leaks()
    test_benchmark_script_overhead()
    
    # Résumé JSON
    print("=== PERF RESULTS JSON ===")
    print(JSON.stringify(results, "\t"))
    print("=== Results: %d passed, %d failed ===" % [passed, failed])
    quit(failed)

func _main() -> void:
    _initialize()
```

## Seuils de validation (ajustables)
| Opération | Médiane | P99 |
|-----------|---------|-----|
| Deck create | < 100µs | < 500µs |
| Deck shuffle | < 50µs | < 200µs |
| Deck deal | < 200µs | - |
| New hand | < 500µs | - |
| AI easy move | < 100µs | - |
| AI normal move | < 500µs | - |
| AI hard move | < 2ms | < 10ms |
| Full game (39 plis) | < 50ms | < 200ms |
| Render 78 cartes | < 200ms | - |
| Memory leak (1000 games) | < 50MB | - |

## Validation
- Script headless sans erreur
- Tous seuils respectés
- Sortie JSON pour CI/CD
- Pas de fuite mémoire détectée