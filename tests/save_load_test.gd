extends SceneTree

# Mission 0017 — persistance : partie en cours, profil joueur (migration
# v1 → v2), replays déterministes, réglages, gestion d'erreurs, slots de
# sauvegarde rapide et format « cloud ».
#
# La fiche décrivait une API qui n'existe pas dans ce moteur (setup_mode_b(),
# new_hand(), play_ai_turn(), ai_choose_move(), is_game_over(), ai_difficulty).
# La suite passe par les vrais chemins :
#   - TarotGame.start_game_with_seed(mode, graine) puis set_difficulty() ;
#   - play_ai_card() / play_card("player", index) / resolve_trick() : le moteur
#     ne résout pas le pli tout seul après la deuxième carte ;
#   - les méthodes ajoutées par cette mission : save_game, load_game, get_mode,
#     get_winner, export_moves, export_for_cloud, import_from_cloud ;
#   - SaveManager (scripts/tools/save_manager.gd) pour le disque.
# Les fichiers sont écrits dans user://saves/test/ pour ne pas toucher aux
# vraies sauvegardes ; le dossier user://saves/ est créé par SaveManager.

const Game = preload("res://scripts/core/tarot_game.gd")
const Rules = preload("res://scripts/core/tarot_rules.gd")
const SaveManagerScript = preload("res://scripts/tools/save_manager.gd")

const TEST_DIR := "user://saves/test/"
const SEED := 20261203
const LOOP_GUARD := 200

var passed := 0
var failed := 0

func run_test(name: String, condition: bool, msg: String = "") -> void:
	if condition:
		print("[PASS] %s" % name)
		passed += 1
	else:
		printerr("[FAIL] %s%s" % [name, " - " + msg if msg else ""])
		failed += 1

# --- outils ---------------------------------------------------------------

# Type volontairement implicite : `class_name SaveManager` n'entre dans le
# cache des classes qu'après un passage par l'éditeur, et la PREUVE lance le
# script directement avec --script.
func _new_manager():
	return SaveManagerScript.new(TEST_DIR)

func _clear_dir(path: String) -> void:
	var dir := DirAccess.open(path)
	if dir == null:
		return
	dir.list_dir_begin()
	var file := dir.get_next()
	while file != "":
		if dir.current_is_dir():
			_clear_dir(path + file + "/")
		else:
			dir.remove(file)
		file = dir.get_next()
	dir.list_dir_end()

func cleanup() -> void:
	_clear_dir(TEST_DIR)

func _new_game(seed_value: int, mode: String = "B", difficulty: String = "hard") -> TarotGame:
	var game := Game.new()
	game.start_game_with_seed(mode, seed_value)
	game.set_difficulty(difficulty)
	return game

func _choose_player_index(game) -> int:
	var legal: Array[int] = game.legal_player_indices()
	if legal.is_empty():
		return -1
	return Rules.ai_choose_index(game.player_hand, legal, game.current_trick)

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

func _play_tricks(game, count: int) -> void:
	for i in count:
		if game.finished or _play_trick(game).is_empty():
			return

# Godot relit tous les nombres JSON en flottants : on compare les valeurs
# numériques et le reste strictement (comme tests/multiplayer_sync_test.gd).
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

# --- 1. partie en cours ---------------------------------------------------

