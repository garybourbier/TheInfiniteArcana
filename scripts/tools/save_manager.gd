class_name SaveManager
extends Resource

## Persistance de la progression : partie en cours, profil joueur, replays,
## réglages et slots de sauvegarde rapide. Tout est du JSON lisible et portable
## (aucun chemin absolu, aucun format binaire) : un fichier peut être copié tel
## quel vers un autre poste ou un service de synchronisation.
##
## Un Resource n'a pas de _ready() : les dossiers sont créés à l'instanciation.
## `base_dir` se remplace pour isoler une suite de tests (user://saves/test/).

const SAVE_DIR := "user://saves/"
const PROFILE_FILE := "profile.json"
const SETTINGS_FILE := "settings.json"
const REPLAY_DIR := "replays/"
const SLOT_PREFIX := "slot_"

## Version courante du profil. Au-delà, le fichier vient d'une version plus
## récente du jeu : on refuse de le lire plutôt que de l'interpréter de travers.
const PROFILE_VERSION := 2
const MAX_LOADABLE_VERSION := 2

var base_dir: String = SAVE_DIR

func _init(directory: String = SAVE_DIR) -> void:
	base_dir = directory if directory.ends_with("/") else directory + "/"
	_ensure_dirs()

## Crée user://saves/ et user://saves/replays/ si besoin (idempotent).
func _ensure_dirs() -> void:
	DirAccess.make_dir_recursive_absolute(base_dir)
	DirAccess.make_dir_recursive_absolute(base_dir + REPLAY_DIR)

# --- fichiers -------------------------------------------------------------

## Un nom nu est rangé dans base_dir ; un chemin user://, res:// ou absolu est
## utilisé tel quel. L'extension .json est ajoutée si elle manque.
func _file_path(name: String) -> String:
	var is_absolute := name.begins_with("user://") or name.begins_with("res://") or name.begins_with("/")
	var file_name := name if name.ends_with(".json") else name + ".json"
	if is_absolute:
		return file_name
	return base_dir + file_name

func _bare(name: String) -> String:
	return name.trim_suffix(".json")

func save_game(data: Dictionary, name: String = "autosave") -> bool:
	var path := _file_path(name)
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_warning("SaveManager : écriture impossible (%s)" % path)
		return false
	file.store_string(JSON.stringify(data, "  "))
	file.close()
	return true

## Rend le dictionnaire relu, ou null si le fichier manque, n'est pas du JSON
## valide, n'est pas un objet, ou vient d'une version plus récente.
func load_game(name: String = "autosave"):
	var path := _file_path(name)
	if not FileAccess.file_exists(path):
		return null
	var content := FileAccess.get_file_as_string(path)
	var json := JSON.new()
	if json.parse(content) != OK:
		return null
	var data = json.data
	if not data is Dictionary:
		return null
	if data.has("version") and int(data["version"]) > MAX_LOADABLE_VERSION:
		return null
	return data

# --- profil joueur --------------------------------------------------------

func save_profile(profile: Dictionary) -> bool:
	var data := profile.duplicate(true)
	if not data.has("version") or int(data["version"]) < PROFILE_VERSION:
		data = _migrate_v1_to_v2(data)
	data["version"] = PROFILE_VERSION
	data["last_save"] = Time.get_unix_time_from_system()
	return save_game(data, _bare(PROFILE_FILE))

func load_profile():
	var data = load_game(_bare(PROFILE_FILE))
	if data == null:
		return null
	if not data.has("version") or int(data["version"]) < PROFILE_VERSION:
		data = _migrate_v1_to_v2(data)
	return data

