class_name ProfileManager
extends RefCounted

## Profil joueur (mission 0020) : premier lancement, création, statistiques.
##
## SaveManager (mission 0017) sait déjà écrire, lire et migrer le profil
## (v1 → v2). Ce manager-ci est la façade « joueur » demandée par la fiche :
## il répond à la question du premier lancement, crée le profil avec ses
## valeurs par défaut et tient les statistiques. Aucun chemin absolu : tout
## passe par SaveManager, donc par user://saves/.

const SaveManagerScript = preload("res://scripts/tools/save_manager.gd")

const SAVE_DIR := "user://saves/"
const DEFAULT_PLAYER_NAME := "Joueur"
const DEFAULT_LANGUAGE := "fr"

const DEFAULT_PREFERENCES := {
	"ai_difficulty": "normal",
	"animations_enabled": true,
	"sound_volume": 0.8,
	"music_volume": 0.6,
	"language": "fr",
	"reduced_motion": false,
	"card_back": "classic",
}

const DEFAULT_STATS := {
	"games_played": 0,
	"games_won": 0,
	"games_lost": 0,
	"total_score": 0,
	"best_score": 0,
	"chelems": 0,
	"petit_au_bout": 0,
}

const DEFAULT_UNLOCKS := {
	"card_backs": ["classic"],
	"table_felts": ["green"],
}

var save_manager


func _init(directory: String = SAVE_DIR) -> void:
	save_manager = SaveManagerScript.new(directory)


## Chemin du profil : c'est SaveManager qui décide du dossier (base_dir).
func _profile_path() -> String:
	return save_manager.base_dir + SaveManagerScript.PROFILE_FILE


## Vrai tant qu'aucun profil n'existe : c'est le premier lancement.
func is_first_run() -> bool:
	return not FileAccess.file_exists(_profile_path())


## Crée (ou écrase) le profil avec les valeurs par défaut et le relit.
func create_profile(player_name: String = DEFAULT_PLAYER_NAME, language: String = DEFAULT_LANGUAGE) -> Dictionary:
	var profile := {
		"version": SaveManagerScript.PROFILE_VERSION,
		"player_name": player_name,
		"created": int(Time.get_unix_time_from_system()),
		"stats": DEFAULT_STATS.duplicate(true),
		"preferences": DEFAULT_PREFERENCES.duplicate(true),
		"unlocks": DEFAULT_UNLOCKS.duplicate(true),
	}
	profile["preferences"]["language"] = language
	if not save_manager.save_profile(profile):
		return {}
	return load_profile()


## Profil relu, ou null s'il n'existe pas (ou vient d'une version future).
func load_profile():
	return save_manager.load_profile()


## Enregistre une donne terminée dans les statistiques du profil.
## Retourne false si aucun profil n'est lisible.
func update_stats(won: bool, score: int) -> bool:
	var profile = load_profile()
	if profile == null:
		return false
	var stats: Dictionary = profile["stats"]
	stats["games_played"] = int(stats["games_played"]) + 1
	stats["games_won" if won else "games_lost"] = int(stats["games_won" if won else "games_lost"]) + 1
	stats["total_score"] = int(stats["total_score"]) + score
	if score > int(stats["best_score"]):
		stats["best_score"] = score
	return save_manager.save_profile(profile)


func get_stats() -> Dictionary:
	var profile = load_profile()
	return profile["stats"] if profile != null else DEFAULT_STATS.duplicate(true)


func get_preferences() -> Dictionary:
	var profile = load_profile()
	return profile["preferences"] if profile != null else DEFAULT_PREFERENCES.duplicate(true)
