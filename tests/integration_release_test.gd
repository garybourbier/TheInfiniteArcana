extends SceneTree

# Mission 0020 — validation intégration & release (smoke test complet).
#
# La fiche décrivait une API qui n'existe pas dans ce moteur : is_game_over(),
# new_hand(), setup_mode_a1()/setup_mode_b(), play_ai_turn(), ai_choose_move(),
# ai_difficulty, et un export Android. La suite passe donc par les vrais
# chemins, déjà éprouvés par les missions 0013 à 0019 :
#   - TarotGame.start_game_with_seed(mode, graine), set_difficulty(),
#     play_ai_card() / play_card("player", index) / resolve_trick(),
#     finished, save_game() / load_game(), compute_state_checksum(),
#     export_moves(), play_move(), get_seed() / get_mode() / get_winner() ;
#   - SaveManager pour profil, réglages, slots et replays ;
#   - ProfileManager et ReplayManager, ajoutés par cette mission
#     (scripts/tools/), au-dessus de SaveManager ;
#   - DrawAnimation.effective_duration() pour le mouvement réduit.
#
# Écarts assumés, écrits noir sur blanc :
#   - Un « frame » au sens de la fiche est un coup : on mesure le temps par
#     coup (médiane < 16 ms, p99 < 50 ms, soit 60 FPS) et on rapporte aussi
#     le temps par donne (100 donnes Mode B difficile) comme repère.
#   - Les presets d'export sont Linux, Windows, macOS et Web : pas d'Android.
#     La configuration (preset runnable, chemin de sortie) est vérifiée toujours ;
#     les artefacts de build/ sont ignorés par git (sorties de CI), donc leur
#     empreinte SHA-256 est rapportée en INFO quand l'export a été fait sur ce
#     poste et n'est pas exigée d'un clone neuf.
#   - Le moteur est un duel à deux sièges : Mode A1 fait 18 plis, Mode B 18
#     plis avec un talon de 42 cartes ; les deux sièges sont joués par les
#     agents du moteur (play_ai_card pour l'IA, TarotRules pour le joueur).
#   - Les écritures se font dans user://saves/integration_release/ : aucune
#     vraie sauvegarde n'est touchée.

const Game = preload("res://scripts/core/tarot_game.gd")
const Rules = preload("res://scripts/core/tarot_rules.gd")
const SaveManagerScript = preload("res://scripts/tools/save_manager.gd")
const ProfileManagerScript = preload("res://scripts/tools/profile_manager.gd")
const ReplayManagerScript = preload("res://scripts/tools/replay_manager.gd")
const DrawAnimation = preload("res://scripts/ui/draw_animation.gd")

const TEST_DIR := "user://saves/integration_release/"
const PRESETS_FILE := "export_presets.cfg"
const PROJECT_FILE := "project.godot"
const MAIN_SCENE := "scenes/main.tscn"
const SEED := 20261203
const LOOP_GUARD := 400

## Une frame de jeu à 60 FPS : budget d'un coup.
const FRAME_BUDGET_MS := 16.0
const FRAME_P99_MS := 50.0
const FULL_GAMES := 100
const BATCH_GAMES := 500
const MEMORY_LIMIT_MB := 100.0
const DETERMINISM_SEEDS := [1, 42, 12345, 999999]

const LANGUAGES := ["en", "fr", "es", "de", "ru", "zh", "ja", "ar"]
const TRANSLATION_SAMPLES := {
	"en": "Close", "fr": "Fermer", "es": "Cerrar", "de": "Schließen",
	"ru": "Закрыть", "zh": "关闭", "ja": "閉じる", "ar": "إغلاق",
}

## nom du preset → chemin de sortie attendu dans build/.
const EXPORT_PRESETS := {
	"Linux": "build/linux/infinite-arcana.linux.x86_64",
	"Windows": "build/windows/infinite-arcana.windows.exe",
	"macOS": "build/macos/infinite-arcana.macos.zip",
	"Web": "build/web/index.html",
}

