class_name ReplayManager
extends RefCounted

## Replay (mission 0020) : enregistrement des coups d'une donne, sauvegarde et
## relecture du fichier, avec une empreinte d'état par coup.
##
## Le moteur ne connaît pas de « journal de coups » en direct : TarotGame
## expose export_moves() (identifiants de cartes stables), et c'est l'appelant
## qui appelle record_step() après chaque coup. Un replay se rejoue donc sans
## IA : play_move() rejoue la carte enregistrée pour le siège dont c'est le
## tour, avec la même graine et la même difficulté — même état à chaque coup.
##
## La persistance passe par SaveManager (format JSON portable, aucun chemin
## absolu) : un replay est rangeable dans user://saves/replays/.

const SaveManagerScript = preload("res://scripts/tools/save_manager.gd")

const SAVE_DIR := "user://saves/"
const REPLAY_VERSION := 1

var save_manager
var current_game = null
var recording: Array = []


func _init(directory: String = SAVE_DIR) -> void:
	save_manager = SaveManagerScript.new(directory)


func is_recording() -> bool:
	return current_game != null


## Commence l'enregistrement d'une donne qui vient d'être distribuée.
func start_recording(game) -> void:
	current_game = game
	recording = []


## À appeler après chaque coup (pli résolu inclus) : ajoute le coup joué et
## l'empreinte de l'état qu'il laisse derrière lui. Retourne le nombre de
## coups ajoutés (0 si rien n'a été joué, 1 en usage normal).
func record_step() -> int:
	if current_game == null:
		return 0
	var played: Array = current_game.export_moves()
	if played.size() <= recording.size():
		return 0
	var checksum := str(current_game.compute_state_checksum())
	var added := 0
	var timestamp := int(Time.get_unix_time_from_system())
	for index in range(recording.size(), played.size()):
		var move: Dictionary = played[index]
		recording.append({
			"trick": int(move["trick"]),
			"player": str(move["player"]),
			"card": str(move["card"]),
			"timestamp": timestamp,
			"checksum": checksum,
		})
		added += 1
	return added


## Arrête l'enregistrement et rend le replay prêt à sauver.
## Un replay vide (aucun coup) est rendu vide.
func stop_recording() -> Dictionary:
	var replay := {}
	if current_game != null:
		replay = {
			"version": REPLAY_VERSION,
			"seed": int(current_game.get_seed()),
			"mode": str(current_game.get_mode()),
			"difficulty": str(current_game.difficulty),
			"date": int(Time.get_unix_time_from_system()),
			"final_scores": current_game.get_scores(),
			"winner": str(current_game.get_winner()),
			"checksum": str(current_game.compute_state_checksum()),
			"moves": recording.duplicate(true),
		}
	current_game = null
	recording = []
	return replay


func save_replay(replay: Dictionary, name: String) -> bool:
	return save_manager.save_replay(replay, name)


## Replay relu depuis le disque, ou null s'il manque ou n'est pas du JSON.
func load_replay(name: String):
	return save_manager.load_replay(name)
