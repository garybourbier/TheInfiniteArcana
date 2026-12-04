extends SceneTree

# Mission 0019 — API de modding : paquets, variantes de règles, IA scriptées,
# thèmes, dépendances, sandbox, versions et export.
#
# La fiche décrivait une API d'un autre moteur (setup_mode_b(), new_hand(),
# get_deck_size(), ZipWriter, Theme.set_default_property, `except`). Le jeu
# expose un duel à deux sièges joué par TarotGame.start_game_with_seed() +
# play_move(), et Godot 4 n'a pas de ZipWriter (c'est ZIPPacker). La suite passe
# donc par les vrais chemins :
#   - scripts/modding/ (ModLoader, Mod et ses sous-types, ThemeManager) ;
#   - TarotGame.set_custom_deck() / apply_rule_variant() ;
#   - export zip réel, relu avec ZIPReader.
# Écarts assumés : un moteur à deux sièges ne joue pas une variante à 3 joueurs
# (elle est chargée et exposée, mais la donne reste à 2) ; la « sandbox » est un
# contrôle statique du script avant compilation, pas une prison d'exécution
# (GDScript n'en offre pas) — c'est écrit dans scripts/modding/mod_sandbox.gd.

const LoaderScript = preload("res://scripts/modding/mod_loader.gd")
const ThemeManagerScript = preload("res://scripts/modding/theme_manager.gd")
const SemverScript = preload("res://scripts/modding/mod_semver.gd")
const SandboxScript = preload("res://scripts/modding/mod_sandbox.gd")
const GameScript = preload("res://scripts/core/tarot_game.gd")
const RulesScript = preload("res://scripts/core/tarot_rules.gd")

const MODS_DIR := "user://mods/"
const DISC_DIR := "user://mods/_disc_0019"
const TEST_DIR := "user://mods/_test_0019"
const EXPORT_ZIP := "user://mods/export_test.zip"
const MINOR_SUITS := ["batons", "epees", "coupes", "deniers"]

const AI_SOURCE := """extends AIBase

func choose_move(game_state: Dictionary, legal_moves: Array) -> int:
	if legal_moves.is_empty():
		return -1
	var hand: Array = game_state.get("hand", [])
	for move in legal_moves:
		var index := int(move)
		if index < 0 or index >= hand.size():
			continue
		var card: Dictionary = hand[index]
		if str(card.get("suit", "")) == "trump" and int(card.get("rank", 0)) < 10:
			return index
	return int(legal_moves[0])

func get_name() -> String:
	return "Prudente"

func get_version() -> String:
	return "1.0"
"""

const MALICIOUS_SOURCE := """extends AIBase

func choose_move(game_state: Dictionary, legal_moves: Array) -> int:
	var file := FileAccess.open("user://../../etc/passwd", FileAccess.READ)
	return int(legal_moves[0]) if not legal_moves.is_empty() else -1
"""

var passed := 0
var failed := 0

func run_test(name: String, condition: bool, msg: String = "") -> void:
	if condition:
		print("[PASS] %s" % name)
		passed += 1
	else:
		printerr("[FAIL] %s%s" % [name, " - " + msg if msg else ""])
		failed += 1

# --- Outils de test --------------------------------------------------------

func _erase_dir(path: String) -> void:
	var dir := DirAccess.open(path)
	if dir == null:
		return
	dir.list_dir_begin()
	var entry := dir.get_next()
	while entry != "":
		var full := path.path_join(entry)
		if dir.current_is_dir():
			_erase_dir(full)
		else:
			DirAccess.remove_absolute(full)
		entry = dir.get_next()
	dir.list_dir_end()
	DirAccess.remove_absolute(path)

func _write_manifest(dir: String, manifest: Dictionary) -> String:
	DirAccess.make_dir_recursive_absolute(dir)
	var path := dir.path_join("manifest.json")
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(manifest, "  "))
	file.close()
	return path

