class_name AIHard
extends "res://scripts/ai/ai_base.gd"

## Stratégie « difficile » : économise les atouts à l'entame, prend le pli avec
## la plus petite carte gagnante (TarotRules.ai_choose_index_hard).

const Rules = preload("res://scripts/core/tarot_rules.gd")

func get_id() -> String:
	return "hard"

func get_name() -> String:
	return "Difficile"

func get_version() -> String:
	return "1.1"

func choose_move(game_state: Dictionary, legal_moves: Array) -> int:
	if legal_moves.is_empty():
		return -1
	var hand: Array = game_state.get("hand", [])
	var trick: Array = game_state.get("trick", [])
	if hand.is_empty():
		return int(legal_moves[0])
	var legal: Array[int] = []
	for move in legal_moves:
		legal.append(int(move))
	return Rules.ai_choose_index_hard(hand, legal, trick)
