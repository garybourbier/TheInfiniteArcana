class_name TarotRules
extends RefCounted

## Règles du prototype à deux joueurs, dérivées des obligations du tarot français.
## Les adaptations propres au duel sont documentées dans docs/REGLES_DUEL.md.

static func legal_indices(hand: Array, current_trick: Array) -> Array[int]:
	var legal: Array[int] = []
	
	if current_trick.is_empty():
		for i in range(hand.size()):
			legal.append(i)
		return legal

	var lead_card: Dictionary = current_trick[0]["card"]
	if lead_card["suit"] == "excuse":
		# L'Excuse dispense de fournir la couleur ou de couper.
		for i in range(hand.size()):
			legal.append(i)
		return legal

	var led_suit: String = lead_card["suit"]
	var following_suit: Array[int] = []
	for i in range(hand.size()):
		if hand[i]["suit"] == led_suit:
			following_suit.append(i)
	
	if not following_suit.is_empty():
		if led_suit == "trump":
			var overtrumps: Array[int] = []
			for i in following_suit:
				if int(hand[i]["rank"]) > int(lead_card["rank"]):
					overtrumps.append(i)
			if not overtrumps.is_empty():
				return _with_excuse(overtrumps, hand)
		return _with_excuse(following_suit, hand)

	var trumps: Array[int] = []
	for i in range(hand.size()):
		if hand[i]["suit"] == "trump":
			trumps.append(i)
	
	if trumps.is_empty():
		for i in range(hand.size()):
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
	for i in range(hand.size()):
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

# IA Mode B difficile : spécialisée pour le mode B avec mémoire et anticipation
static func ai_choose_index_mode_b(hand: Array[Dictionary], legal_indices: Array[int], trick: Array[Dictionary], game_state: Dictionary) -> int:
	if legal_indices.is_empty():
		return -1

	# Calcul des cartes inconnues (total - connues jouées - talon - main IA)
	var cards_in_hand = hand.size()
	var cards_in_talon = game_state["talon_size"]
	var cards_played = 0
	for t in game_state["trick_history"]:
		cards_played += t["plays"].size()
	
	# Estimation des cartes inconnues (ce qui est dans la main de l'adversaire)
	var unknown_cards_count = 78 - cards_in_hand - cards_in_talon - cards_played
	var trumps_remaining = 21 - game_state["trumps_played"]

	# Phase 1 — Début de donne (talon > 30 cartes)
	if game_state["talon_size"] > 30:
		# Économie atouts : ne jouer atout que si forcé ou pour gagner pli important
		var candidates: Array[int] = []
		for i in legal_indices:
			if hand[i]["suit"] != "trump":
				candidates.append(i)
		if not candidates.is_empty():
			candidates.sort_custom(func(a: int, b: int) -> bool:
				if int(hand[a]["points"]) != int(hand[b]["points"]):
					return int(hand[a]["points"]) < int(hand[b]["points"])
				return int(hand[a]["rank"]) < int(hand[b]["rank"])
			)
			return candidates[0]
		# Si on n'a pas de non-atout, jouer l'atout le plus faible
		legal_indices.sort_custom(func(a: int, b: int) -> bool:
			if int(hand[a]["points"]) != int(hand[b]["points"]):
				return int(hand[a]["points"]) < int(hand[b]["points"])
			return int(hand[a]["rank"]) < int(hand[b]["rank"])
		)
		return legal_indices[0]

	# Phase 2 — Milieu de donne (talon 10-30 cartes)
	elif game_state["talon_size"] > 10:
		var trumps_in_hand = 0
		for card in hand:
			if card["suit"] == "trump":
				trumps_in_hand += 1

		# Si IA a peu d'atouts restants → ne pas surcouper inutilement
		if trumps_in_hand < 3 and trumps_remaining < 5:
			var candidates: Array[int] = []
			for i in legal_indices:
				if hand[i]["suit"] != "trump":
					candidates.append(i)
			if not candidates.is_empty():
				candidates.sort_custom(func(a: int, b: int) -> bool:
					if int(hand[a]["points"]) != int(hand[b]["points"]):
						return int(hand[a]["points"]) < int(hand[b]["points"])
					return int(hand[a]["rank"]) < int(hand[b]["rank"])
				)
				return candidates[0]

		# Sinon, jouer selon stratégie normale
		if trick.is_empty():
			var candidates: Array[int] = []
			for i in legal_indices:
				if hand[i]["suit"] != "trump":
					candidates.append(i)
			if not candidates.is_empty():
				candidates.sort_custom(func(a: int, b: int) -> bool:
					if int(hand[a]["points"]) != int(hand[b]["points"]):
						return int(hand[a]["points"]) < int(hand[b]["points"])
					return int(hand[a]["rank"]) < int(hand[b]["rank"])
				)
				return candidates[0]
			legal_indices.sort_custom(func(a: int, b: int) -> bool:
				if int(hand[a]["points"]) != int(hand[b]["points"]):
					return int(hand[a]["points"]) < int(hand[b]["points"])
				return int(hand[a]["rank"]) < int(hand[b]["rank"])
			)
			return legal_indices[0]
		else:
			var lead_card: Dictionary = trick[0]["card"]
			var winning: Array[int] = []
			for i in legal_indices:
				if winner_index(lead_card, hand[i]) == 1:
					winning.append(i)
			if not winning.is_empty():
				winning.sort_custom(func(a: int, b: int) -> bool:
					if int(hand[a]["points"]) != int(hand[b]["points"]):
						return int(hand[a]["points"]) < int(hand[b]["points"])
					return int(hand[a]["rank"]) < int(hand[b]["rank"])
				)
				return winning[0]

			legal_indices.sort_custom(func(a: int, b: int) -> bool:
				if int(hand[a]["points"]) != int(hand[b]["points"]):
					return int(hand[a]["points"]) < int(hand[b]["points"])
				return int(hand[a]["rank"]) < int(hand[b]["rank"])
			)
			return legal_indices[0]

	# Phase 3 — Fin de donne (talon < 10 cartes)
	else:
		# Phase 3 — Fin de donne : on connaît presque tout.
		var candidates: Array[int] = []
		for i in legal_indices:
			if hand[i]["suit"] != "trump" and hand[i]["suit"] != "excuse":
				candidates.append(i)
		if not candidates.is_empty():
			candidates.sort_custom(func(a: int, b: int) -> bool:
				if int(hand[a]["points"]) != int(hand[b]["points"]):
					return int(hand[a]["points"]) < int(hand[b]["points"])
				return int(hand[a]["rank"]) < int(hand[b]["rank"])
			)
			return candidates[0]

		# Si on doit jouer un atout ou une excuse (car pas de choix de couleur)
		# On essaie de ne pas gaspiller les gros atouts si on peut gagner avec un petit.
		legal_indices.sort_custom(func(a: int, b: int) -> bool:
			if hand[a]["suit"] == "trump" and int(hand[a]["rank"]) > 15:
				return false
			if hand[b]["suit"] == "trump" and int(hand[b]["rank"]) > 15:
				return true
			if int(hand[a]["points"]) != int(hand[b]["points"]):
				return int(hand[a]["points"]) < int(hand[b]["points"])
			return int(hand[a]["rank"]) < int(hand[b]["rank"])
		)
		return legal_indices[0]