var passed := 0
var failed := 0


func run_test(name: String, condition: bool, msg: String = "") -> void:
	if condition:
		print("[PASS] %s" % name)
		passed += 1
	else:
		printerr("[FAIL] %s%s" % [name, " - " + msg if msg else ""])
		failed += 1


func info(message: String) -> void:
	print("[INFO] %s" % message)


# --- outils ---------------------------------------------------------------

# Type volontairement implicite : `class_name` n'entre dans le cache des classes
# qu'après un passage par l'éditeur, et la PREUVE lance le script directement
# avec --script.
func _new_save_manager():
	return SaveManagerScript.new(TEST_DIR)


func _new_profile_manager():
	return ProfileManagerScript.new(TEST_DIR)


func _new_replay_manager():
	return ReplayManagerScript.new(TEST_DIR)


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


func _absolute(path: String) -> String:
	return ProjectSettings.globalize_path("res://" + path)


func _ai_state(game) -> Dictionary:
	return {
		"talon_size": game.draw_pile.size(),
		"trumps_played": game.trumps_played,
		"bouts_played": game.bouts_played,
		"excuse_played": game.excuse_played,
		"points_by_suit": game.points_by_suit.duplicate(),
		"trick_history": game.trick_history.duplicate(true),
	}


## Joue un coup : le siège au trait est joué par l'IA du moteur (play_ai_card)
## ou, pour le joueur, par la même sélection que l'interface ; le pli est
## résolu à la deuxième carte. Retourne false si le moteur refuse le coup.
func _play_one(game) -> bool:
	var who: String = game.get_current_player()
	if who.is_empty():
		return false
	var played := false
	if who == "ai":
		played = game.play_ai_card()
	else:
		var legal: Array[int] = Rules.legal_indices(game.player_hand, game.current_trick)
		if legal.is_empty():
			return false
		var index: int = Rules.ai_choose_index(game.player_hand, legal, game.current_trick)
		if game.difficulty == "hard":
			if game.mode == "B":
				index = Rules.ai_choose_index_mode_b(game.player_hand, legal, game.current_trick, _ai_state(game))
			else:
				index = Rules.ai_choose_index_hard(game.player_hand, legal, game.current_trick)
		played = game.play_card("player", index)
	if not played:
		return false
	if game.current_trick.size() == 2:
		game.resolve_trick()
	return true


## Joue une donne entière. Retourne le nombre de plis joués (-1 si la donne
## ne s'est pas terminée dans la garde).
func _play_full_game(game) -> int:
	var guard := 0
	while not game.finished and guard < LOOP_GUARD:
		guard += 1
		if not _play_one(game):
			return -1
	if not game.finished:
		return -1
	return game.trick_number


func _percentile(values: Array, ratio: float) -> float:
	values.sort()
	if values.is_empty():
		return 0.0
	var index := mini(int(values.size() * ratio), values.size() - 1)
	return float(values[index])


func _median(values: Array) -> float:
	values.sort()
	if values.is_empty():
		return 0.0
	return float(values[values.size() / 2])


func _same_memory(first: Dictionary, second: Dictionary) -> bool:
	if first.size() != second.size():
		return false
	for key in first:
		if not second.has(key) or not _same_value(first[key], second[key]):
			return false
	return true


## Égalité tolérante au JSON : un entier relu devient un flottant (4 vs 4.0).
func _same_value(first, second) -> bool:
	if first is Array:
		if not second is Array or (second as Array).size() != (first as Array).size():
			return false
		for index in range((first as Array).size()):
			if not _same_value(first[index], second[index]):
				return false
		return true
	if first is Dictionary:
		return second is Dictionary and _same_memory(first, second)
	if (first is int or first is float) and (second is int or second is float):
		return is_equal_approx(float(first), float(second))
	return str(first) == str(second)


func _file_bytes_mb(path: String) -> float:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return 0.0
	var size := file.get_length()
	file.close()
	return float(size) / (1024.0 * 1024.0)


