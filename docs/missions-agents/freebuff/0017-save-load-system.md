# Mission 0017 — Système sauvegarde/chargement (progression, replays)
PREUVE: test -f tests/save_load_test.gd && godot --headless --path . --script res://tests/save_load_test.gd
MÉTHODE: docs/missions-agents/freebuff/0000-methode.md
DUREE: 1.0
TYPE: feature

## Objectif
Valider la persistance : sauvegarde partie en cours, profil joueur, historique/replays, paramètres, cloud-ready (JSON portable).

## Contenu du fichier `tests/save_load_test.gd`

```gdscript
extends SceneTree

var passed = 0
var failed = 0
var save_dir = "user://saves/test/"

func _init():
    pass

func run_test(name: String, condition: bool, msg: String = "") -> void:
    if condition:
        print("[PASS] %s" % name)
        passed += 1
    else:
        printerr("[FAIL] %s%s" % [name, " - " + msg if msg else ""])
        failed += 1

func cleanup() -> void:
    var dir = DirAccess.open(save_dir)
    if dir:
        dir.list_dir_begin()
        var file = dir.get_next()
        while file != "":
            if not dir.current_is_dir():
                dir.remove(file)
            file = dir.get_next()
        dir.list_dir_end()

func test_save_game_in_progress() -> void:
    cleanup()
    
    var game = TarotGame.new()
    game.setup_mode_b()
    game.ai_difficulty = "hard"
    game.set_seed(20261203)
    game.new_hand()
    
    # Jouer 5 plis
    for _ in 5:
        if not game.is_game_over():
            game.play_ai_turn()
    
    var save_data = game.save_game()
    run_test("Save game: returns data", save_data != null)
    
    # Sauvegarder sur disque
    var file = FileAccess.open("%ssave_game.json" % save_dir, FileAccess.WRITE)
    run_test("Save game: file write", file != null)
    if file:
        file.store_string(JSON.stringify(save_data, "  "))
        file.close()
    
    # Charger nouvelle instance
    var game2 = TarotGame.new()
    var loaded = FileAccess.get_file_as_string("%ssave_game.json" % save_dir)
    var data = JSON.parse_string(loaded).result
    game2.load_game(data)
    
    run_test("Load game: seed match", game2.get_seed() == game.get_seed())
    run_test("Load game: trick match", game2.get_current_trick() == game.get_current_trick())
    run_test("Load game: scores match", game2.get_scores() == game.get_scores())
    run_test("Load game: hands match", game2.get_player_hands() == game.get_player_hands())
    run_test("Load game: AI memory match", game2.get_ai_memory() == game.get_ai_memory())
    run_test("Load game: difficulty match", game2.ai_difficulty == game.ai_difficulty)
    run_test("Load game: mode match", game2.get_mode() == game.get_mode())

func test_save_profile() -> void:
    cleanup()
    
    var profile = {
        "version": 2,
        "player_name": "TestJoueur",
        "created": Time.get_unix_time_from_datetime(Time.get_datetime_now()),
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
    
    var save_mgr = SaveManager.new()
    save_mgr.save_profile(profile)
    
    var loaded = save_mgr.load_profile()
    run_test("Profile: loads", loaded != null)
    run_test("Profile: name match", loaded["player_name"] == "TestJoueur")
    run_test("Profile: stats match", loaded["stats"]["games_played"] == 42)
    run_test("Profile: prefs match", loaded["preferences"]["language"] == "fr")
    run_test("Profile: unlocks match", loaded["unlocks"]["card_backs"].size() == 3)
    run_test("Profile: version migrate", loaded["version"] == 2)

func test_profile_migration_v1_to_v2() -> void:
    # Migration v1 (sans version) → v2
    var old_profile = {
        "player_name": "OldPlayer",
        "games_won": 10,
        "games_lost": 5,
        "preferences": {
            "difficulty": "normal",
            "volume": 0.5,
        },
    }
    
    var save_mgr = SaveManager.new()
    save_mgr.save_profile(old_profile)
    var migrated = save_mgr.load_profile()
    
    run_test("Migration: version added", migrated["version"] == 2)
    run_test("Migration: stats converted", migrated["stats"]["games_won"] == 10)
    run_test("Migration: prefs mapped", migrated["preferences"]["ai_difficulty"] == "normal")
    run_test("Migration: defaults for new fields", migrated["preferences"]["language"] == "en")

func test_replay_save_load() -> void:
    cleanup()
    
    var game = TarotGame.new()
    game.setup_mode_b()
    game.set_seed(999)
    game.new_hand()
    
    var replay = []
    while not game.is_game_over():
        var move = game.ai_choose_move()
        replay.append({
            "trick": game.get_current_trick(),
            "player": game.get_current_player(),
            "card": move,
            "timestamp": Time.get_unix_time_from_datetime(Time.get_datetime_now()),
        })
        game.play_ai_turn()
    
    var replay_data = {
        "version": 1,
        "seed": game.get_seed(),
        "mode": "B",
        "difficulty": "hard",
        "date": Time.get_datetime_dict_from_unix_time(Time.get_unix_time_from_datetime(Time.get_datetime_now())),
        "duration_seconds": 45,
        "final_scores": game.get_scores(),
        "winner": game.get_winner(),
        "moves": replay,
    }
    
    var save_mgr = SaveManager.new()
    save_mgr.save_replay(replay_data, "replay_999.json")
    
    var loaded = save_mgr.load_replay("replay_999.json")
    run_test("Replay: loads", loaded != null)
    run_test("Replay: seed match", loaded["seed"] == 999)
    run_test("Replay: moves count", loaded["moves"].size() == replay.size())
    run_test("Replay: final scores", loaded["final_scores"] == game.get_scores())
    
    # Rejouer le replay
    var game2 = TarotGame.new()
    game2.setup_mode_b()
    game2.set_seed(999)
    game2.new_hand()
    
    for move in loaded["moves"]:
        var chosen = game2.ai_choose_move()
        run_test("Replay verification: move %d" % move["trick"], chosen == move["card"])
        game2.play_ai_turn()
    
    run_test("Replay verification: final state", game2.compute_state_checksum() == game.compute_state_checksum())

func test_settings_persistence() -> void:
    cleanup()
    
    var settings = {
        "video": {"fullscreen": true, "resolution": "1920x1080", "vsync": true},
        "audio": {"master": 1.0, "sfx": 0.8, "music": 0.6, "mute": false},
        "gameplay": {"auto_sort_hand": true, "show_hints": true, "confirm_discard": false},
        "accessibility": {"reduced_motion": false, "high_contrast": false, "font_scale": 1.0},
    }
    
    var save_mgr = SaveManager.new()
    save_mgr.save_settings(settings)
    var loaded = save_mgr.load_settings()
    
    run_test("Settings: video", loaded["video"]["fullscreen"] == true)
    run_test("Settings: audio", loaded["audio"]["sfx"] == 0.8)
    run_test("Settings: gameplay", loaded["gameplay"]["auto_sort_hand"] == true)
    run_test("Settings: a11y", loaded["accessibility"]["font_scale"] == 1.0)

func test_corrupted_save_handling() -> void:
    cleanup()
    
    var save_mgr = SaveManager.new()
    
    # Fichier corrompu (JSON invalide)
    var file = FileAccess.open("%scorrupt.json" % save_dir, FileAccess.WRITE)
    file.store_string("{ invalid json }")
    file.close()
    
    var result = save_mgr.load_game("%scorrupt.json" % save_dir)
    run_test("Corrupted JSON: returns null", result == null)
    
    # Fichier manquant
    result = save_mgr.load_game("%snonexistent.json" % save_dir)
    run_test("Missing file: returns null", result == null)
    
    # Version future (v3) -> fallback gracieux
    var future_save = {"version": 3, "data": "future"}
    file = FileAccess.open("%sfuture.json" % save_dir, FileAccess.WRITE)
    file.store_string(JSON.stringify(future_save))
    file.close()
    
    result = save_mgr.load_game("%sfuture.json" % save_dir)
    run_test("Future version: handled gracefully", result == null or result["version"] == 3)

func test_save_slot_management() -> void:
    cleanup()
    
    var save_mgr = SaveManager.new()
    
    # 3 slots de sauvegarde rapide
    for slot in 3:
        var game = TarotGame.new()
        game.setup_mode_b()
        game.set_seed(100 + slot)
        game.new_hand()
        for _ in 2:
            if not game.is_game_over():
                game.play_ai_turn()
        save_mgr.save_slot(slot, game.save_game())
    
    var slots = save_mgr.list_slots()
    run_test("Slots: 3 saved", slots.size() == 3)
    
    for slot in 3:
        var data = save_mgr.load_slot(slot)
        run_test("Slot %d: loads" % slot, data != null)
        run_test("Slot %d: seed %d" % [slot, 100 + slot], data["seed"] == 100 + slot)
    
    # Supprimer slot
    save_mgr.delete_slot(1)
    slots = save_mgr.list_slots()
    run_test("Delete slot: 2 remain", slots.size() == 2)

func test_cloud_sync_format() -> void:
    # Format portable pour sync cloud (JSON, pas de chemins absolus)
    var game = TarotGame.new()
    game.setup_mode_b()
    game.set_seed(555)
    game.new_hand()
    for _ in 3:
        if not game.is_game_over():
            game.play_ai_turn()
    
    var export = game.export_for_cloud()
    run_test("Cloud export: no absolute paths", not export.to_json().contains("/home/") and not export.to_json().contains("user://"))
    run_test("Cloud export: has seed", export.has("seed"))
    run_test("Cloud export: has moves", export.has("moves"))
    run_test("Cloud export: has timestamp", export.has("timestamp"))
    
    # Import depuis cloud
    var game2 = TarotGame.new()
    game2.import_from_cloud(export)
    run_test("Cloud import: seed match", game2.get_seed() == 555)

func _initialize() -> void:
    print("=== Save/Load System Tests ===")
    test_save_game_in_progress()
    test_save_profile()
    test_profile_migration_v1_to_v2()
    test_replay_save_load()
    test_settings_persistence()
    test_corrupted_save_handling()
    test_save_slot_management()
    test_cloud_sync_format()
    cleanup()
    print("=== Results: %d passed, %d failed ===" % [passed, failed])
    quit(failed)

func _main() -> void:
    _initialize()
```

