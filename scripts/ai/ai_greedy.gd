class_name AIGreedy
extends "res://scripts/ai/ai_base.gd"

## Stratégie « normale » du jeu : prend le pli au moindre coût sinon défausse
## la carte la moins chère (TarotRules.ai_choose_index).

const Rules = preload("res://scripts/core/tarot_rules.gd")

func get_id() -> String:
	return "greedy"

func get_name() -> String:
	return "Glouton"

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
	return Rules.ai_choose_index(hand, legal, trick)