func _sha256(path: String) -> String:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return ""
	var context := HashingContext.new()
	if context.start(HashingContext.HASH_SHA256) != OK:
		file.close()
		return ""
	while file.get_position() < file.get_length():
		context.update(file.get_buffer(65536))
	file.close()
	return context.finish().hex_encode()


# --- 1. premier lancement d'un nouveau joueur ---------------------------------

func test_fresh_player_journey() -> void:
	_clear_dir(TEST_DIR)
	var profile_mgr = _new_profile_manager()

	# 1. Nouveau joueur : premier lancement (aucun profil sur le disque).
	run_test("Fresh: detects first run", profile_mgr.is_first_run())

	# 2. Création du profil avec les valeurs par défaut.
	var profile = profile_mgr.create_profile("TestJoueur", "fr")
	run_test("Fresh: profile created", profile != null and str(profile["player_name"]) == "TestJoueur")
	run_test("Fresh: defaults set",
		profile != null and str(profile["preferences"]["ai_difficulty"]) == "normal")
	run_test("Fresh: profile v%d written" % SaveManagerScript.PROFILE_VERSION,
		profile != null and int(profile["version"]) == SaveManagerScript.PROFILE_VERSION)
	run_test("Fresh: profile file on disk", not profile_mgr.is_first_run())

	# 3. Première donne Mode A1, difficulté facile (18 plis, sans talon).
	var game = Game.new()
	game.set_difficulty("easy")
	game.start_game_with_seed("A1", SEED)
	var moves := _play_full_game(game)
	run_test("Fresh: Mode A1 completes", bool(game.finished), "%d plis" % moves)
	run_test("Fresh: A1 plays its 18 tricks", moves == game.tricks_total(),
		"%d plis sur %d" % [moves, game.tricks_total()])

	# 4. Sauvegarde automatique dans le slot 0.
	var save_mgr = _new_save_manager()
	var saved: bool = save_mgr.save_slot(0, game.save_game())
	var reloaded = save_mgr.load_slot(0)
	run_test("Fresh: auto-save works", saved and reloaded != null)
	run_test("Fresh: auto-save keeps the game",
		reloaded != null and str(reloaded.get("mode", "")) == "A1")
	run_test("Fresh: slot listed", save_mgr.list_slots().has(0))

	# 5. Deuxième donne : Mode B difficile (talon de 42 cartes).
	var game_b = Game.new()
	game_b.set_difficulty("hard")
	game_b.start_game_with_seed("B", SEED + 1)
	var moves_b := _play_full_game(game_b)
	run_test("Fresh: Mode B hard completes", bool(game_b.finished), "%d plis" % moves_b)
	run_test("Fresh: B plays all its tricks",
		moves_b > 0 and moves_b == game_b.tricks_total(),
		"%d plis sur %d" % [moves_b, game_b.tricks_total()])

	# 6. Les statistiques du profil suivent les deux donnes terminées.
	profile_mgr.update_stats(game.points["player"] > game.points["ai"], game.points["player"])
	profile_mgr.update_stats(game_b.points["player"] > game_b.points["ai"], game_b.points["player"])
	profile = profile_mgr.load_profile()
	run_test("Fresh: stats updated", profile != null and int(profile["stats"]["games_played"]) >= 2)
	var stats: Dictionary = profile_mgr.get_stats()
	run_test("Fresh: stats coherent",
		int(stats["games_played"]) == 2 and int(stats["games_won"]) + int(stats["games_lost"]) == 2,
		"jouées=%d gagnées=%d perdues=%d" % [
			int(stats["games_played"]), int(stats["games_won"]), int(stats["games_lost"])])
	run_test("Fresh: best score is the better game",
		int(stats["best_score"]) == maxi(game.points["player"], game_b.points["player"]))


# --- 2. sauvegarde / chargement en cours de donne -----------------------------