## v1 : nom, games_won/games_lost à la racine, preferences.difficulty/volume.
## v2 : stats imbriquées, préférences complètes, déblocages, version explicite.
func _migrate_v1_to_v2(old: Dictionary) -> Dictionary:
	var prefs: Dictionary = old.get("preferences", {})
	var stats: Dictionary = old.get("stats", {})
	var games_won := int(stats.get("games_won", old.get("games_won", 0)))
	var games_lost := int(stats.get("games_lost", old.get("games_lost", 0)))
	return {
		"version": PROFILE_VERSION,
		"player_name": str(old.get("player_name", "Joueur")),
		"created": int(old.get("created", Time.get_unix_time_from_system())),
		"stats": {
			"games_played": int(stats.get("games_played", games_won + games_lost)),
			"games_won": games_won,
			"games_lost": games_lost,
			"total_score": int(stats.get("total_score", 0)),
			"best_score": int(stats.get("best_score", 0)),
			"chelems": int(stats.get("chelems", 0)),
			"petit_au_bout": int(stats.get("petit_au_bout", 0)),
		},
		"preferences": {
			"ai_difficulty": str(prefs.get("ai_difficulty", prefs.get("difficulty", "normal"))),
			"animations_enabled": bool(prefs.get("animations_enabled", true)),
			"sound_volume": float(prefs.get("sound_volume", prefs.get("volume", 0.8))),
			"music_volume": float(prefs.get("music_volume", 0.6)),
			"language": str(prefs.get("language", "en")),
			"reduced_motion": bool(prefs.get("reduced_motion", false)),
			"card_back": str(prefs.get("card_back", "classic")),
		},
		"unlocks": old.get("unlocks", {"card_backs": ["classic"], "table_felts": ["green"]}),
	}

# --- replays --------------------------------------------------------------

func save_replay(replay: Dictionary, name: String) -> bool:
	return save_game(replay, REPLAY_DIR + _bare(name))

func load_replay(name: String):
	return load_game(REPLAY_DIR + _bare(name))

# --- réglages -------------------------------------------------------------

func save_settings(settings: Dictionary) -> bool:
	return save_game(settings, _bare(SETTINGS_FILE))

## Les valeurs absentes retombent sur les réglages par défaut (une version
## antérieure n'a pas forcément toutes les clés d'accessibilité).
func load_settings() -> Dictionary:
	var data = load_game(_bare(SETTINGS_FILE))
	if data == null:
		return _default_settings()
	_merge_defaults(data, _default_settings())
	return data

func _merge_defaults(data: Dictionary, defaults: Dictionary) -> void:
	for key in defaults.keys():
		if not data.has(key):
			data[key] = _copy(defaults[key])
		elif data[key] is Dictionary and defaults[key] is Dictionary:
			_merge_defaults(data[key], defaults[key])

func _copy(value):
	return value.duplicate(true) if (value is Dictionary or value is Array) else value

func _default_settings() -> Dictionary:
	return {
		"video": {"fullscreen": false, "resolution": "1920x1080", "vsync": true},
		"audio": {"master": 1.0, "sfx": 0.8, "music": 0.6, "mute": false},
		"gameplay": {"auto_sort_hand": true, "show_hints": true, "confirm_discard": false},
		"accessibility": {"reduced_motion": false, "high_contrast": false, "font_scale": 1.0},
	}

# --- slots de sauvegarde rapide ------------------------------------------

func save_slot(slot: int, data: Dictionary) -> bool:
	return save_game(data, "%s%d" % [SLOT_PREFIX, slot])

func load_slot(slot: int):
	return load_game("%s%d" % [SLOT_PREFIX, slot])

func delete_slot(slot: int) -> bool:
	var path := _file_path("%s%d" % [SLOT_PREFIX, slot])
	if not FileAccess.file_exists(path):
		return false
	DirAccess.remove_absolute(path)
	return true

## Numéros de slots présents, triés. Les fichiers d'un autre type (autosave,
## profil, réglages) sont ignorés.
func list_slots() -> Array[int]:
	var slots: Array[int] = []
	var dir := DirAccess.open(base_dir)
	if dir == null:
		return slots
	dir.list_dir_begin()
	var file := dir.get_next()
	while file != "":
		if not dir.current_is_dir() and file.begins_with(SLOT_PREFIX) and file.ends_with(".json"):
			slots.append(_bare(file.trim_prefix(SLOT_PREFIX)).to_int())
		file = dir.get_next()
	dir.list_dir_end()
	slots.sort()
	return slots
