class_name TarotRules
extends RefCounted

## Règles du prototype à deux joueurs, dérivées des obligations du tarot français.
## Les adaptations propres au duel sont documentées dans docs/REGLES_DUEL.md.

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
				return _with_excuse(overtrumps, hand)
		return _with_excuse(following_suit, hand)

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
		return _with_excuse(overtrumps, hand)
	return _with_excuse(trumps, hand)

## L'Excuse est jouable à tout moment : elle dispense de fournir la couleur
## demandée et de couper ou surcouper à l'atout.
static func _with_excuse(legal: Array[int], hand: Array) -> Array[int]:
	var result: Array[int] = legal.duplicate()
	for i in hand.size():
		if hand[i]["suit"] == "excuse" and not result.has(i):
			result.append(i)
	result.sort()
	return result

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
	if legal_indices.is_empty():
		return -1
	if trick.is_empty():
		# À l'entame, économise les atouts et les cartes hautes.
		var candidates: Array[int] = []
		for i in legal_indices:
			if hand[i]["suit"] != "trump" and hand[i]["suit"] != "excuse":
				candidates.append(i)
		if candidates.is_empty():
			candidates = legal_indices.duplicate()
		candidates.sort_custom(func(a: int, b: int) -> bool:
			if int(hand[a]["points"]) != int(hand[b]["points"]):
				return int(hand[a]["points"]) < int(hand[b]["points"])
			return int(hand[a]["rank"]) < int(hand[b]["rank"])
		)
		return candidates[0]

	var lead_card: Dictionary = trick[0]["card"]
	var winning: Array[int] = []
	for i in legal_indices:
		if winner_index(lead_card, hand[i]) == 1:
			winning.append(i)
	if not winning.is_empty():
		# Prends le pli avec la plus petite carte gagnante, en gardant les atouts si possible.
		winning.sort_custom(func(a: int, b: int) -> bool:
			var a_trump: bool = hand[a]["suit"] == "trump"
			var b_trump: bool = hand[b]["suit"] == "trump"
			if a_trump != b_trump:
				return not a_trump
			if int(hand[a]["rank"]) != int(hand[b]["rank"]):
				return int(hand[a]["rank"]) < int(hand[b]["rank"])
			return int(hand[a]["points"]) < int(hand[b]["points"])
		)
		return winning[0]

	# Si le pli est perdu, défausse la carte la moins coûteuse et garde les atouts.
	var discards: Array[int] = []
	for i in legal_indices:
		if hand[i]["suit"] != "trump" and hand[i]["suit"] != "excuse":
			discards.append(i)
	if discards.is_empty():
		discards = legal_indices.duplicate()
	discards.sort_custom(func(a: int, b: int) -> bool:
		if int(hand[a]["points"]) != int(hand[b]["points"]):
			return int(hand[a]["points"]) < int(hand[b]["points"])
		return int(hand[a]["rank"]) < int(hand[b]["rank"])
	)
	return discards[0]