func test_save_load_cycle() -> void:
	var game = Game.new()
	game.set_difficulty("hard")
	game.start_game_with_seed("B", SEED)
	while game.trick_number < 10 and not game.finished:
		if not _play_one(game):
			break
	run_test("Save/Load: mid-game reached", game.trick_number >= 10 and not game.finished,
		"%d plis" % game.trick_number)

	var moves_played: Array = game.export_moves()
	var mid_state: Dictionary = game.save_game()
	var save_mgr = _new_save_manager()
	run_test("Save/Load: written", save_mgr.save_game(mid_state, "integration_mid"))

	# Nouvelle session : on relit le fichier, comme au lancement du jeu.
	var game2 = Game.new()
	var loaded = save_mgr.load_game("integration_mid")
	run_test("Save/Load: read back", loaded != null and game2.load_game(loaded))
	run_test("Save/Load: seed preserved", game2.get_seed() == game.get_seed())
	run_test("Save/Load: mode preserved", game2.get_mode() == game.get_mode())
	run_test("Save/Load: trick preserved",
		JSON.stringify(game2.get_current_trick()) == JSON.stringify(game.get_current_trick()))
	run_test("Save/Load: scores preserved", game2.get_scores() == game.get_scores())
	run_test("Save/Load: AI memory preserved",
		_same_memory(game2.get_ai_memory(), game.get_ai_memory()),
		str(game2.get_ai_memory()))
	run_test("Save/Load: difficulty preserved", game2.difficulty == game.difficulty)
	run_test("Save/Load: state checksum preserved",
		game2.compute_state_checksum() == game.compute_state_checksum())

	# La partie reprend et se termine.
	var moves := _play_full_game(game2)
	run_test("Save/Load: completable", bool(game2.finished), "%d plis" % moves)

	# Repère : la même donne rejouée depuis sa graine et ses coups déjà joués
	# doit finir sur le même état que la partie reprise.
	var reference = Game.new()
	reference.set_difficulty("hard")
	reference.start_game_with_seed("B", SEED)
	for move in moves_played:
		if not reference.play_move(str(move["card"])):
			break
	_play_full_game(reference)
	run_test("Save/Load: same final checksum as an uninterrupted replay",
		reference.compute_state_checksum() == game2.compute_state_checksum())


# --- 3. replay de bout en bout ------------------------------------------------

func test_replay_system_e2e() -> void:
	var game = Game.new()
	game.set_difficulty("normal")
	game.start_game_with_seed("B", 424242)

	var replay_mgr = _new_replay_manager()
	replay_mgr.start_recording(game)
	var steps := 0
	var snapshots := 0
	while not game.finished and steps < LOOP_GUARD:
		if not _play_one(game):
			break
		steps += 1
		snapshots += replay_mgr.record_step()
	var replay: Dictionary = replay_mgr.stop_recording()

	run_test("Replay: recorded", not replay.is_empty())
	run_test("Replay: has moves", (replay["moves"] as Array).size() > 0,
		"%d coups" % (replay["moves"] as Array).size())
	run_test("Replay: one snapshot per move", snapshots == steps and steps > 0,
		"%d instantanés pour %d coups" % [snapshots, steps])
	run_test("Replay: seed recorded", int(replay["seed"]) == 424242)
	run_test("Replay: mode recorded", str(replay["mode"]) == "B")
	run_test("Replay: moves carry card ids",
		(replay["moves"] as Array).all(func(move): return not str(move["card"]).is_empty()))
	run_test("Replay: moves carry state checksums",
		(replay["moves"] as Array).all(func(move): return str(move["checksum"]) != ""))

	run_test("Replay: saved", replay_mgr.save_replay(replay, "e2e_replay"))
	var loaded = replay_mgr.load_replay("e2e_replay")
	run_test("Replay: loaded", loaded != null)
	if loaded == null:
		return
	run_test("Replay over JSON: same move count",
		(loaded["moves"] as Array).size() == (replay["moves"] as Array).size())
	run_test("Replay over JSON: same cards",
		JSON.stringify((loaded["moves"] as Array).map(func(move): return str(move["card"])))
		== JSON.stringify((replay["moves"] as Array).map(func(move): return str(move["card"]))))
	run_test("Replay over JSON: same seed and mode",
		int(loaded["seed"]) == int(replay["seed"]) and str(loaded["mode"]) == str(replay["mode"]))

	# Rejouer sans IA : chaque coup enregistré, avec la même graine et la même
	# difficulté, doit laisser exactement le même état (empreinte par coup).
	var replayed = Game.new()
	replayed.set_difficulty(str(loaded["difficulty"]))
	replayed.start_game_with_seed(str(loaded["mode"]), int(loaded["seed"]))
	var issues: Array[String] = []
	for index in range((loaded["moves"] as Array).size()):
		var move: Dictionary = loaded["moves"][index]
		var who: String = str(move["player"])
		if replayed.get_current_player() != who:
			issues.append("coup %d : siège %s au lieu de %s" % [index, replayed.get_current_player(), who])
			break
		if not replayed.play_move(str(move["card"])):
			issues.append("coup %d : %s refusée" % [index, move["card"]])
			break
		if replayed.compute_state_checksum() != int(move["checksum"]):
			issues.append("coup %d : empreinte %d au lieu de %d" % [
				index, replayed.compute_state_checksum(), int(move["checksum"])])
			break
	run_test("Replay: every step reproduces the state", issues.is_empty(), ", ".join(issues))
	run_test("Replay: final state matches", replayed.compute_state_checksum() == game.compute_state_checksum())
	run_test("Replay: final scores match", replayed.get_scores() == game.get_scores())


