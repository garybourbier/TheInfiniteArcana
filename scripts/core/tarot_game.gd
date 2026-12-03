class_name TarotGame
extends RefCounted

const Deck = preload("res://scripts/core/tarot_deck.gd")
const Rules = preload("res://scripts/core/tarot_rules.gd")

const MODES := {"A1": 18, "A2": 39, "B": 18}

var mode := "A1"
var player_hand: Array[Dictionary] = []
var ai_hand: Array[Dictionary] = []
var draw_pile: Array[Dictionary] = []
var active_deck: Array[Dictionary] = []
var current_trick: Array[Dictionary] = []
var captured := {"player": [], "ai": []}
var points := {"player": 0, "ai": 0}
var tricks_won := {"player": 0, "ai": 0}
var trick_history: Array[Dictionary] = []
var leader := "player"
var trick_number := 0
var last_result := ""
var finished := false
var seed := 0
var difficulty := "normal"
var ai_rng := RandomNumberGenerator.new()

# Nouvelles variables pour IA Mode B
var known_played_cards: Array[String] = []
var trumps_played: int = 0
var bouts_played: int = 0
var excuse_played: bool = false
var points_by_suit: Dictionary = {"spades": 0, "hearts": 0, "diamonds": 0, "clubs": 0}

func start_game(selected_mode: String) -> void:
	start_game_with_seed(selected_mode, 0)

func start_game_with_seed(selected_mode: String, seed_value: int) -> void:
	mode = selected_mode if MODES.has(selected_mode) else "A1"
	seed = seed_value
	if seed_value != 0:
		ai_rng.seed = seed_value
	else:
		ai_rng.randomize()
	var shuffled := Deck.create_deck()
	if seed_value != 0:
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_value
		for i in range(shuffled.size() - 1, 0, -1):
			var swap_index := rng.randi_range(0, i)
			var card: Dictionary = shuffled[i]
			shuffled[i] = shuffled[swap_index]
			shuffled[swap_index] = card
	else:
		shuffled.shuffle()
	active_deck = []
	draw_pile = []
	if mode == "A1":
		active_deck = shuffled.slice(0, 36)
		player_hand.assign(active_deck.slice(0, 18))
		ai_hand.assign(active_deck.slice(18, 36))
	elif mode == "A2":
		active_deck = shuffled.duplicate()
		player_hand.assign(active_deck.slice(0, 39))
		ai_hand.assign(active_deck.slice(39, 78))
	else:
		active_deck = shuffled.duplicate()
		player_hand.assign(active_deck.slice(0, 18))
		ai_hand.assign(active_deck.slice(18, 36))
		draw_pile.assign(active_deck.slice(36, 78))
	current_trick.clear()
	captured = {"player": [], "ai": []}
	points = {"player": 0, "ai": 0}
	tricks_won = {"player": 0, "ai": 0}
	trick_history.clear()
	# Alternance du premier joueur
	trick_number = 0
	leader = "player" if (trick_number % 2 == 0) else "ai"
	last_result = "Tu entames. Fournis la couleur demandée si tu peux."
	finished = false

	# Réinitialiser les variables de l'IA Mode B
	known_played_cards.clear()
	trumps_played = 0
	bouts_played = 0
	excuse_played = false
	points_by_suit = {"spades": 0, "hearts": 0, "diamonds": 0, "clubs": 0}

	# Afficher qui entame
	if leader == "player":
		last_result = "Tu entames. Fournis la couleur demandée si tu peux."
	else:
		last_result = "L'IA entame."

func set_difficulty(level: String) -> void:
	if ["easy", "normal", "hard"].has(level):
		difficulty = level

func can_player_play() -> bool:
	if finished:
		return false
	if current_trick.is_empty():
		return leader == "player"
	return current_trick.size() == 1 and current_trick[0]["player"] == "ai"

func legal_player_indices() -> Array[int]:
	if not can_player_play():
		return []
	return Rules.legal_indices(player_hand, current_trick)