func _marseille_cards() -> Array:
	var cards: Array = []
	for number in range(0, 22):
		var name := "Le Mat" if number == 0 else "Arcane %d" % number
		cards.append({
			"id": number,
			"name": name,
			"arcana": "major",
			"number": number,
			"suit": null,
			"image": "cards/%02d.png" % number,
		})
	for suit in MINOR_SUITS:
		for number in range(1, 15):
			cards.append({
				"id": "%s_%02d" % [suit, number],
				"name": "%s %d" % [suit, number],
				"arcana": "minor",
				"number": number,
				"suit": suit,
				"image": "cards/%s_%02d.png" % [suit, number],
			})
	return cards

func _marseille_manifest() -> Dictionary:
	return {
		"id": "deck_marseille",
		"name": "Tarot de Marseille",
		"version": "1.0",
		"author": "Modder",
		"type": "deck",
		"cards": _marseille_cards(),
		"back_image": "cards/back.png",
	}

## Joue la donne en cours jusqu'au bout par des coups légaux (les deux camps).
func _play_out(game) -> int:
	var moves := 0
	while not game.finished and moves < 400:
		var who: String = game.get_current_player()
		if who.is_empty():
			break
		var hand: Array = game.player_hand if who == "player" else game.ai_hand
		var legal: Array = RulesScript.legal_indices(hand, game.current_trick)
		if legal.is_empty():
			break
		if not game.play_move(str(hand[legal[0]]["id"])):
			break
		moves += 1
	return moves

# --- 1. Découverte ---------------------------------------------------------

func test_mod_loader() -> void:
	var loader = LoaderScript.new()
	var mods = loader.discover_mods()

	run_test("Mod loader: discovers dir", DirAccess.dir_exists_absolute(MODS_DIR))
	run_test("Mod loader: returns array", mods is Array)
	run_test("Mod loader: no error on fresh dir", not loader.has_error())

	# Un dossier de mod avec manifest.json est découvert (structure de la fiche).
	_write_manifest(DISC_DIR, {
		"id": "disc_test", "name": "Découverte", "version": "1.0.0", "type": "rules",
	})
	var found: Dictionary = {}
	for entry in loader.discover_mods():
		if str(entry["manifest"].get("id", "")) == "disc_test":
			found = entry
	run_test("Mod loader: finds manifest.json", not found.is_empty(), str(found))
	run_test("Mod loader: keeps manifest dir", str(found.get("dir", "")).begins_with(DISC_DIR))
	run_test("Mod loader: reads fields", str(found.get("manifest", {}).get("name", "")) == "Découverte")

	# Un manifeste seul (.json) à la racine de user://mods/ est aussi accepté.
	var flat := MODS_DIR.path_join("_flat_0019.json")
	var file := FileAccess.open(flat, FileAccess.WRITE)
	file.store_string(JSON.stringify({"id": "flat_test", "name": "Plat", "version": "1.0", "type": "theme"}))
	file.close()
	var flat_found := false
	for entry in loader.discover_mods():
		if str(entry["manifest"].get("id", "")) == "flat_test":
			flat_found = true
	run_test("Mod loader: finds flat .json", flat_found)
	DirAccess.remove_absolute(flat)

# --- 2. Paquet personnalisé ------------------------------------------------