# --- 4. réglages : modifier → sauver → redémarrer → relire -------------------

func test_settings_persistence_e2e() -> void:
	var save_mgr = _new_save_manager()
	var custom_settings := {
		"video": {"fullscreen": true, "resolution": "1280x720", "vsync": false},
		"audio": {"master": 0.7, "sfx": 0.9, "music": 0.5, "mute": false},
		"gameplay": {"auto_sort_hand": false, "show_hints": false, "confirm_discard": true},
		"accessibility": {"reduced_motion": true, "high_contrast": true, "font_scale": 1.25},
	}
	run_test("Settings: written", save_mgr.save_settings(custom_settings))

	# Nouvelle session : un manager neuf relit user://saves/settings.json.
	var rebooted = _new_save_manager()
	var loaded: Dictionary = rebooted.load_settings()
	run_test("Settings: video fs", bool(loaded["video"]["fullscreen"]))
	run_test("Settings: video res", str(loaded["video"]["resolution"]) == "1280x720")
	run_test("Settings: video vsync", not bool(loaded["video"]["vsync"]))
	run_test("Settings: audio master", is_equal_approx(float(loaded["audio"]["master"]), 0.7))
	run_test("Settings: audio sfx", is_equal_approx(float(loaded["audio"]["sfx"]), 0.9))
	run_test("Settings: gameplay hints", not bool(loaded["gameplay"]["show_hints"]))
	run_test("Settings: gameplay confirm", bool(loaded["gameplay"]["confirm_discard"]))
	run_test("Settings: a11y reduced", bool(loaded["accessibility"]["reduced_motion"]))
	run_test("Settings: a11y contrast", bool(loaded["accessibility"]["high_contrast"]))
	run_test("Settings: a11y font", is_equal_approx(float(loaded["accessibility"]["font_scale"]), 1.25))

	# Un fichier partiel (version antérieure) retombe sur les valeurs par défaut.
	save_mgr.save_settings({"audio": {"master": 0.3}})
	var partial: Dictionary = rebooted.load_settings()
	run_test("Settings: missing sections fall back to defaults",
		is_equal_approx(float(partial["audio"]["master"]), 0.3)
		and partial.has("video") and partial.has("gameplay") and partial.has("accessibility"))


# --- 5. changement de langue à chaud -----------------------------------------

