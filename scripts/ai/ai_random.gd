class_name AIRandom
extends "res://scripts/ai/ai_base.gd"

## Joue un coup légal au hasard. `seed_value` = 0 : non reproductible (comme le
## niveau « facile » du jeu) ; sinon la suite de coups est reproductible, ce qui
## rend un match de tournoi vérifiable.

var rng := RandomNumberGenerator.new()
var fixed_seed := 0

func _init(seed_value: int = 0) -> void:
	fixed_seed = seed_value
	if seed_value == 0:
		rng.randomize()
	else:
		rng.seed = seed_value

func get_id() -> String:
	return "random"

func get_name() -> String:
	return "Aléatoire"

func get_params() -> Dictionary:
	return {"seed": fixed_seed}

func choose_move(_game_state: Dictionary, legal_moves: Array) -> int:
	if legal_moves.is_empty():
		return -1
	return int(legal_moves[rng.randi_range(0, legal_moves.size() - 1)])