func test_custom_deck_mod() -> void:
	var loader = LoaderScript.new()
	var mod = loader.load_mod(_marseille_manifest())

	run_test("Deck mod: loads", mod != null, loader.last_error)
	run_test("Deck mod: 78 cards", mod.get_card_count() == 78)
	run_test("Deck mod: major arcana 22", mod.count_major_arcana() == 22)
	run_test("Deck mod: minor arcana 56", mod.count_minor_arcana() == 56)
	run_test("Deck mod: suits complete", mod.has_complete_suits())
	run_test("Deck mod: type and id", mod.get_type() == "deck" and mod.get_id() == "deck_marseille")

	var cards: Array = mod.get_cards()
	var mat: Dictionary = cards[0]
	var twenty_one: Dictionary = cards[21]
	run_test("Deck mod: Le Mat is the excuse", mat["suit"] == "excuse" and int(mat["rank"]) == 0)
	run_test("Deck mod: 21 is a trump", twenty_one["suit"] == "trump" and int(twenty_one["rank"]) == 21)
	run_test("Deck mod: majors score 9", int(mat["points"]) == 9 and int(twenty_one["points"]) == 9)
	run_test("Deck mod: minor court points", int(cards[22 + 13]["points"]) == 9)

	# Utilisation en jeu : la donne part du paquet du mod.
	var game = GameScript.new()
	run_test("Custom deck: game accepts mod", game.set_custom_deck(mod))
	game.start_game_with_seed("B", 7)
	run_test("Custom deck: game deck size 78", game.get_deck_size() == 78)
	run_test("Custom deck: hands 18/18", game.player_hand.size() == 18 and game.ai_hand.size() == 18)
	run_test("Custom deck: talon 42", game.draw_pile.size() == 42)

	var ids := {}
	for card in mod.get_cards():
		str(card["id"])
		ids[str(card["id"])] = true
	var all_from_mod := true
	for card in game.active_deck:
		if not ids.has(str(card["id"])):
			all_from_mod = false
	run_test("Custom deck: dealt from mod", all_from_mod)

	var moves := _play_out(game)
	var summary: Dictionary = game.summary()
	run_test("Custom deck: hand completes", game.finished and moves > 0)
	run_test("Custom deck: score conserved", bool(summary["score_conserved"]))

	run_test("Custom deck: refuses empty mod", not game.set_custom_deck(null))
	game.clear_custom_deck()
	run_test("Custom deck: cleared", game.custom_deck_cards.is_empty())

# --- 3. Variante de règles -------------------------------------------------

func _rules_3_players() -> Dictionary:
	return {
		"id": "rules_3players",
		"name": "Tarot à 3 joueurs",
		"version": "1.0",
		"type": "rules",
		"player_count": 3,
		"hand_size": 24,
		"talon_size": 6,
		"declarations": ["garde", "garde_sans", "garde_contre"],
		"scoring": {
			"base": 25,
			"petit_au_bout": 10,
			"poignee_simple": 20,
			"poignee_double": 30,
			"poignee_triple": 40,
			"chelem": 400,
		},
		"excuse_rule": "traditional",
		"dog_visible": false,
	}

func test_rule_variant_mod() -> void:
	var loader = LoaderScript.new()
	var mod = loader.load_mod(_rules_3_players())

	run_test("Rules mod: loads", mod != null, loader.last_error)
	run_test("Rules mod: 3 players", mod.get_player_count() == 3)
	run_test("Rules mod: hand size 24", mod.get_hand_size() == 24)
	run_test("Rules mod: talon size 6", mod.get_talon_size() == 6)
	run_test("Rules mod: scoring accessible", mod.get_scoring()["base"] == 25)
	run_test("Rules mod: declarations", mod.get_declarations().size() == 3)
	run_test("Rules mod: excuse rule", mod.get_excuse_rule() == "traditional" and not mod.is_dog_visible())
	run_test("Rules mod: not a duel", not mod.fits_duel())

	var game = GameScript.new()
	run_test("Rules mod: applied to game", game.apply_rule_variant(mod))
	run_test("Rules mod: declared players exposed", game.get_variant_player_count() == 3)
	run_test("Rules mod: engine keeps 2 seats", game.get_player_count() == 2)
	run_test("Rules mod: game keeps the variant", game.get_rule_variant() == mod)
	game.start_game_with_seed("B", 3)
	run_test("Rules mod: 3p variant leaves the duel deal", game.player_hand.size() == 18 and game.draw_pile.size() == 42)

	# Une variante à deux joueurs, elle, change la donne : c'est un vrai effet.
	var duel = loader.load_mod({
		"id": "rules_duel_24",
		"name": "Duel, main de 24",
		"version": "1.0",
		"type": "rules",
		"player_count": 2,
		"hand_size": 24,
		"talon_size": 30,
		"scoring": {"base": 25},
	})
	run_test("Rules mod: duel variant loads", duel != null and duel.fits_duel())
	game.apply_rule_variant(duel)
	game.start_game_with_seed("B", 4)
	run_test("Rules mod: duel hand 24", game.player_hand.size() == 24 and game.ai_hand.size() == 24)
	run_test("Rules mod: duel talon 30", game.draw_pile.size() == 30)
	run_test("Rules mod: duel deal keeps 78", game.get_deck_size() == 78)
	var moves := _play_out(game)
	run_test("Rules mod: duel completes", game.finished and moves > 0)
	run_test("Rules mod: refuses null", not game.apply_rule_variant(null))

