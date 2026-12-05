class_name AIPlayer
extends "res://scripts/ai/ai_base.gd"

## IA stratégique pour Mode B - chelem, poignées, gestion fin de donne

const Rules = preload("res://scripts/core/tarot_rules.gd")
const Annonces = preload("res://scripts/core/annonces.gd")

func get_id() -> String:
	return "strategic_b"

func get_name() -> String:
	return "Stratégie Mode B"

func get_version() -> String:
	return "1.0"

func choose_move(game_state: Dictionary, legal_moves: Array) -> int:
	if legal_moves.is_empty():
		return -1

	var hand: Array = game_state.get("hand", [])
	var trick: Array = game_state.get("trick", [])
	var difficulty: String = game_state.get("difficulty", "normal")

	return _choose_strategic_move(hand, trick, game_state, difficulty)

func _choose_strategic_move(hand: Array, trick: Array, game_state: Dictionary, difficulty: String) -> int:
	var legal: Array[int] = []
	for move in game_state.get("legal_indices", []):
		legal.append(int(move))

	if legal.is_empty():
		return int(legal[0]) if legal.size() > 0 else -1

	# Stratégie difficile Mode B
	if game_state.has("talon_size"):
		return Rules.ai_choose_index_mode_b(hand, legal, trick, game_state)

	# Stratégie normale pour les autres modes
	return Rules.ai_choose_index(hand, legal, trick)

func evaluate_hand(hand: Array) -> Dictionary:
	## Évalue la main et retourne les informations stratégiques
	var result := {
		"trumps_count": 0,
		"bouts": [],
		"excuse_index": -1,
		"high_trumps": [],
		"taking_potential": 0
	}

	for i in range(hand.size()):
		var card: Dictionary = hand[i]
		if card["suit"] == "excuse":
			result["excuse_index"] = i
			result["bouts"].append("excuse")
		elif card["suit"] == "trump":
			result["trumps_count"] += 1
			var rank := int(card["rank"])
			if rank == 1:
				result["bouts"].append("petit")
			elif rank == 21:
				result["bouts"].append("21")
			if rank >= 15:
				result["high_trumps"].append({"index": i, "rank": rank})

	return result

func can_declaire_chelem(hand: Array, bouts_captured: int = 0, bouts_played: int = 0) -> bool:
	## Vérifie si l'IA pourrait déclarer un chelem
	var evaluations := evaluate_hand(hand)
	var total_bouts := evaluations["bouts"].size() + bouts_played
	return total_bouts >= 3  # Probabilité de chelem possible