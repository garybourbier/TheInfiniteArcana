# Mission 0014 — Tests synchronisation multijoueur (réseau)
PREUVE: test -f tests/multiplayer_sync_test.gd && godot --headless --path . --script res://tests/multiplayer_sync_test.gd
MÉTHODE: docs/missions-agents/freebuff/0000-methode.md
DUREE: 1.5
TYPE: test

## Objectif
Valider la synchronisation d'état entre clients (déterminisme, réconciliation, latence simulée) pour le mode duel en réseau.

## Contenu du fichier `tests/multiplayer_sync_test.gd`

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

func test_deterministic_simulation() -> void:
    # Même seed = même déroulement (déterminisme pur)
    var results = []
    for seed in [12345, 42, 999999, -1, 0]:
        var game1 = TarotGame.new()
        game1.setup_mode_b()
        game1.ai_difficulty = "hard"
        game1.set_seed(seed)
        game1.new_hand()
        
        var moves1 = []
        while not game1.is_game_over():
            var move = game1.ai_choose_move()
            moves1.append(move)
            game1.play_ai_turn()
        
        var game2 = TarotGame.new()
        game2.setup_mode_b()
        game2.ai_difficulty = "hard"
        game2.set_seed(seed)
        game2.new_hand()
        
        var moves2 = []
        while not game2.is_game_over():
            var move = game2.ai_choose_move()
            moves2.append(move)
            game2.play_ai_turn()
        
        run_test("Deterministic seed %d" % seed, moves1 == moves2, "moves differ: %s vs %s" % [moves1, moves2])

func test_state_serialization() -> void:
    # Sérialisation/désérialisation d'état complète
    var game = TarotGame.new()
    game.setup_mode_b()
    game.ai_difficulty = "hard"
    game.set_seed(20261203)
    game.new_hand()
    
    # Jouer 10 plis
    for _ in 10:
        if not game.is_game_over():
            game.play_ai_turn()
    
    var state = game.serialize_state()
    run_test("State serialized", state != null and state.size() > 0)
    
    var game2 = TarotGame.new()
    game2.deserialize_state(state)
    
    run_test("Deserialized: same seed", game2.get_seed() == game.get_seed())
    run_test("Deserialized: same trick", game2.get_current_trick() == game.get_current_trick())
    run_test("Deserialized: same scores", game2.get_scores() == game.get_scores())
    run_test("Deserialized: same hands", game2.get_player_hands() == game.get_player_hands())
    run_test("Deserialized: same memory", game2.get_ai_memory() == game.get_ai_memory())

func test_network_message_format() -> void:
    # Format messages réseau (JSON compact)
    var msg_types = [
        {"type": "join", "player_id": 1, "name": "Alice"},
        {"type": "ready", "player_id": 1},
        {"type": "play_card", "player_id": 1, "card_index": 5, "trick": 3},
        {"type": "trick_end", "winner": 1, "cards": [5, 12, 23, 34]},
        {"type": "hand_end", "scores": [45, 32]},
        {"type": "game_end", "winner": 0, "final_scores": [91, 0]},
        {"type": "sync_request", "from_trick": 5},
        {"type": "sync_response", "state": "{}"},
    ]
    
    for msg in msg_types:
        var json = JSON.stringify(msg)
        var parsed = JSON.parse_string(json)
        run_test("Message %s: valid JSON" % msg["type"], parsed.error == OK)
        run_test("Message %s: roundtrip" % msg["type"], JSON.stringify(parsed.result) == json)

func test_latency_simulation() -> void:
    # Simuler latence réseau : délai entre action et application
    var game_server = TarotGame.new()
    game_server.setup_mode_b()
    game_server.set_seed(42)
    game_server.new_hand()
    
    var game_client = TarotGame.new()
    game_client.setup_mode_b()
    game_client.set_seed(42)
    game_client.new_hand()
    
    # Client joue avec 100ms latence simulée
    var pending_actions = []
    for trick in 20:
        if game_server.is_game_over():
            break
        
        # Server joue
        var server_move = game_server.ai_choose_move()
        game_server.play_ai_turn()
        
        # Client reçoit avec délai (simulation)
        pending_actions.append({"trick": trick, "move": server_move})
        
        # Appliquer actions en retard
        for action in pending_actions:
            if action["trick"] <= trick - 1:  # 1 tour de retard
                game_client.play_move(action["move"])
                pending_actions.remove(0)
    
    # À la fin, états doivent converger
    run_test("Latency sim: scores match", game_client.get_scores() == game_server.get_scores())
    run_test("Latency sim: hands empty", game_client.get_player_hands()[0].is_empty() and game_client.get_player_hands()[1].is_empty())