func test_localization_switch() -> void:
	var untranslated: Array[String] = []
	var mismatched: Array[String] = []
	for lang in LANGUAGES:
		TranslationServer.set_locale(lang)
		var menu_title: String = tr("Fermer")
		if menu_title == "Fermer" and lang != "fr":
			untranslated.append(lang)
		if menu_title != str(TRANSLATION_SAMPLES[lang]):
			mismatched.append("%s: « %s »" % [lang, menu_title])
	run_test("i18n: %d languages have a translation" % LANGUAGES.size(), untranslated.is_empty(),
		", ".join(untranslated))
	run_test("i18n: each language uses its own translation", mismatched.is_empty(),
		", ".join(mismatched))
	TranslationServer.set_locale("fr")
	run_test("i18n: switching back to French", tr("Fermer") == "Fermer")


# --- 6. accessibilité : mouvement réduit ------------------------------------

func test_accessibility_toggles() -> void:
	run_test("A11y: reduced motion declared", ProjectSettings.has_setting("accessibility/reduced_motion"))
	ProjectSettings.set_setting("accessibility/reduced_motion", false)
	run_test("A11y: draw animation lasts 0.6 s", is_equal_approx(DrawAnimation.effective_duration(0.6), 0.6))
	ProjectSettings.set_setting("accessibility/reduced_motion", true)
	run_test("A11y: reduced motion active", is_zero_approx(DrawAnimation.effective_duration(0.6)))
	run_test("A11y: reduced motion cuts every animation",
		is_zero_approx(DrawAnimation.effective_duration(2.5)))
	ProjectSettings.set_setting("accessibility/reduced_motion", false)
	run_test("A11y: setting restored for the next run",
		is_equal_approx(DrawAnimation.effective_duration(0.6), 0.6))


# --- 7. presets d'export -----------------------------------------------------

func _preset_blocks(content: String) -> Dictionary:
	var blocks := {}
	var current := ""
	for raw_line in content.split("\n"):
		var line := raw_line.strip_edges()
		if line.begins_with("[preset."):
			current = line.trim_prefix("[preset.").trim_suffix("]")
			# [preset.N.options] décrit le preset N : ce n'est pas un preset.
			if current.contains("."):
				current = ""
				continue
			blocks[current] = ""
		elif not current.is_empty():
			blocks[current] = str(blocks[current]) + line + "\n"
	return blocks


func _preset_value(block: String, key: String) -> String:
	for raw_line in block.split("\n"):
		var line := raw_line.strip_edges()
		if line.begins_with(key + "="):
			return line.trim_prefix(key + "=").strip_edges().trim_prefix("\"").trim_suffix("\"")
	return ""


func test_export_presets_validation() -> void:
	run_test("Export: presets file exists", FileAccess.file_exists(PRESETS_FILE))
	if not FileAccess.file_exists(PRESETS_FILE):
		return
	var blocks := _preset_blocks(FileAccess.get_file_as_string(PRESETS_FILE))
	var names: Array[String] = []
	for index in blocks:
		names.append(_preset_value(str(blocks[index]), "name"))
	for preset in EXPORT_PRESETS:
		run_test("Export: has %s preset" % preset, names.has(preset), str(names))
		var block := ""
		for index in blocks:
			if _preset_value(str(blocks[index]), "name") == preset:
				block = str(blocks[index])
		run_test("Export: %s runnable" % preset,
			_preset_value(block, "runnable") == "true")
		run_test("Export: %s writes its artifact" % preset,
			_preset_value(block, "export_path") == str(EXPORT_PRESETS[preset]),
			_preset_value(block, "export_path"))
	run_test("Export: %d runnable presets" % EXPORT_PRESETS.size(),
		names.size() == EXPORT_PRESETS.size(), str(names))


# --- 8. build : sources et artefacts ----------------------------------------