## Classe `SaveManager` requise (`scripts/tools/save_manager.gd`)
```gdscript
class_name SaveManager
extends Resource

const SAVE_DIR = "user://saves/"
const PROFILE_FILE = "profile.json"
const SETTINGS_FILE = "settings.json"
const REPLAY_DIR = "replays/"
const SLOT_PREFIX = "slot_"

func _ready():
    DirAccess.make_dir_recursive_absolute(SAVE_DIR)
    DirAccess.make_dir_recursive_absolute("%s%s" % [SAVE_DIR, REPLAY_DIR])

func save_game(data: Dictionary, name: String = "autosave") -> void:
    var file = FileAccess.open("%s%s.json" % [SAVE_DIR, name], FileAccess.WRITE)
    file.store_string(JSON.stringify(data, "  "))
    file.close()

func load_game(name: String = "autosave") -> Dictionary:
    var path = "%s%s.json" % [SAVE_DIR, name]
    if not FileAccess.file_exists(path):
        return null
    var content = FileAccess.get_file_as_string(path)
    var result = JSON.parse_string(content)
    return result.result if result.error == OK else null

func save_profile(profile: Dictionary) -> void:
    profile["version"] = 2
    profile["last_save"] = Time.get_unix_time_from_datetime(Time.get_datetime_now())
    save_game(profile, PROFILE_FILE.replace(".json", ""))

func load_profile() -> Dictionary:
    var data = load_game(PROFILE_FILE.replace(".json", ""))
    if data and not data.has("version"):
        data = _migrate_v1_to_v2(data)
    return data

func _migrate_v1_to_v2(old: Dictionary) -> Dictionary:
    return {
        "version": 2,
        "player_name": old.get("player_name", "Joueur"),
        "created": Time.get_unix_time_from_datetime(Time.get_datetime_now()),
        "stats": {
            "games_played": old.get("games_won", 0) + old.get("games_lost", 0),
            "games_won": old.get("games_won", 0),
            "games_lost": old.get("games_lost", 0),
            "total_score": 0,
            "best_score": 0,
            "chelems": 0,
            "petit_au_bout": 0,
        },
        "preferences": {
            "ai_difficulty": old.get("preferences", {}).get("difficulty", "normal"),
            "animations_enabled": true,
            "sound_volume": old.get("preferences", {}).get("volume", 0.8),
            "music_volume": 0.6,
            "language": "en",
            "reduced_motion": false,
            "card_back": "classic",
        },
        "unlocks": {"card_backs": ["classic"], "table_felts": ["green"]},
    }

func save_replay(replay: Dictionary, name: String) -> void:
    save_game(replay, "%s%s" % [REPLAY_DIR, name.replace(".json", "")])

func load_replay(name: String) -> Dictionary:
    return load_game("%s%s" % [REPLAY_DIR, name.replace(".json", "")])

func save_settings(settings: Dictionary) -> void:
    save_game(settings, SETTINGS_FILE.replace(".json", ""))

func load_settings() -> Dictionary:
    var data = load_game(SETTINGS_FILE.replace(".json", ""))
    return data if data else _default_settings()

func _default_settings() -> Dictionary:
    return {
        "video": {"fullscreen": false, "resolution": "1920x1080", "vsync": true},
        "audio": {"master": 1.0, "sfx": 0.8, "music": 0.6, "mute": false},
        "gameplay": {"auto_sort_hand": true, "show_hints": true, "confirm_discard": false},
        "accessibility": {"reduced_motion": false, "high_contrast": false, "font_scale": 1.0},
    }

func save_slot(slot: int, data: Dictionary) -> void:
    save_game(data, "%s%d" % [SLOT_PREFIX, slot])

func load_slot(slot: int) -> Dictionary:
    return load_game("%s%d" % [SLOT_PREFIX, slot])

func delete_slot(slot: int) -> void:
    var path = "%s%s%d.json" % [SAVE_DIR, SLOT_PREFIX, slot]
    if FileAccess.file_exists(path):
        DirAccess.remove_absolute(path)

func list_slots() -> Array:
    var dir = DirAccess.open(SAVE_DIR)
    var slots = []
    if dir:
        dir.list_dir_begin()
        var file = dir.get_next()
        while file != "":
            if file.begins_with(SLOT_PREFIX) and file.ends_with(".json"):
                slots.append(file[6..-5].to_int())  # "slot_0.json" -> 0
            file = dir.get_next()
        dir.list_dir_end()
    slots.sort()
    return slots
```

## Validation
- Sauvegarde partie en cours : round-trip parfait (seed, trick, scores, mains, mémoire IA, difficulté, mode)
- Profil joueur : stats, préférences, unlocks, migration v1→v2
- Replays : sauvegarde + rechargement + vérification déterministe
- Paramètres : vidéo, audio, gameplay, accessibilité
- Gestion erreurs : JSON corrompu, fichier manquant, version future
- Slots : 3 slots rapide, listage, suppression
- Format cloud : JSON portable, import/export
- Dossier `user://saves/` créé automatiquement