# --- 4. IA scriptée --------------------------------------------------------

func test_scriptable_ai_mod() -> void:
	var loader = LoaderScript.new()
	var mod = loader.load_mod({
		"id": "ai_prudente",
		"name": "IA Prudente",
		"version": "1.0",
		"type": "ai",
		"script": AI_SOURCE,
	})

	run_test("AI mod: loads", mod != null, loader.last_error)
	run_test("AI mod: source kept", mod.script_source.contains("extends AIBase"))
	run_test("AI mod: marked safe", mod.is_safe())

	var ai = mod.instantiate_ai()
	run_test("AI mod: instantiates", ai != null, mod.last_error)
	run_test("AI mod: has choose_move", ai != null and ai.has_method("choose_move"))
	run_test("AI mod: name and version", ai != null and ai.get_name() == "Prudente" and ai.get_version() == "1.0")
	run_test("AI mod: extends AIBase", ai is RefCounted and ai.has_method("get_params"))
	run_test("AI mod: returns valid move", ai != null and (int(ai.choose_move({}, [1, 2, 3])) in [1, 2, 3]))

	# Le corps du script est bien le sien : l'atout le plus bas passe devant.
	var hand := [
		{"suit": "trump", "rank": 12, "id": "trump_12", "points": 1},
		{"suit": "trump", "rank": 3, "id": "trump_03", "points": 1},
		{"suit": "coupes", "rank": 5, "id": "coupes_05", "points": 1},
	]
	run_test("AI mod: plays lowest trump", int(ai.choose_move({"hand": hand}, [0, 1, 2])) == 1)
	run_test("AI mod: falls back to first legal", int(ai.choose_move({"hand": hand}, [0, 2])) == 0)

	# Sur une vraie main et de vrais coups légaux.
	var game = GameScript.new()
	game.start_game_with_seed("B", 11)
	var legal := RulesScript.legal_indices(game.ai_hand, [])
	var choice := int(ai.choose_move({"hand": game.ai_hand}, legal))
	run_test("AI mod: real legal move", legal.has(choice))

	# Un script qui ne descend pas d'AIBase n'a pas la méthode attendue.
	var broken = loader.load_mod({"id": "ai_broken", "name": "Cassée", "version": "1.0", "type": "ai", "script": "extends RefCounted\n\nfunc get_name() -> String:\n\treturn \"x\"\n"})
	run_test("AI mod: without choose_move refused", broken != null and broken.instantiate_ai() == null)
	run_test("AI mod: refusal explained", broken != null and broken.last_error.contains("choose_move"))

# --- 5. Thème --------------------------------------------------------------

func _theme_manifest() -> Dictionary:
	return {
		"id": "theme_halloween",
		"name": "Halloween",
		"version": "1.0",
		"type": "theme",
		"assets": {
			"card_back": "user://mods/theme_halloween/back.png",
			"table_felt": "user://mods/theme_halloween/felt.png",
			"card_frames": "user://mods/theme_halloween/frames/",
			"particles": "user://mods/theme_halloween/particles/",
		},
		"colors": {
			"background": "#1a0a0a",
			"panel": "#2d1010",
			"accent": "#ff6600",
			"text": "#ffddaa",
		},
		"sounds": {
			"draw": "user://mods/theme_halloween/sfx/draw.ogg",
			"play": "user://mods/theme_halloween/sfx/play.ogg",
			"win": "user://mods/theme_halloween/sfx/win.ogg",
		},
		"font": "user://mods/theme_halloween/fonts/creepy.otf",
	}

