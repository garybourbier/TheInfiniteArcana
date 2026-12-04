class_name AIFirstLegal
extends "res://scripts/ai/ai_base.gd"

## Joue toujours le premier index légal : la stratégie la plus faible du
## ladder, mais entièrement déterministe (utile comme référence basse).

func get_id() -> String:
	return "first_legal"

func get_name() -> String:
	return "Premier légal"

func get_version() -> String:
	return "0.9"

func choose_move(_game_state: Dictionary, legal_moves: Array) -> int:
	if legal_moves.is_empty():
		return -1
	return int(legal_moves[0])
