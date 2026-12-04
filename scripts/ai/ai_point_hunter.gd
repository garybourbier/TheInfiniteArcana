class_name AIPointHunter
extends "res://scripts/ai/ai_base.gd"

## Variante de la stratégie dure : ne dépense une carte gagnante que si le pli
## vaut la peine (au moins MIN_TRICK_POINTS points déjà posés), sinon laisse
## filer en se débarrassant du plus petit non-atout. Comportement distinct de
## AIHard sur les plis vides de points, donc classement différent en ladder.

const Rules = preload("res://scripts/core/tarot_rules.gd")

const MIN_TRICK_POINTS := 5

func get_id() -> String:
	return "point_hunter"

func get_name() -> String:
	return "Chasseur de points"

func get_version() -> String:
	return "1.0"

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
	if trick.is_empty():
		return Rules.ai_choose_index_hard(hand, legal, trick)

	var trick_points := 0
	for play in trick:
		trick_points += int(play["card"]["points"])

	var lead_card: Dictionary = trick[0]["card"]
	var winning: Array[int] = []
	for index in legal:
		if Rules.winner_index(lead_card, hand[index]) == 1:
			winning.append(index)
	if not winning.is_empty() and trick_points >= MIN_TRICK_POINTS:
		return _cheapest(hand, winning)

	# Pli sans enjeu : on laisse passer sans y mettre de points ni d'atout.
	var discards: Array[int] = []
	for index in legal:
		if hand[index]["suit"] != "trump" and hand[index]["suit"] != "excuse":
			discards.append(index)
	if discards.is_empty():
		discards = legal.duplicate()
	return _cheapest(hand, discards)

func _cheapest(hand: Array, indices: Array[int]) -> int:
	var best: int = indices[0]
	for index in indices:
		var points := int(hand[index]["points"])
		var best_points := int(hand[best]["points"])
		if points < best_points or (points == best_points and int(hand[index]["rank"]) < int(hand[best]["rank"])):
			best = index
	return best