func test_theme_mod() -> void:
	var loader = LoaderScript.new()
	var mod = loader.load_mod(_theme_manifest())

	run_test("Theme mod: loads", mod != null, loader.last_error)
	run_test("Theme mod: 4 colors", mod.get_colors().size() == 4)
	run_test("Theme mod: colors", mod.get_colors()["accent"] == Color("#ff6600"))
	run_test("Theme mod: assets", mod.get_assets().has("card_back"))
	run_test("Theme mod: sounds", mod.get_sounds().has("draw"))
	run_test("Theme mod: font", mod.get_font().ends_with("creepy.otf"))

	var applied := ThemeManagerScript.apply_theme(mod)
	run_test("Theme mod: applied globally", applied and ThemeManagerScript.get_current_theme() == "theme_halloween")
	run_test("Theme mod: global palette", ThemeManagerScript.get_color("accent") == Color("#ff6600"))
	run_test("Theme mod: global asset", ThemeManagerScript.get_asset("card_back").ends_with("back.png"))
	run_test("Theme mod: global sound", ThemeManagerScript.get_sound("draw").ends_with("draw.ogg"))
	run_test("Theme mod: global font", ThemeManagerScript.get_font().ends_with("creepy.otf"))

	ThemeManagerScript.reset()
	run_test("Theme mod: reset", ThemeManagerScript.get_current_theme() == "default" and ThemeManagerScript.get_colors().is_empty())

	# Une couleur invalide est écartée sans faire tomber le chargement.
	var partial = loader.load_mod({
		"id": "theme_partial", "name": "Partiel", "version": "1.0", "type": "theme",
		"colors": {"ok": "#112233", "bad": "pas-une-couleur"},
	})
	run_test("Theme mod: invalid color skipped", partial != null and partial.get_colors().size() == 1)
	run_test("Theme mod: right color kept", partial.get_colors().has("ok"))

	# Un mod non-thème ne s'applique pas.
	var rules = loader.load_mod(_rules_3_players())
	run_test("Theme mod: refuses other types", not ThemeManagerScript.apply_theme(rules))

# --- 6. Dépendances --------------------------------------------------------

func test_mod_dependencies() -> void:
	var loader = LoaderScript.new()
	loader.register_mod({"id": "base_deck", "name": "Base Deck", "version": "1.0", "type": "deck", "cards": []})
	loader.register_mod({"id": "halloween_skin", "name": "Halloween Skin", "version": "1.0", "type": "theme", "depends": ["base_deck"]})
	loader.register_mod({"id": "ai_pack", "name": "AI Pack", "version": "1.0", "type": "ai", "depends": []})

	var order = loader.resolve_load_order(["halloween_skin", "ai_pack", "base_deck"])
	run_test("Dep resolution: 3 mods ordered", order.size() == 3)
	run_test("Dep resolution: base_deck first", order[0] == "base_deck")
	run_test("Dep resolution: halloween_skin after base", order.find("halloween_skin") > order.find("base_deck"))
	run_test("Dep resolution: ai_pack independent", order.find("ai_pack") >= 0)
	run_test("Dep resolution: no error", not loader.has_error())

	loader.register_mod({"id": "broken", "name": "Broken", "version": "1.0", "type": "deck", "depends": ["nonexistent"]})
	var broken_order = loader.resolve_load_order(["broken"])
	run_test("Missing dep: refused", broken_order.is_empty())
	run_test("Missing dep: explained", loader.last_error.contains("nonexistent"))

	loader.register_mod({"id": "cycle_a", "name": "A", "version": "1.0", "type": "deck", "depends": ["cycle_b"]})
	loader.register_mod({"id": "cycle_b", "name": "B", "version": "1.0", "type": "deck", "depends": ["cycle_a"]})
	var cycle_order = loader.resolve_load_order(["cycle_a"])
	run_test("Dependency cycle: refused", cycle_order.is_empty())
	run_test("Dependency cycle: explained", loader.last_error.contains("circulaire"))

	run_test("Dep resolution: unknown id refused", loader.resolve_load_order(["absent"]).is_empty())