func test_save_game_in_progress() -> void:
	cleanup()
	var manager = _new_manager()

	var game := _new_game(SEED)
	_play_tricks(game, 5)
	_play_next(game)  # un pli entamé : l'état du pli en cours doit survivre
	run_test("Save game: game in progress", not game.finished)

	var saved := game.save_game()
	run_test("Save game: returns data", not saved.is_empty())
	run_test("Save game: versioned", int(saved.get("version", 0)) == 1)
	run_test("Save game: file write", manager.save_game(saved, "game"))

	var on_disk = manager.load_game("game")
	run_test("Load game: file parses", on_disk is Dictionary)

	var game2 := Game.new()
	run_test("Load game: accepted", game2.load_game(on_disk))
	run_test("Load game: seed match", game2.get_seed() == game.get_seed())
	run_test("Load game: trick match", _json_equal(game2.get_current_trick(), game.get_current_trick()))
	run_test("Load game: current player match", game2.get_current_player() == game.get_current_player())
	run_test("Load game: scores match", game2.get_scores() == game.get_scores())
	run_test("Load game: hands match", _json_equal(game2.get_player_hands(), game.get_player_hands()))
	run_test("Load game: AI memory match", _json_equal(game2.get_ai_memory(), game.get_ai_memory()))
	run_test("Load game: difficulty match", game2.difficulty == game.difficulty)
	run_test("Load game: mode match", game2.get_mode() == game.get_mode())
	run_test("Load game: state checksum match",
		game2.compute_state_checksum() == game.compute_state_checksum())
	# Une partie restaurée continue exactement comme l'originale.
	_play_trick(game2)
	_play_trick(game)
	run_test("Load game: next trick identical",
		game2.compute_state_checksum() == game.compute_state_checksum())

	var fresh := Game.new()
	run_test("Load game: empty data refused", not fresh.load_game({}))
	run_test("Load game: future version refused",
		not fresh.load_game({"version": 99, "seed": 1}))

# --- 2. profil joueur -----------------------------------------------------

func test_save_profile() -> void:
	cleanup()
	var manager = _new_manager()
	var profile := {
		"version": 2,
		"player_name": "TestJoueur",
		"created": Time.get_unix_time_from_system(),
		"stats": {
			"games_played": 42,
			"games_won": 28,
			"games_lost": 14,
			"total_score": 12450,
			"best_score": 91,
			"chelems": 3,
			"petit_au_bout": 7,
		},
		"preferences": {
			"ai_difficulty": "hard",
			"animations_enabled": true,
			"sound_volume": 0.8,
			"music_volume": 0.6,
			"language": "fr",
			"reduced_motion": false,
			"card_back": "classic",
		},
		"unlocks": {
			"card_backs": ["classic", "ornate", "minimal"],
			"table_felts": ["green", "blue", "red"],
		},
	}
	run_test("Profile: saved", manager.save_profile(profile))

	# Relecture par une autre instance : rien ne reste en mémoire.
	var reloaded = _new_manager().load_profile()
	run_test("Profile: loads", reloaded != null)
	if reloaded == null:
		return
	run_test("Profile: name match", reloaded["player_name"] == "TestJoueur")
	run_test("Profile: stats match", reloaded["stats"]["games_played"] == 42)
	run_test("Profile: prefs match", reloaded["preferences"]["language"] == "fr")
	run_test("Profile: unlocks match", reloaded["unlocks"]["card_backs"].size() == 3)
	run_test("Profile: version saved", reloaded["version"] == 2)
	run_test("Profile: last save stamped", reloaded.has("last_save"))

func test_profile_migration_v1_to_v2() -> void:
	cleanup()
	var manager = _new_manager()
	# Profil v1 : pas de version, stats à plat, préférences à l'ancienne.
	var old_profile := {
		"player_name": "OldPlayer",
		"games_won": 10,
		"games_lost": 5,
		"preferences": {
			"difficulty": "normal",
			"volume": 0.5,
		},
	}
	manager.save_profile(old_profile)
	var migrated = _new_manager().load_profile()

	run_test("Migration: profile loads", migrated != null)
	if migrated == null:
		return
	run_test("Migration: version added", migrated["version"] == 2)
	run_test("Migration: stats converted", migrated["stats"]["games_won"] == 10)
	run_test("Migration: games played summed", migrated["stats"]["games_played"] == 15)
	run_test("Migration: prefs mapped", migrated["preferences"]["ai_difficulty"] == "normal")
	run_test("Migration: volume carried", is_equal_approx(float(migrated["preferences"]["sound_volume"]), 0.5))
	run_test("Migration: defaults for new fields", migrated["preferences"]["language"] == "en")
	run_test("Migration: unlocks defaulted", migrated["unlocks"]["card_backs"] == ["classic"])
	run_test("Migration: name kept", migrated["player_name"] == "OldPlayer")

# --- 3. replays -----------------------------------------------------------