func play_card(who: String, hand_index: int) -> bool:
	if finished or (who != "player" and who != "ai"):
		return false
	if current_trick.size() >= 2:
		return false
	if current_trick.is_empty() and who != leader:
		return false
	if current_trick.size() == 1 and current_trick[0]["player"] == who:
		return false
	var hand: Array[Dictionary] = player_hand if who == "player" else ai_hand
	if hand_index < 0 or hand_index >= hand.size():
		return false
	var legal := Rules.legal_indices(hand, current_trick)
	if not legal.has(hand_index):
		return false
	var card: Dictionary = hand[hand_index]
	hand.remove_at(hand_index)
	if who == "player":
		player_hand = hand
	else:
		ai_hand = hand
	current_trick.append({"player": who, "card": card})
	
	# Mettre à jour les trackers pour IA Mode B
	if card["id"] not in known_played_cards:
		known_played_cards.append(card["id"])
	if card["suit"] == "trump":
		trumps_played += 1
	if card["suit"] == "excuse" or (card["suit"] == "trump" and int(card["rank"]) in [1, 21]):
		bouts_played += 1
	if card["suit"] == "excuse":
		excuse_played = true
	if card["suit"] != "excuse":
		if points_by_suit.has(card["suit"]):
			points_by_suit[card["suit"]] += int(card["points"])
	
	return true

func play_ai_card() -> bool:
	var legal := Rules.legal_indices(ai_hand, current_trick)
	if legal.is_empty():
		return false
	var choice := -1
	match difficulty:
		"easy":
			choice = legal[ai_rng.randi_range(0, legal.size() - 1)]
		"normal":
			choice = Rules.ai_choose_index(ai_hand, legal, current_trick)
		"hard":
			if mode == "B":
				# Préparer l'état pour l'IA Mode B
				var game_state := {
					"talon_size": draw_pile.size(),
					"trumps_played": trumps_played,
					"bouts_played": bouts_played,
					"excuse_played": excuse_played,
					"points_by_suit": points_by_suit.duplicate(),
					"trick_history": trick_history.duplicate(true)
				}
				choice = Rules.ai_choose_index_mode_b(ai_hand, legal, current_trick, game_state)
			else:
				choice = Rules.ai_choose_index_hard(ai_hand, legal, current_trick)
	return play_card("ai", choice)

func sort_player_hand() -> void:
	var order := {"spades": 0, "hearts": 1, "diamonds": 2, "clubs": 3, "trump": 4, "excuse": 5}
	player_hand.sort_custom(func(a, b):
		var suit_a: int = order[a["suit"]]
		var suit_b: int = order[b["suit"]]
		if suit_a == suit_b:
			return int(a["rank"]) < int(b["rank"])
		return suit_a < suit_b
	)

func resolve_trick() -> Dictionary:
	if current_trick.size() != 2:
		return {}
	var opening_player: String = current_trick[0]["player"]
	var winner_slot := Rules.winner_index(current_trick[0]["card"], current_trick[1]["card"])
	var winner: String = current_trick[winner_slot]["player"]
	tricks_won[winner] += 1
	var trick_points := 0
	var trick_labels: Array[String] = []
	var played_cards: Array[Dictionary] = []
	var excuse_keeper := ""
	for play in current_trick:
		var card: Dictionary = play["card"]
		trick_labels.append("%s : %s" % [_player_label(play["player"]), card["label"]])
		played_cards.append({"player": play["player"], "card_id": card["id"], "label": card["label"]})
		var point_owner: String = play["player"] if card["suit"] == "excuse" else winner
		if card["suit"] == "excuse" and point_owner != winner:
			excuse_keeper = _player_label(point_owner)
		points[point_owner] += int(card["points"])
		captured[point_owner].append(card)
		trick_points += int(card["points"])
	last_result = "%s remporte le pli (%s pts) — %s" % [_player_label(winner), Deck.points_text(trick_points), " | ".join(trick_labels)]
	if not excuse_keeper.is_empty():
		last_result += " (Excuse 4.5 pts conservée par %s)" % excuse_keeper
	leader = winner
	trick_number += 1
	trick_history.append({
		"number": trick_number,
		"leader": opening_player,
		"plays": played_cards,
		"winner": winner,
		"points": trick_points,
		"score_after": {"player": points["player"], "ai": points["ai"]}
	})
	current_trick.clear()
	if mode == "B" and not draw_pile.is_empty():
		# Le gagnant du pli pioche en premier
		if winner == "player":
			if not draw_pile.is_empty():
				player_hand.append(draw_pile.pop_front())
			if not draw_pile.is_empty():
				ai_hand.append(draw_pile.pop_front())
		else:
			if not draw_pile.is_empty():
				ai_hand.append(draw_pile.pop_front())
			if not draw_pile.is_empty():
				player_hand.append(draw_pile.pop_front())
	if player_hand.is_empty() and ai_hand.is_empty() and draw_pile.is_empty():
		finished = true
		if points["player"] > points["ai"]:
			last_result += "\nDONNE TERMINÉE — tu gagnes."
		elif points["player"] < points["ai"]:
			last_result += "\nDONNE TERMINÉE — l'IA gagne."
		else:
			last_result += "\nDONNE TERMINÉE — égalité."
	return {"winner": winner, "points": trick_points, "cards": trick_labels}