# --- 7. Sandbox ------------------------------------------------------------

func test_mod_sandboxing() -> void:
	var loader = LoaderScript.new()
	var malicious := {
		"id": "malicious", "name": "Bad", "version": "1.0", "type": "ai", "script": MALICIOUS_SOURCE,
	}
	var blocked := loader.load_mod(malicious) == null

	run_test("Sandbox: blocks file access", blocked, loader.last_error)
	run_test("Sandbox: no mod object", loader.load_mod(malicious) == null)
	run_test("Sandbox: error names the sandbox", loader.last_error.begins_with("sandbox"))

	var verdict := SandboxScript.scan(MALICIOUS_SOURCE)
	run_test("Sandbox: scan reports unsafe", not bool(verdict["safe"]))
	run_test("Sandbox: scan gives a reason", str(verdict["reason"]).contains("FileAccess"))
	run_test("Sandbox: OS access refused", not bool(SandboxScript.scan("extends AIBase\nfunc get_name() -> String:\n\treturn OS.get_name()\n")["safe"]))
	run_test("Sandbox: path escape refused", not bool(SandboxScript.scan("extends AIBase\nvar p := \"user://../secret\"\n")["safe"]))
	run_test("Sandbox: preload refused", not bool(SandboxScript.scan("extends AIBase\nvar s = preload(\"res://scripts/core/tarot_game.gd\")\n")["safe"]))
	run_test("Sandbox: clean script accepted", bool(SandboxScript.scan(AI_SOURCE)["safe"]))
	run_test("Sandbox: extends normalized", SandboxScript.prepare(AI_SOURCE).contains("extends \"res://scripts/ai/ai_base.gd\""))

# --- 8. Versions -----------------------------------------------------------

func test_mod_versioning() -> void:
	var loader = LoaderScript.new()
	loader.register_mod({"id": "test", "name": "Test", "version": "1.0.0", "type": "deck", "cards": []})
	loader.register_mod({"id": "test", "name": "Test", "version": "1.1.0", "type": "deck", "cards": []})
	loader.register_mod({"id": "test", "name": "Test", "version": "2.0.0-beta", "type": "deck", "cards": []})

	run_test("Versioning: latest 2.0.0-beta", loader.get_latest_version("test") == "2.0.0-beta")
	run_test("Versioning: compatible range", loader.find_compatible("test", ">=1.0.0 <2.0.0") == "1.1.0")
	run_test("Versioning: prerelease excluded", loader.find_compatible("test", ">=1.1.0") == "1.1.0")
	run_test("Versioning: prerelease when named", loader.find_compatible("test", ">=2.0.0-beta") == "2.0.0-beta")
	run_test("Versioning: exact match", loader.find_compatible("test", "=1.0.0") == "1.0.0")
	run_test("Versioning: upper bound", loader.find_compatible("test", "<1.1.0") == "1.0.0")
	run_test("Versioning: no match", loader.find_compatible("test", ">=3.0.0").is_empty())
	run_test("Versioning: unknown id", loader.get_latest_version("absent").is_empty())

	run_test("Versioning: duplicate version ignored", loader.register_mod({"id": "test", "name": "Test", "version": "1.1.0", "type": "deck"}))
	run_test("Versioning: no duplicate stored", (loader.registered_mods["test"] as Array).size() == 3)
	run_test("Versioning: bad semver refused", not loader.register_mod({"id": "bad", "name": "Bad", "version": "v1", "type": "deck"}))

	run_test("Semver: 1.10.0 after 1.9.0", SemverScript.compare("1.10.0", "1.9.0") > 0)
	run_test("Semver: release after prerelease", SemverScript.compare("2.0.0", "2.0.0-beta") > 0)
	run_test("Semver: prerelease numeric order", SemverScript.compare("1.0.0-beta.2", "1.0.0-beta.10") < 0)
	run_test("Semver: short version accepted", SemverScript.is_valid("1.0") and SemverScript.compare("1.0", "1.0.0") == 0)

	var short_loader = LoaderScript.new()
	short_loader.register_mod({"id": "cou", "name": "Court", "version": "1.9.0", "type": "deck"})
	short_loader.register_mod({"id": "cou", "name": "Court", "version": "1.10.0", "type": "deck"})
	run_test("Versioning: 1.10 latest over 1.9", short_loader.get_latest_version("cou") == "1.10.0")