func test_build_artifacts() -> void:
	# Ce qu'un clone neuf contient toujours : les sources de l'export.
	run_test("Build: main scene exists", FileAccess.file_exists(MAIN_SCENE))
	run_test("Build: project.godot exists", FileAccess.file_exists(PROJECT_FILE))
	run_test("Build: export_presets.cfg exists", FileAccess.file_exists(PRESETS_FILE))
	run_test("Build: main scene is declared",
		str(ProjectSettings.get_setting("application/run/main_scene", "")).contains("main.tscn"))

	# Les artefacts sont des sorties de CI (build/ est ignoré par git) : quand
	# l'export a été fait sur ce poste, on vérifie que chacun est lisible et on
	# rapportre son empreinte SHA-256 ; sinon on le signale et on ne prétend pas
	# l'avoir validé.
	var present := 0
	for preset in EXPORT_PRESETS:
		var path := _absolute(str(EXPORT_PRESETS[preset]))
		if not FileAccess.file_exists(path):
			info("Build: %s export absent (build/ ignoré par git) — non vérifié ici" % preset)
			continue
		present += 1
		var digest := _sha256(path)
		run_test("Build: %s artifact readable" % preset,
			not digest.is_empty() and _file_bytes_mb(path) > 0.0,
			"%s" % path)
		info("Build: %s — %.1f Mo — sha256 %s" % [preset, _file_bytes_mb(path), digest])
	info("Build: %d/%d artefacts présents sur ce poste" % [present, EXPORT_PRESETS.size()])
	if present == 0:
		info("Build: lancer les exports CI (export-release) pour vérifier les artefacts")


# --- 9. déterminisme des empreintes -----------------------------------------

func _checksum_of(seed_value: int) -> int:
	var game = Game.new()
	game.set_difficulty("hard")
	game.start_game_with_seed("B", seed_value)
	if _play_full_game(game) < 0:
		return 0
	return game.compute_state_checksum()


func test_checksums_determinism() -> void:
	for seed_value in DETERMINISM_SEEDS:
		var first := _checksum_of(seed_value)
		var second := _checksum_of(seed_value)
		run_test("Determinism: seed %d computed" % seed_value, first != 0)
		run_test("Determinism: seed %d, two runs agree" % seed_value, first == second)

	var game = Game.new()
	game.set_difficulty("normal")
	game.start_game_with_seed("A1", SEED)
	_play_full_game(game)
	var exported := game.export_for_cloud()
	var imported = Game.new()
	run_test("Determinism: cloud round trip accepted", imported.import_from_cloud(exported))
	run_test("Determinism: cloud round trip reproduces the state",
		imported.compute_state_checksum() == game.compute_state_checksum())
	run_test("Determinism: cloud export checksum is text",
		str(exported["checksum"]) == str(game.compute_state_checksum()))


# --- 10. budget de performance ---------------------------------------------

func test_performance_budget() -> void:
	var move_times: Array[float] = []
	var game_times: Array[float] = []
	for index in FULL_GAMES:
		var game = Game.new()
		game.set_difficulty("hard")
		game.start_game_with_seed("B", SEED + index)
		var started := Time.get_ticks_usec()
		var guard := 0
		while not game.finished and guard < LOOP_GUARD:
			guard += 1
			var move_started := Time.get_ticks_usec()
			if not _play_one(game):
				break
			move_times.append(float(Time.get_ticks_usec() - move_started) / 1000.0)
		game_times.append(float(Time.get_ticks_usec() - started) / 1000.0)
		if not game.finished:
			run_test("Perf: game %d completes" % index, false, "%d plis" % guard)
			return

	var median_move := _median(move_times.duplicate())
	var p99_move := _percentile(move_times.duplicate(), 0.99)
	var median_game := _median(game_times.duplicate())
	var p99_game := _percentile(game_times.duplicate(), 0.99)
	info("Perf: %d coups, %d donnes — coup médian %.2f ms, p99 %.2f ms — donne médiane %.1f ms, p99 %.1f ms" % [
		move_times.size(), game_times.size(), median_move, p99_move, median_game, p99_game])
	run_test("Perf: median move < 16 ms (60 FPS)", median_move < FRAME_BUDGET_MS, "%.2f ms" % median_move)
	run_test("Perf: p99 move < 50 ms", p99_move < FRAME_P99_MS, "%.2f ms" % p99_move)
	run_test("Perf: median Mode B hard game < 50 ms", median_game < 50.0, "%.1f ms" % median_game)
	run_test("Perf: p99 Mode B hard game < 200 ms", p99_game < 200.0, "%.1f ms" % p99_game)


