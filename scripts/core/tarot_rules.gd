class_name TarotRules
extends RefCounted

## Two-player prototype rules derived from French tarot obligations.
## Duel-specific adaptations are documented in docs/REGLES_DUEL.md.

static func legal_indices(hand: Array, current_trick: Array) -> Array[int]:
	var legal: Array[int] = []
	if current_trick.is_empty():
		for i in hand.size():
			legal.append(i)
		return legal

	var lead: Dictionary = current_trick[0]["card"]
	if lead["suit"] == "excuse":
		for i in hand.size():
			legal.append(i)
		return legal

	var led_suit: String = lead["suit"]
	var following_suit: Array[int] = []
	for i in hand.size():
		if hand[i]["suit"] == led_suit:
			following_suit.append(i)
	if not following_suit.is_empty():
		if led_suit == "trump":
			var overtrumps: Array[int] = []
			for i in following_suit:
				if int(hand[i]["rank"]) > int(lead["rank"]):
					overtrumps.append(i)
			if not overtrumps.is_empty():
				return overtrumps
		return following_suit

	var trumps: Array[int] = []
	for i in hand.size():
		if hand[i]["suit"] == "trump":
			trumps.append(i)
	if trumps.is_empty():
		for i in hand.size():
			legal.append(i)
		return legal

	var highest_trump := 0
	for play in current_trick:
		var played: Dictionary = play["card"]
		if played["suit"] == "trump":
			highest_trump = maxi(highest_trump, int(played["rank"]))
	var overtrumps: Array[int] = []
	for i in trumps:
		if int(hand[i]["rank"]) > highest_trump:
			overtrumps.append(i)
	if not overtrumps.is_empty():
		return overtrumps
	return trumps

static func winner_index(card_a: Dictionary, card_b: Dictionary) -> int:
	if card_a["suit"] == "excuse" and card_b["suit"] == "excuse":
		return 0
	if card_a["suit"] == "excuse":
		return 1
	if card_b["suit"] == "excuse":
		return 0
	if card_a["suit"] == "trump" and card_b["suit"] != "trump":
		return 0
	if card_b["suit"] == "trump" and card_a["suit"] != "trump":
		return 1
	if card_a["suit"] == "trump" and card_b["suit"] == "trump":
		return 1 if int(card_b["rank"]) > int(card_a["rank"]) else 0
	if card_a["suit"] == card_b["suit"] and int(card_b["rank"]) > int(card_a["rank"]):
		return 1
	return 0

static func ai_choose_index(hand: Array, legal: Array[int], current_trick: Array) -> int:
	if legal.is_empty():
		return -1
	var choices: Array[int] = legal.duplicate()
	if current_trick.is_empty():
		choices.sort_custom(func(a: int, b: int) -> bool:
			var ca: Dictionary = hand[a]
			var cb: Dictionary = hand[b]
			var a_trump: bool = ca["suit"] == "trump"
			var b_trump: bool = cb["suit"] == "trump"
			if a_trump != b_trump:
				return not a_trump
			return int(ca["rank"]) < int(cb["rank"])
		)
		return choices[0]

	var lead_card: Dictionary = current_trick[0]["card"]
	var winning: Array[int] = []
	for i in choices:
		if winner_index(lead_card, hand[i]) == 1:
			winning.append(i)
	if not winning.is_empty():
		winning.sort_custom(func(a: int, b: int) -> bool:
			if int(hand[a]["points"]) != int(hand[b]["points"]):
				return int(hand[a]["points"]) < int(hand[b]["points"])
			return int(hand[a]["rank"]) < int(hand[b]["rank"])
		)
		return winning[0]

	choices.sort_custom(func(a: int, b: int) -> bool:
		if int(hand[a]["points"]) != int(hand[b]["points"]):
			return int(hand[a]["points"]) < int(hand[b]["points"])
		return int(hand[a]["rank"]) < int(hand[b]["rank"])
	)
	return choices[0]

static func ai_choose_index_hard(hand: Array[Dictionary], legal_indices: Array[int], trick: Array[Dictionary]) -> int:
	# Stratégie difficile : évite de perdre des points, préfère les atouts quand possible.
	var lead_suit := ""
	if not trick.is_empty():
		lead_suit = trick[0]["card"]["suit"]
	
	var trump_cards := []
	var lead_suit_cards := []
	var other_cards := []
	
	for i in legal_indices:
		var card := hand[i]
		if card["suit"] == "trump":
			trump_cards.append(i)
		elif card["suit"] == lead_suit:
			lead_suit_cards.append(i)
		else:
			other_cards.append(i)
	
	# Si on peut gagner le pli avec un atout, on le fait
	if not trump_cards.is_empty():
		var best_trump_index := -1
		var best_trump_rank := -1
		for i in trump_cards:
			if hand[i]["rank"] > best_trump_rank:
				best_trump_rank = hand[i]["rank"]
				best_trump_index = i
		return best_trump_index
	
	# Sinon, on joue la carte la plus forte de la couleur demandée
	if not lead_suit_cards.is_empty():
		var best_lead_index := -1
		var best_lead_rank := -1
		for i in lead_suit_cards:
			if hand[i]["rank"] > best_lead_rank:
				best_lead_rank = hand[i]["rank"]
				best_lead_index = i
		return best_lead_index
	
	# Sinon, on joue la carte la plus forte parmi les autres
	var best_other_index := -1
	var best_other_rank := -1
	for i in other_cards:
		if hand[i]["rank"] > best_other_rank:
			best_other_rank = hand[i]["rank"]
			best_other_index = i
	return best_other_index
