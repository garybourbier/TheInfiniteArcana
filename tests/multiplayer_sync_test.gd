extends SceneTree

# Mission 0014 — synchronisation multijoueur (déterminisme, sérialisation,
# messages réseau, latence, réconciliation, spectateurs, replay).
#
# La fiche de mission décrivait une API qui n'existe pas dans ce projet
# (setup_mode_b(), new_hand(), ai_choose_move(), play_ai_turn(), is_game_over(),
# play_card(index), get_current_player() côté test...). La suite utilise donc les
# vrais chemins du moteur :
#   - TarotGame.start_game_with_seed(mode, seed) puis set_difficulty("hard") ;
#   - game.play_ai_card() / game.play_card("player", index) / resolve_trick() :
#     le moteur ne résout pas le pli tout seul après la deuxième carte ;
#   - les méthodes de synchronisation ajoutées par cette mission :
#     serialize_state, deserialize_state, compute_state_checksum, get_seed,
#     set_seed, get_current_trick, get_current_player, get_scores,
#     get_player_hands, get_ai_memory, play_move,
#     _debug_remove_card_from_deck.
# Les identifiants de carte sont des chaînes ("spades_01", "excuse") : un coup
# réseau transporte un id (pas un index de main, qui bouge avec le talon du
# mode B). La graine 0 reste « aléatoire » dans le moteur et n'est donc pas
# utilisée pour comparer deux parties.

const Game = preload("res://scripts/core/tarot_game.gd")
const Rules = preload("res://scripts/core/tarot_rules.gd")

const SEEDS := [12345, 42, 999999, -1]
const LOOP_GUARD := 200
const FULL_HAND_TRICKS := 39   # mode B : 78 cartes, 2 par pli

var passed := 0
var failed := 0

func run_test(name: String, condition: bool, msg: String = "") -> void:
	if condition:
		print("[PASS] %s" % name)
		passed += 1
	else:
		printerr("[FAIL] %s%s" % [name, " - " + msg if msg else ""])
		failed += 1

# --- pilotage déterministe d'une donne -------------------------------------

func _new_game(seed_value: int, mode: String = "B") -> TarotGame:
	var game := Game.new()
	game.start_game_with_seed(mode, seed_value)
	game.set_difficulty("hard")
	return game

func _choose_player_index(game) -> int:
	var legal: Array[int] = game.legal_player_indices()
	if legal.is_empty():
		return -1
	return Rules.ai_choose_index(game.player_hand, legal, game.current_trick)

# Joue une carte (sans résoudre le pli) et rend son identifiant.
func _play_next(game) -> String:
	if game.finished or game.current_trick.size() >= 2:
		return ""
	if game.get_current_player() == "ai":
		if not game.play_ai_card():
			return ""
	else:
		var index := _choose_player_index(game)
		if index < 0 or not game.play_card("player", index):
			return ""
	if game.current_trick.is_empty():
		return ""
	return str(game.current_trick[-1]["card"]["id"])

func _play_trick(game) -> Array[String]:
	var moves: Array[String] = []
	while not game.finished and game.current_trick.size() < 2:
		var card_id := _play_next(game)
		if card_id.is_empty():
			break
		moves.append(card_id)
	if game.current_trick.size() == 2:
		game.resolve_trick()
	return moves

func _trick_record(game) -> Dictionary:
	var trick: Dictionary = game.trick_history[-1]
	var plays: Array[String] = []
	for play in trick["plays"]:
		plays.append("%s:%s" % [str(play["player"]), str(play["card_id"])])
	return {
		"number": int(trick["number"]),
		"plays": plays,
		"checksum": game.compute_state_checksum(),
	}

func _play_full_hand(game) -> Array[Dictionary]:
	var log: Array[Dictionary] = []
	var guard := 0
	while not game.finished and guard < LOOP_GUARD:
		guard += 1
		if _play_trick(game).is_empty():
			break
		log.append(_trick_record(game))
	return log