# --- 11. stabilité mémoire --------------------------------------------------

func test_memory_stability() -> void:
	# Une session longue : 500 donnes Mode B jouées l'une après l'autre, chaque
	# instance libérée à la fin (RefCounted : libération immédiate).
	var mem_start := OS.get_static_memory_usage()
	for index in BATCH_GAMES:
		var game = Game.new()
		game.set_difficulty("normal")
		game.start_game_with_seed("B", SEED + index)
		if _play_full_game(game) < 0:
			run_test("Memory: game %d completes" % index, false)
			return
		game = null
	var mem_end := OS.get_static_memory_usage()
	var delta_mb := float(mem_end - mem_start) / (1024.0 * 1024.0)
	info("Memory: %d donnes Mode B — delta %+.1f Mo" % [BATCH_GAMES, delta_mb])
	run_test("Memory: delta < %.0f MB" % MEMORY_LIMIT_MB, delta_mb < MEMORY_LIMIT_MB,
		"%.1f Mo" % delta_mb)


# --- 12. chemins portables --------------------------------------------------

func test_cross_platform_paths() -> void:
	var save_mgr = _new_save_manager()
	var profile_mgr = _new_profile_manager()
	var replay_mgr = _new_replay_manager()
	var data := {"test": "cross_platform", "seed": 123}

	run_test("Paths: user:// works", save_mgr.save_game(data, "cross_test"))
	var loaded = save_mgr.load_game("cross_test")
	run_test("Paths: data intact", loaded != null and str(loaded["test"]) == "cross_platform")
	run_test("Paths: written under user://",
		FileAccess.file_exists(save_mgr.base_dir + "cross_test.json"))

	# Le profil traverse le disque sans perdre son contenu ni ses accents.
	var profile = profile_mgr.create_profile("Joueur éàü", "fr")
	run_test("Paths: profile survives accents",
		profile != null and str(profile["player_name"]) == "Joueur éàü")

	# Un replay relu depuis une session neuve garde ses coups.
	var game = Game.new()
	game.set_difficulty("normal")
	game.start_game_with_seed("B", SEED)
	var recorder = _new_replay_manager()
	recorder.start_recording(game)
	for _index in 6:
		if not _play_one(game):
			break
		recorder.record_step()
	var replay: Dictionary = recorder.stop_recording()
	var second = _new_replay_manager()
	run_test("Paths: replay saved", second.save_replay(replay, "cross_replay"))
	var reread = second.load_replay("cross_replay")
	run_test("Paths: replay intact across sessions",
		reread != null and (reread["moves"] as Array).size() == (replay["moves"] as Array).size())

	# Les chemins d'export restent relatifs : un checkout ailleurs les suit.
	var blocks := _preset_blocks(FileAccess.get_file_as_string(PRESETS_FILE))
	var absolute_paths: Array[String] = []
	for index in blocks:
		var path := _preset_value(str(blocks[index]), "export_path")
		if path.begins_with("/") or path.contains(":"):
			absolute_paths.append(path)
	run_test("Paths: preset export paths are relative", absolute_paths.is_empty(),
		", ".join(absolute_paths))


func _initialize() -> void:
	print("=== Integration & Release Validation ===")
	print("[INFO] Godot %s — %d cœurs" % [Engine.get_version_info()["string"], OS.get_processor_count()])
	test_fresh_player_journey()
	test_save_load_cycle()
	test_replay_system_e2e()
	test_settings_persistence_e2e()
	test_localization_switch()
	test_accessibility_toggles()
	test_export_presets_validation()
	test_build_artifacts()
	test_checksums_determinism()
	test_performance_budget()
	test_memory_stability()
	test_cross_platform_paths()
	print("=== Results: %d passed, %d failed ===" % [passed, failed])
	quit(failed)