func test_reconciliation() -> void:
    # Réconciliation après divergence (ex: paquet différent détecté)
    var game_a = TarotGame.new()
    game_a.setup_mode_b()
    game_a.set_seed(100)
    game_a.new_hand()
    
    var game_b = TarotGame.new()
    game_b.setup_mode_b()
    game_b.set_seed(100)
    game_b.new_hand()
    
    # Forcer divergence : jeu B a un bug (carte manquante)
    game_b._debug_remove_card_from_deck(23)
    
    # Jouer quelques tours
    for _ in 5:
        if not game_a.is_game_over():
            game_a.play_ai_turn()
        if not game_b.is_game_over():
            game_b.play_ai_turn()
    
    # Détecter divergence via checksum
    var checksum_a = game_a.compute_state_checksum()
    var checksum_b = game_b.compute_state_checksum()
    run_test("Divergence detected", checksum_a != checksum_b)
    
    # Réconciliation : B adopte l'état de A
    game_b.deserialize_state(game_a.serialize_state())
    var checksum_b2 = game_b.compute_state_checksum()
    run_test("Reconciliation works", checksum_a == checksum_b2)

func test_spectator_mode() -> void:
    # Mode spectateur : reçoit état complet sans jouer
    var game = TarotGame.new()
    game.setup_mode_b()
    game.set_seed(999)
    game.new_hand()
    
    var spectators = []
    for i in 3:
        var spec = TarotGame.new()
        spec.setup_mode_b()
        spec.set_seed(999)
        spec.new_hand()
        spectators.append(spec)
    
    # Jouer 15 plis, mettre à jour spectateurs
    for _ in 15:
        if not game.is_game_over():
            game.play_ai_turn()
        for spec in spectators:
            spec.deserialize_state(game.serialize_state())
    
    for i, spec in enumerate(spectators):
        run_test("Spectator %d synced" % i, spec.compute_state_checksum() == game.compute_state_checksum())

func test_replay_system() -> void:
    # Système de replay : enregistrer + rejouer
    var game = TarotGame.new()
    game.setup_mode_b()
    game.set_seed(777)
    game.new_hand()
    
    var replay = []
    while not game.is_game_over():
        var move = game.ai_choose_move()
        replay.append({"trick": game.get_current_trick(), "player": game.get_current_player(), "move": move, "state_hash": game.compute_state_checksum()})
        game.play_ai_turn()
    
    # Rejouer
    var game2 = TarotGame.new()
    game2.setup_mode_b()
    game2.set_seed(777)
    game2.new_hand()
    
    for entry in replay:
        var move = game2.ai_choose_move()
        run_test("Replay move matches", move == entry["move"], "expected %s got %s" % [entry["move"], move])
        game2.play_ai_turn()
    
    run_test("Replay final state matches", game2.compute_state_checksum() == game.compute_state_checksum())

func _initialize() -> void:
    print("=== Multiplayer Sync Tests ===")
    test_deterministic_simulation()
    test_state_serialization()
    test_network_message_format()
    test_latency_simulation()
    test_reconciliation()
    test_spectator_mode()
    test_replay_system()
    print("=== Results: %d passed, %d failed ===" % [passed, failed])
    quit(failed)

func _main() -> void:
    _initialize()
```

## Méthodes requises dans `TarotGame` (à ajouter si manquantes)
```gdscript
func serialize_state() -> Dictionary: ...
func deserialize_state(state: Dictionary) -> void: ...
func compute_state_checksum() -> int: ...
func get_seed() -> int: ...
func set_seed(seed: int) -> void: ...
func get_current_trick() -> int: ...
func get_scores() -> Array: ...
func get_player_hands() -> Array: ...
func get_ai_memory() -> Dictionary: ...
func play_move(card_index: int) -> void: ...
func _debug_remove_card_from_deck(card_id: int) -> void: ...
```

## Validation
- Déterminisme pur validé (même seed = même partie)
- Sérialisation round-trip sans perte
- Format messages JSON compact valide
- Simulation latence 1 tour : convergence finale
- Réconciliation après divergence détectée
- Mode spectateur synchronisé
- Replay complet reproduit la partie