func test_replay_save_load() -> void:
	cleanup()
	var manager = _new_manager()

	var game := _new_game(999)
	var played := 0
	var guard := 0
	while not game.finished and guard < LOOP_GUARD:
		guard += 1
		if _play_trick(game).is_empty():
			break
		played += 1

	var replay := {
		"version": 1,
		"seed": game.get_seed(),
		"mode": game.get_mode(),
		"difficulty": game.difficulty,
		"date": Time.get_datetime_dict_from_system(),
		"duration_seconds": 45,
		"final_scores": game.get_scores(),
		"winner": game.get_winner(),
		"moves": game.export_moves(),
	}
	run_test("Replay: file write", manager.save_replay(replay, "replay_999"))

	var loaded = _new_manager().load_replay("replay_999")
	run_test("Replay: loads", loaded is Dictionary)
	if loaded == null:
		return
	run_test("Replay: seed match", int(loaded["seed"]) == 999)
	run_test("Replay: moves count", loaded["moves"].size() == replay["moves"].size())
	run_test("Replay: moves count matches tricks", loaded["moves"].size() == played * 2,
		"%d coups pour %d plis" % [loaded["moves"].size(), played])
	run_test("Replay: final scores", _json_equal(loaded["final_scores"], game.get_scores()))
	run_test("Replay: winner", str(loaded["winner"]) == game.get_winner())

	# Rejouer le replay : même graine, mêmes coups, même état final.
	var game2 := _new_game(999)
	var replayed := 0
	for move in loaded["moves"]:
		if game2.play_move(str(move["card"])):
			replayed += 1
	run_test("Replay verification: every move applied", replayed == loaded["moves"].size())
	run_test("Replay verification: final state",
		game2.compute_state_checksum() == game.compute_state_checksum())
	run_test("Replay verification: final scores", game2.get_scores() == game.get_scores())

# --- 4. réglages ----------------------------------------------------------

func test_settings_persistence() -> void:
	cleanup()
	var manager = _new_manager()
	var settings := {
		"video": {"fullscreen": true, "resolution": "1920x1080", "vsync": true},
		"audio": {"master": 1.0, "sfx": 0.8, "music": 0.6, "mute": false},
		"gameplay": {"auto_sort_hand": true, "show_hints": true, "confirm_discard": false},
		"accessibility": {"reduced_motion": false, "high_contrast": false, "font_scale": 1.0},
	}
	run_test("Settings: saved", manager.save_settings(settings))
	var loaded: Dictionary = _new_manager().load_settings()

	run_test("Settings: video", loaded["video"]["fullscreen"] == true)
	run_test("Settings: audio", is_equal_approx(float(loaded["audio"]["sfx"]), 0.8))
	run_test("Settings: gameplay", loaded["gameplay"]["auto_sort_hand"] == true)
	run_test("Settings: a11y", is_equal_approx(float(loaded["accessibility"]["font_scale"]), 1.0))

	# Absent : réglages par défaut, pas une erreur.
	var fresh: Dictionary = SaveManagerScript.new(TEST_DIR + "empty/").load_settings()
	run_test("Settings: defaults when missing", fresh["audio"]["mute"] == false)
	_clear_dir(TEST_DIR + "empty/")

# --- 5. erreurs de fichier ------------------------------------------------

func test_corrupted_save_handling() -> void:
	cleanup()
	var manager = _new_manager()

	var file := FileAccess.open(TEST_DIR + "corrupt.json", FileAccess.WRITE)
	file.store_string("{ invalid json }")
	file.close()
	run_test("Corrupted JSON: returns null", manager.load_game("corrupt") == null)

	run_test("Missing file: returns null", manager.load_game("nonexistent") == null)

	file = FileAccess.open(TEST_DIR + "not_a_dict.json", FileAccess.WRITE)
	file.store_string("[1, 2, 3]")
	file.close()
	run_test("Non-object JSON: returns null", manager.load_game("not_a_dict") == null)

	var future := {"version": 3, "data": "future"}
	file = FileAccess.open(TEST_DIR + "future.json", FileAccess.WRITE)
	file.store_string(JSON.stringify(future))
	file.close()
	var result = manager.load_game("future")
	run_test("Future version: handled gracefully",
		result == null or int(result.get("version", 0)) == 3)