func _flatten(log: Array) -> Array[String]:
	var lines: Array[String] = []
	for entry in log:
		for play in entry["plays"]:
			lines.append("%d|%s" % [int(entry["number"]), str(play)])
	return lines

func _card_of(play_line: String) -> String:
	return play_line.substr(play_line.find(":") + 1)

# Égalité JSON : Godot rend les nombres en flottants, on compare donc les
# valeurs numériques (approximatives) et le reste strictement.
func _json_equal(a, b) -> bool:
	if a is Dictionary and b is Dictionary:
		if a.size() != b.size():
			return false
		for key in a.keys():
			if not b.has(key) or not _json_equal(a[key], b[key]):
				return false
		return true
	if a is Array and b is Array:
		if a.size() != b.size():
			return false
		for i in a.size():
			if not _json_equal(a[i], b[i]):
				return false
		return true
	if (a is int or a is float) and (b is int or b is float):
		return is_equal_approx(float(a), float(b))
	return a == b

# --- 1. déterminisme pur ---------------------------------------------------

func test_deterministic_simulation() -> void:
	var logs := {}
	for seed_value in SEEDS:
		var first := _new_game(seed_value)
		var log_first := _play_full_hand(first)
		var second := _new_game(seed_value)
		var log_second := _play_full_hand(second)
		logs[seed_value] = log_first
		run_test("Deterministic seed %d: same moves" % seed_value,
			_flatten(log_first) == _flatten(log_second),
			"les coups divergent")
		run_test("Deterministic seed %d: same final state" % seed_value,
			first.compute_state_checksum() == second.compute_state_checksum())
		run_test("Deterministic seed %d: full hand" % seed_value,
			log_first.size() == FULL_HAND_TRICKS, "%d plis" % log_first.size())
	run_test("Different seeds: different games",
		_flatten(logs[SEEDS[0]]) != _flatten(logs[SEEDS[1]]))
	var zero := _new_game(0)
	run_test("Seed 0 stored as-is (random hand)", zero.get_seed() == 0)

# --- 2. sérialisation / désérialisation ------------------------------------

func test_state_serialization() -> void:
	var game := _new_game(20261203)
	for i in 10:
		if game.finished:
			break
		_play_trick(game)
	var state := game.serialize_state()
	run_test("State serialized", not state.is_empty())
	# Mode B : les cartes vivantes sont les deux mains, le talon et le pli en
	# cours ; les plis joués sont dans "captured" (un total constant de 78).
	var cards_live: int = state["player_hand"].size() + state["ai_hand"].size() \
		+ state["draw_pile"].size() + state["current_trick"].size() \
		+ state["captured"]["player"].size() + state["captured"]["ai"].size()
	run_test("State: 78 cards accounted for", cards_live == 78, "%d cartes" % cards_live)

	var clone := Game.new()
	clone.deserialize_state(state)
	run_test("Deserialized: same seed", clone.get_seed() == game.get_seed())
	run_test("Deserialized: same trick",
		clone.get_current_trick() == game.get_current_trick()
		and clone.get_current_player() == game.get_current_player())
	run_test("Deserialized: same scores", clone.get_scores() == game.get_scores())
	run_test("Deserialized: same hands", clone.get_player_hands() == game.get_player_hands())
	run_test("Deserialized: same memory", clone.get_ai_memory() == game.get_ai_memory())
	run_test("Deserialized: same trick history", clone.trick_history == game.trick_history)
	run_test("Deserialized: same checksum",
		clone.compute_state_checksum() == game.compute_state_checksum())

	# Le vrai chemin réseau : l'état passe par du texte JSON.
	var text := JSON.stringify(state)
	var parsed = JSON.parse_string(text)
	run_test("State JSON: parses", parsed is Dictionary)
	var remote := Game.new()
	remote.deserialize_state(parsed)
	run_test("State JSON roundtrip: same checksum",
		remote.compute_state_checksum() == game.compute_state_checksum())

	# Une partie restaurée continue exactement pareil.
	_play_trick(clone)
	_play_trick(remote)
	run_test("After one more trick: clone and remote agree",
		clone.compute_state_checksum() == remote.compute_state_checksum())