func total_points() -> int:
	var total := 0
	for card in active_deck:
		total += int(card["points"])
	return total

func tricks_total() -> int:
	return int(active_deck.size() / 2)

func _player_label(who: String) -> String:
	return "Toi" if who == "player" else "L'IA"

func summary() -> Dictionary:
	var player_suit_points := _points_by_suit(captured["player"])
	var ai_suit_points := _points_by_suit(captured["ai"])
	var player_excuse := _owns_excuse(captured["player"])
	var ai_excuse := _owns_excuse(captured["ai"])
	var result := {
		"mode": mode,
		"seed": seed,
		"player_points": points["player"],
		"ai_points": points["ai"],
		"player_tricks": tricks_won["player"],
		"ai_tricks": tricks_won["ai"],
		"player_bouts": _count_bouts(captured["player"]),
		"ai_bouts": _count_bouts(captured["ai"]),
		"winner": "player" if points["player"] > points["ai"] else ("ai" if points["ai"] > points["player"] else "draw"),
		"player_excuse": player_excuse,
		"ai_excuse": ai_excuse,
		"points_by_suit": {"player": player_suit_points, "ai": ai_suit_points},
		"total_points": total_points(),
		"score_conserved": points["player"] + points["ai"] == total_points(),
		"trick_log": trick_history.duplicate(true)
	}
	return result

func _points_by_suit(cards: Array) -> Dictionary:
	var suit_points := {"spades": 0, "hearts": 0, "diamonds": 0, "clubs": 0, "trump": 0}
	for card in cards:
		if card["suit"] != "excuse":
			suit_points[card["suit"]] += int(card["points"])
	return suit_points

func _owns_excuse(cards: Array) -> bool:
	for card in cards:
		if card["suit"] == "excuse":
			return true
	return false

func _count_bouts(cards: Array) -> int:
	var count := 0
	for card in cards:
		if card["suit"] == "excuse" or (card["suit"] == "trump" and int(card["rank"]) in [1, 21]):
			count += 1
	return count

func export_trick_history() -> Dictionary:
	return {"mode": mode, "seed": seed, "tricks": trick_history.duplicate(true)}

# Nouvelles fonctions pour journal et replay
func export_replay() -> Dictionary:
	var bouts_player := []
	var bouts_ai := []
	for card in captured["player"]:
		if card["suit"] == "excuse":
			bouts_player.append("Excuse")
		elif card["suit"] == "trump" and int(card["rank"]) == 1:
			bouts_player.append("Petit")
		elif card["suit"] == "trump" and int(card["rank"]) == 21:
			bouts_player.append("21")
	for card in captured["ai"]:
		if card["suit"] == "excuse":
			bouts_ai.append("Excuse")
		elif card["suit"] == "trump" and int(card["rank"]) == 1:
			bouts_ai.append("Petit")
		elif card["suit"] == "trump" and int(card["rank"]) == 21:
			bouts_ai.append("21")

	var replay_data := {
		"seed": seed,
		"mode": mode,
		"first_player": leader,
		"tricks": [],
		"final_score": points,
		"bouts": {"player": bouts_player, "ai": bouts_ai}
	}

	for trick in trick_history:
		var trick_data := {
			"number": trick["number"],
			"leader": trick["leader"],
			"winner": trick["winner"],
			"trick_points": trick["points"],
			"player_draw": null,
			"ai_draw": null,
			"bouts_captured": {"player": [], "ai": []}
		}

		if trick["plays"].size() >= 2:
			var p_card = null
			var a_card = null
			for play in trick["plays"]:
				if play["player"] == "player":
					p_card = play["card_id"]
				elif play["player"] == "ai":
					a_card = play["card_id"]
			trick_data["player_card"] = p_card
			trick_data["ai_card"] = a_card

		replay_data["tricks"].append(trick_data)

	return replay_data

func load_replay(replay_data: Dictionary) -> void:
	# Cette fonction est utilisée pour charger un fichier de replay
	# TODO: Implémenter la logique de reconstruction de l'état du jeu à partir des données de replay
	pass