# --- 6. slots -------------------------------------------------------------

func test_save_slot_management() -> void:
	cleanup()
	var manager = _new_manager()

	for slot in 3:
		var game := _new_game(100 + slot)
		_play_tricks(game, 2)
		var saved := game.save_game()
		run_test("Slot %d: saved" % slot, manager.save_slot(slot, saved))
		run_test("Slot %d: seed stored" % slot, int(saved["seed"]) == 100 + slot)

	var slots: Array[int] = _new_manager().list_slots()
	run_test("Slots: 3 saved", slots.size() == 3, str(slots))

	for slot in 3:
		var data = manager.load_slot(slot)
		run_test("Slot %d: loads" % slot, data != null)
		if data != null:
			run_test("Slot %d: seed %d" % [slot, 100 + slot], data["seed"] == 100 + slot)

	# Le profil, les réglages et l'autosave ne sont pas des slots.
	manager.save_game({"seed": 7}, "autosave")
	run_test("Slots: only slot files listed", manager.list_slots().size() == 3)

	run_test("Delete slot: removed", manager.delete_slot(1))
	slots = manager.list_slots()
	run_test("Delete slot: 2 remain", slots.size() == 2, str(slots))
	run_test("Delete slot: slot 1 gone", manager.load_slot(1) == null)
	run_test("Delete slot: slot 2 kept", manager.load_slot(2) != null)
	run_test("Delete slot: missing is a no-op", manager.delete_slot(9) == false)

# --- 7. format cloud ------------------------------------------------------

func test_cloud_sync_format() -> void:
	var game := _new_game(555)
	_play_tricks(game, 3)

	var export := game.export_for_cloud()
	var text := JSON.stringify(export)
	run_test("Cloud export: no absolute paths",
		not text.contains("/home/") and not text.contains("user://"))
	run_test("Cloud export: has seed", export.has("seed"))
	run_test("Cloud export: has moves", export.has("moves"))
	run_test("Cloud export: has timestamp", export.has("timestamp"))
	run_test("Cloud export: moves played", export["moves"].size() == 6)
	run_test("Cloud export: JSON portable", JSON.parse_string(text) is Dictionary)

	var game2 := Game.new()
	run_test("Cloud import: accepted", game2.import_from_cloud(export))
	run_test("Cloud import: seed match", game2.get_seed() == 555)
	run_test("Cloud import: same mode", game2.get_mode() == game.get_mode())
	run_test("Cloud import: same scores", game2.get_scores() == game.get_scores())
	run_test("Cloud import: same state",
		game2.compute_state_checksum() == game.compute_state_checksum())

	# Le même aller-retour par le texte JSON (ce qui part vraiment au cloud).
	var parsed = JSON.parse_string(text)
	var game3 := Game.new()
	run_test("Cloud import over JSON: accepted", game3.import_from_cloud(parsed))
	run_test("Cloud import over JSON: same state",
		game3.compute_state_checksum() == game.compute_state_checksum())
	run_test("Cloud import: empty refused", not Game.new().import_from_cloud({}))

# --- 8. dossiers ----------------------------------------------------------

func test_save_directories() -> void:
	var manager := SaveManagerScript.new()
	run_test("Saves dir created", DirAccess.dir_exists_absolute("user://saves/"))
	run_test("Replays dir created", DirAccess.dir_exists_absolute("user://saves/replays/"))
	run_test("Manager keeps default dir", manager.base_dir == "user://saves/")

func _initialize() -> void:
	print("=== Save/Load System Tests ===")
	print("[INFO] Godot %s — dossier %s" % [Engine.get_version_info()["string"], TEST_DIR])
	test_save_game_in_progress()
	test_save_profile()
	test_profile_migration_v1_to_v2()
	test_replay_save_load()
	test_settings_persistence()
	test_corrupted_save_handling()
	test_save_slot_management()
	test_cloud_sync_format()
	test_save_directories()
	cleanup()
	print("=== Results: %d passed, %d failed ===" % [passed, failed])
	quit(failed)

func _main() -> void:
	_initialize()
