extends Node

## Retours sonores du jeu (mission 0016).
##
## Six sons couvrent les moments qui comptent : pioche, pose de carte, pli
## gagné, coup illégal, fin de partie gagnée ou perdue. Chaque entrée porte son
## bus (SFX, UI, Music) et sa durée attendue, ce que vérifie
## tests/animation_polish_test.gd ; les fichiers sont générés par
## tools/generate_sfx.py.

const EFFECTS := {
	"draw": {"path": "res://assets/sfx/draw.wav", "bus": "SFX", "min_length": 0.1, "max_length": 0.5},
	"play_card": {"path": "res://assets/sfx/play_card.wav", "bus": "SFX", "min_length": 0.05, "max_length": 0.3},
	"win_trick": {"path": "res://assets/sfx/win_trick.wav", "bus": "SFX", "min_length": 0.3, "max_length": 1.0},
	"illegal_move": {"path": "res://assets/sfx/illegal_move.wav", "bus": "UI", "min_length": 0.1, "max_length": 0.2},
	"game_end_win": {"path": "res://assets/sfx/game_end_win.wav", "bus": "Music", "min_length": 2.0, "max_length": 5.0},
	"game_end_lose": {"path": "res://assets/sfx/game_end_lose.wav", "bus": "Music", "min_length": 1.0, "max_length": 3.0},
}


func is_known(action: String) -> bool:
	return EFFECTS.has(action)


func get_effect(action: String) -> Dictionary:
	return EFFECTS.get(action, {})


func get_stream(action: String) -> AudioStream:
	var effect := get_effect(action)
	if effect.is_empty():
		return null
	return load(effect["path"]) as AudioStream


func get_bus(action: String) -> String:
	var effect := get_effect(action)
	return str(effect.get("bus", "Master"))


func get_length(action: String) -> float:
	var stream := get_stream(action)
	return stream.get_length() if stream != null else 0.0


## Joue le son demandé et renvoie le lecteur créé (null si le son manque).
func play(action: String) -> AudioStreamPlayer:
	var stream := get_stream(action)
	if stream == null:
		return null
	var player := AudioStreamPlayer.new()
	player.name = "SFX_" + action
	player.stream = stream
	player.bus = get_bus(action)
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()
	return player
