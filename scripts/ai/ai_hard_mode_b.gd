class_name AIHardModeB
extends "res://scripts/ai/ai_base.gd"

## IA difficile du mode B : mémoire des cartes jouées, du talon restant et
## phasage début/milieu/fin de donne (TarotRules.ai_choose_index_mode_b).

const Rules = preload("res://scripts/core/tarot_rules.gd")

func get_id() -> String:
	return "hard_mode_b"

func get_name() -> String:
	return "Difficile mode B"

func get_version() -> String:
	return "2.0"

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
	# La stratégie mode B attend un état avec talon et historique ; le tournoi
	# les fournit toujours, mais on retombe proprement sur la stratégie dure.
	if not game_state.has("talon_size"):
		return Rules.ai_choose_index_hard(hand, legal, trick)
	return Rules.ai_choose_index_mode_b(hand, legal, trick, game_state)