# --- 9. Export partageable -------------------------------------------------

func test_mod_sharing_export() -> void:
	var mod_dir := TEST_DIR.path_join("export_test")
	DirAccess.make_dir_recursive_absolute(mod_dir.path_join("cards"))
	var png := PackedByteArray([137, 80, 78, 71, 13, 10, 26, 10, 0, 0, 0, 13])
	var asset := FileAccess.open(mod_dir.path_join("cards/card.png"), FileAccess.WRITE)
	asset.store_buffer(png)
	asset.close()

	var loader = LoaderScript.new()
	var mod = loader.load_mod({
		"id": "export_test",
		"name": "Export Test",
		"version": "1.0",
		"type": "deck",
		"cards": [{"id": 0, "name": "Test", "arcana": "major", "number": 0, "image": "cards/card.png"}],
	}, mod_dir)
	run_test("Export: mod loaded", mod != null, loader.last_error)

	var success: bool = loader.export_mod(mod, EXPORT_ZIP)
	run_test("Export: creates zip", success, loader.last_error)
	run_test("Export: zip exists", FileAccess.file_exists(EXPORT_ZIP))

	var zip := ZIPReader.new()
	var opened := zip.open(EXPORT_ZIP)
	run_test("Export: readable archive", opened == OK, error_string(opened))
	run_test("Export: has manifest.json", zip.file_exists("manifest.json"))
	run_test("Export: has assets", zip.file_exists("cards/card.png"))
	run_test("Export: asset bytes intact", zip.read_file("cards/card.png") == png)
	var manifest_data = JSON.parse_string(zip.read_file("manifest.json").get_string_from_utf8())
	run_test("Export: manifest valid", manifest_data is Dictionary)
	run_test("Export: manifest keeps id", manifest_data is Dictionary and str(manifest_data.get("id", "")) == "export_test")
	run_test("Export: manifest keeps cards", manifest_data is Dictionary and (manifest_data.get("cards", []) as Array).size() == 1)
	zip.close()

	run_test("Export: refuses null mod", not loader.export_mod(null, EXPORT_ZIP))

# --- Programme -------------------------------------------------------------

func _initialize() -> void:
	print("=== Modding API Tests ===")
	erase_test_dirs()
	test_mod_loader()
	test_custom_deck_mod()
	test_rule_variant_mod()
	test_scriptable_ai_mod()
	test_theme_mod()
	test_mod_dependencies()
	test_mod_sandboxing()
	test_mod_versioning()
	test_mod_sharing_export()
	ThemeManagerScript.reset()
	erase_test_dirs()
	print("=== Results: %d passed, %d failed ===" % [passed, failed])
	quit(failed)

func erase_test_dirs() -> void:
	_erase_dir(DISC_DIR)
	_erase_dir(TEST_DIR)
	if FileAccess.file_exists(EXPORT_ZIP):
		DirAccess.remove_absolute(EXPORT_ZIP)

func _main() -> void:
	_initialize()