# --- 3. format des messages réseau -----------------------------------------

func test_network_message_format() -> void:
	var msg_types := [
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
		var text := JSON.stringify(msg)
		var json := JSON.new()
		var err := json.parse(text)
		run_test("Message %s: valid JSON" % msg["type"], err == OK)
		# Godot relit tous les nombres JSON en flottants (1 -> 1.0), donc
		# l'égalité textuelle de la fiche ne peut pas tenir : on compare les
		# valeurs, nombre pour nombre.
		run_test("Message %s: roundtrip" % msg["type"], _json_equal(json.data, msg))
		run_test("Message %s: compact" % msg["type"],
			not text.contains("\n") and not text.contains(": ") and text.length() < 256,
			"%d octets" % text.length())

	# Un sync_response porteur d'un vrai état : l'empreinte survit au JSON.
	var game := _new_game(7)
	_play_trick(game)
	var sync_msg := {
		"type": "sync_response",
		"trick": game.trick_number,
		# Empreinte en texte : un entier 64 bits passerait en flottant dans le JSON.
		"checksum": str(game.compute_state_checksum()),
		"state": game.serialize_state(),
	}
	var text := JSON.stringify(sync_msg)
	var json := JSON.new()
	var err := json.parse(text)
	run_test("Message sync_response+state: valid JSON", err == OK)
	if err == OK:
		var remote := Game.new()
		remote.deserialize_state(json.data["state"])
		run_test("Message sync_response+state: checksum survives",
			str(remote.compute_state_checksum()) == str(json.data["checksum"]))

# --- 4. latence simulée (un pli de retard) ---------------------------------

func test_latency_simulation() -> void:
	var server := _new_game(42)
	var client := _new_game(42)
	var start_checksum := client.compute_state_checksum()
	var pending: Array[Dictionary] = []
	var delivered := 0
	var converged := 0
	var guard := 0
	while not server.finished and guard < LOOP_GUARD:
		guard += 1
		if _play_trick(server).is_empty():
			break
		pending.append(_trick_record(server))
		# Le client a toujours un pli de retard : le pli précédent ne lui est
		# livré qu'une fois le suivant joué par le serveur.
		if pending.size() > 1:
			var late: Dictionary = pending.pop_front()
			for play in late["plays"]:
				client.play_move(_card_of(str(play)))
			delivered += 1
			if client.compute_state_checksum() == int(late["checksum"]):
				converged += 1
	while not pending.is_empty():
		var late: Dictionary = pending.pop_front()
		for play in late["plays"]:
			client.play_move(_card_of(str(play)))
		delivered += 1
		if client.compute_state_checksum() == int(late["checksum"]):
			converged += 1

	run_test("Latency: every trick delivered late",
		delivered == server.trick_history.size() and delivered > 0,
		"%d/%d" % [delivered, server.trick_history.size()])
	run_test("Latency: each delayed trick converged",
		converged == delivered, "%d/%d" % [converged, delivered])
	run_test("Latency sim: scores match", client.get_scores() == server.get_scores())
	run_test("Latency sim: hands empty",
		client.get_player_hands()[0].is_empty() and client.get_player_hands()[1].is_empty())
	run_test("Latency sim: final states converge",
		client.compute_state_checksum() == server.compute_state_checksum())
	run_test("Latency sim: client really progressed",
		start_checksum != client.compute_state_checksum())

# --- 5. réconciliation après divergence -------------------------------------

func test_reconciliation() -> void:
	var game_a := _new_game(100)
	var game_b := _new_game(100)
	for i in 5:
		_play_trick(game_a)
		_play_trick(game_b)
	run_test("Reconciliation: identical before divergence",
		game_a.compute_state_checksum() == game_b.compute_state_checksum())

	var missing: String = str(game_b.draw_pile[0]["id"])
	game_b._debug_remove_card_from_deck(missing)
	run_test("Divergence detected",
		game_a.compute_state_checksum() != game_b.compute_state_checksum(),
		"carte retirée : %s" % missing)

	game_b.deserialize_state(game_a.serialize_state())
	run_test("Reconciliation works",
		game_b.compute_state_checksum() == game_a.compute_state_checksum())
	run_test("Reconciliation: same scores", game_b.get_scores() == game_a.get_scores())
	run_test("Reconciliation: same hands", game_b.get_player_hands() == game_a.get_player_hands())

	# Réconciliation par le texte JSON, comme sur le réseau.
	var game_c := Game.new()
	game_c.deserialize_state(JSON.parse_string(JSON.stringify(game_a.serialize_state())))
	run_test("Reconciliation over JSON",
		game_c.compute_state_checksum() == game_a.compute_state_checksum())

	# Après réconciliation, les deux états rejouent le même pli.
	_play_trick(game_a)
	_play_trick(game_b)
	run_test("Post-reconciliation: next trick identical",
		game_b.compute_state_checksum() == game_a.compute_state_checksum())

# --- 6. mode spectateur ----------------------------------------------------

func test_spectator_mode() -> void:
	var game := _new_game(999)
	var spectators: Array[TarotGame] = []
	for i in 3:
		spectators.append(_new_game(999))
	var tricks := 15
	var synced := 0
	for t in tricks:
		if game.finished:
			break
		_play_trick(game)
		for spec in spectators:
			spec.deserialize_state(JSON.parse_string(JSON.stringify(game.serialize_state())))
		var all_synced := true
		for spec in spectators:
			if spec.compute_state_checksum() != game.compute_state_checksum():
				all_synced = false
		if all_synced:
			synced += 1
	run_test("Spectators: 15/15 tricks synced", synced == tricks, "%d/%d" % [synced, tricks])
	run_test("Spectators did not play for the server",
		game.player_hand.size() + game.ai_hand.size() + game.draw_pile.size() == 78 - 2 * tricks)
	for i in spectators.size():
		run_test("Spectator %d synced" % i,
			spectators[i].compute_state_checksum() == game.compute_state_checksum())

# --- 7. replay complet -----------------------------------------------------

func test_replay_system() -> void:
	var game := _new_game(777)
	var recorded := _play_full_hand(game)
	var exported := game.export_replay()
	run_test("Replay: every trick exported",
		exported["tricks"].size() == recorded.size(),
		"%d exportés / %d joués" % [exported["tricks"].size(), recorded.size()])

	var replayed := _new_game(777)
	var moves_match := 0
	var checksum_match := 0
	var export_match := 0
	for i in recorded.size():
		var expected: Array[String] = []
		var player_card := ""
		var ai_card := ""
		for play in recorded[i]["plays"]:
			var line := str(play)
			expected.append(_card_of(line))
			if line.begins_with("player:"):
				player_card = _card_of(line)
			else:
				ai_card = _card_of(line)
		var actual := _play_trick(replayed)
		if actual == expected:
			moves_match += 1
		if replayed.compute_state_checksum() == int(recorded[i]["checksum"]):
			checksum_match += 1
		var export_trick: Dictionary = exported["tricks"][i]
		if str(export_trick["player_card"]) == player_card \
			and str(export_trick["ai_card"]) == ai_card:
			export_match += 1

	run_test("Replay moves match", moves_match == recorded.size(),
		"%d/%d" % [moves_match, recorded.size()])
	run_test("Replay states match trick by trick", checksum_match == recorded.size(),
		"%d/%d" % [checksum_match, recorded.size()])
	run_test("Replay export cards match", export_match == recorded.size(),
		"%d/%d" % [export_match, recorded.size()])
	run_test("Replay final state matches",
		replayed.compute_state_checksum() == game.compute_state_checksum())
	run_test("Replay: export carries the seed", int(exported["seed"]) == game.get_seed())

func _initialize() -> void:
	print("=== Multiplayer Sync Tests ===")
	print("[INFO] Godot %s — graines %s — mode B, difficulté hard" % [
		Engine.get_version_info()["string"], str(SEEDS)])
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
