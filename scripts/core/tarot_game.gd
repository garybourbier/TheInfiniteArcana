class_name TarotGame
extends RefCounted

const Deck = preload("res://scripts/core/tarot_deck.gd")
const Rules = preload("res://scripts/core/tarot_rules.gd")
const Annonces = preload("res://scripts/core/annonces.gd")

const MODES := {"A1": 18, "A2": 39, "B": 18}
# Modes de jeu
const GAME_MODES := {
	"NORMAL": "normal",
	"TOURNAMENT": "tournament",
	"QUICK": "quick",
	"LEARNING": "learning"
}
## Le moteur est un duel : deux sièges, quelles que soient les variantes de
## règles chargées (mission 0019).
const SEATS := 2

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

# Mission 19 - Amélioration gameplay
# Annonces optionnelles
var player_announcement := 0
var ai_announcement := 0
var announced_bouts := 0
var player_announcement_result := {}
var ai_announcement_result := {}
var ai_can_announce := false

# Modes de jeu
var game_mode := "normal"
var tournament_score := {"player": 0, "ai": 0}
var replay_hand: Array = []

# Modding (mission 0019) : paquet d'un mod et variante de règles appliquée.
var custom_deck_cards: Array = []
var rule_variant = null

func start_game(selected_mode: String) -> void:
	start_game_with_seed(selected_mode, 0)

func start_game_with_seed(selected_mode: String, seed_value: int) -> void:
	mode = selected_mode if MODES.has(selected_mode) else "A1"
	seed = seed_value
	if seed_value != 0:
		ai_rng.seed = seed_value
	else:
		ai_rng.randomize()
	var shuffled: Array[Dictionary] = Deck.create_deck()
	# Paquet d'un mod (mission 0019) : il remplace le jeu standard.
	if not custom_deck_cards.is_empty():
		shuffled.assign(custom_deck_cards.duplicate(true))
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
		var hand_size := _duel_hand_size(18)
		player_hand.assign(active_deck.slice(0, hand_size))
		ai_hand.assign(active_deck.slice(hand_size, hand_size * 2))
		draw_pile.assign(active_deck.slice(hand_size * 2, active_deck.size()))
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

	# Réinitialiser les variables de validation des annonces (Mission 19)
	player_announcement = 0
	ai_announcement = 0
	announced_bouts = 0
	var player_announcement_result := {}
	var ai_announcement_result := {}
	var ai_can_announce := false

	# Afficher qui entame
	if leader == "player":
		last_result = "Tu entames. Fournis la couleur demandée si tu peux."
	else:
		last_result = "L'IA entame."

func set_difficulty(level: String) -> void:
	if ["easy", "normal", "hard"].has(level):
		difficulty = level

# --- Mission 19 - Amélioration gameplay --------------------------------------

func set_game_mode(game_mode: String) -> void:
	game_mode = GAME_MODES.get(game_mode, "normal")

func get_game_mode() -> String:
	return game_mode

func set_announcement(player_level: int) -> void:
	player_announcement = player_level
	announced_bouts = Annonces.get_expected_bouts(player_level)

func get_announcement() -> int:
	return player_announcement

func can_announce() -> bool:
	if mode != "B":
		return false
	return Annonces.can_announce(player_hand, 0)

func get_announcement_text() -> String:
	return Annonces.ANNOUNCEMENT_NAMES[player_announcement]

func get_announcement_points() -> int:
	var points := 0
	if player_announcement != 0:
		points = Annonces.get_announcement_bonus(player_announcement)
	return points

# --- Méthodes pour annonce de l'IA (Mission 19) ---

func ai_can_make_announcement() -> bool:
	## Vérifie si l'IA peut faire une annonce en mode B
	if mode != "B":
		return false
	var can_announce := Annonces.can_announce(ai_hand, 0)
	return can_announce

func make_ai_announcement(ai_level: int) -> void:
	## Lance l'annonce de l'IA à un niveau donné
	ai_announcement = ai_level
	# L'IA utilise les bouts capturés jusqu'à présent pour validation future

# --- Modding (mission 0019) ------------------------------------------------
# Un paquet de mod remplace le jeu de cartes ; une variante de règles à deux
# joueurs change la taille des mains en mode B. Une variante à plus de deux
# joueurs est conservée telle quelle (get_variant_player_count) mais ne change
# pas la donne : le moteur n'a que deux sièges.

## Installe un DeckMod comme paquet de la prochaine donne.
func set_custom_deck(mod) -> bool:
	if mod == null or not mod.has_method("get_cards"):
		return false
	var cards: Array = mod.get_cards()
	if cards.is_empty():
		return false
	custom_deck_cards = cards.duplicate(true)
	return true

func clear_custom_deck() -> void:
	custom_deck_cards.clear()

func get_deck_size() -> int:
	return active_deck.size()

func apply_rule_variant(mod) -> bool:
	if mod == null or not mod.has_method("get_player_count"):
		return false
	rule_variant = mod
	return true

func get_rule_variant():
	return rule_variant

func get_player_count() -> int:
	return SEATS

## Nombre de joueurs déclaré par la variante (peut dépasser les sièges).
func get_variant_player_count() -> int:
	return int(rule_variant.get_player_count()) if rule_variant != null else SEATS

func _duel_hand_size(fallback: int) -> int:
	if rule_variant == null or not rule_variant.has_method("get_hand_size"):
		return fallback
	if rule_variant.has_method("fits_duel") and not rule_variant.fits_duel():
		return fallback
	var size := int(rule_variant.get_hand_size())
	if size <= 0 or size * 2 >= active_deck.size():
		return fallback
	return size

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
		last_result += " (Excuse 4,5 pts conservée par %s)" % excuse_keeper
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

	# Mission 19 - Validation des annonces et pénalités
	var player_bouts_count := _count_bouts(captured["player"])
	var ai_bouts_count := _count_bouts(captured["ai"])

	var player_announcement_valid := true
	var ai_announcement_valid := true
	var announcement_penalty := 0

	# Validation des annonces du joueur
	if player_announcement != Annonces.Announcement.NOT_SET:
		player_announcement_result = Annonces.validate_announcement(captured["player"], tricks_won["player"], player_announcement)
		player_announcement_valid = player_announcement_result["valid"]
		if not player_announcement_valid:
			announcement_penalty += player_announcement_result["penalty_points"]

	# Validation des annonces de l'IA
	if ai_announcement != Annonces.Announcement.NOT_SET:
		ai_announcement_result = Annonces.validate_announcement(captured["ai"], tricks_won["ai"], ai_announcement)
		ai_announcement_valid = ai_announcement_result["valid"]
		if not ai_announcement_valid:
			announcement_penalty += ai_announcement_result["penalty_points"]

	# Score final après pénalités (Mission 19)
	# Si l'annonce est respectée : bonus ajouté au score
	# Si l'annonce n'est pas respectée : perdre le bonus et subir pénalité
	var player_announcement_bonus := get_announcement_points() if player_announcement != Annonces.Announcement.NOT_SET else 0
	var ai_announcement_bonus := Annonces.get_announcement_bonus(ai_announcement) if ai_announcement != Annonces.Announcement.NOT_SET else 0

	var final_player_score: int = points["player"]
	var final_ai_score: int = points["ai"]

	# Appliquer les bonus/pénalités selon la validation
	if player_announcement != Annonces.Announcement.NOT_SET:
		if player_announcement_valid:
			final_player_score += player_announcement_bonus
		else:
			# Perdre le bonus et subir la pénalité
			final_player_score -= player_announcement_bonus + player_announcement_result["penalty_points"]
			announcement_penalty += player_announcement_result["penalty_points"]

	if ai_announcement != Annonces.Announcement.NOT_SET:
		if ai_announcement_valid:
			final_ai_score += ai_announcement_bonus
		else:
			final_ai_score -= ai_announcement_bonus + ai_announcement_result["penalty_points"]
			announcement_penalty += ai_announcement_result["penalty_points"]

		### CHELEM (Mission 19) — 400 pts bonus pour 4 bouts
		var CHELEM_BONUS := 400
		var player_chelem := player_bouts_count == 4 and player_announcement != Annonces.Announcement.NOT_SET
		var ai_chelem := ai_bouts_count == 4 and ai_announcement != Annonces.Announcement.NOT_SET

		if player_chelem:
			final_player_score += CHELEM_BONUS
		if ai_chelem:
			final_ai_score += CHELEM_BONUS

	var final_player_points := final_player_score
	var final_ai_points := final_ai_score

	var result := {
		"mode": mode,
		"seed": seed,
		"player_points": points["player"],
		"ai_points": points["ai"],
		"final_player_points": final_player_points,
		"final_ai_points": final_ai_points,
		"player_tricks": tricks_won["player"],
		"ai_tricks": tricks_won["ai"],
		"player_bouts": player_bouts_count,
		"ai_bouts": ai_bouts_count,
		"winner": "player" if points["player"] > points["ai"] else ("ai" if points["ai"] > points["player"] else "draw"),
		"winner_final": "player" if final_player_points > final_ai_points else ("ai" if final_ai_points > final_player_points else "draw"),
		"player_excuse": player_excuse,
		"ai_excuse": ai_excuse,
		"points_by_suit": {"player": player_suit_points, "ai": ai_suit_points},
		"total_points": total_points(),
		"score_conserved": points["player"] + points["ai"] == total_points(),
		"announcement_penalty": announcement_penalty,
		"player_announcement_valid": player_announcement_valid,
		"ai_announcement_valid": ai_announcement_valid,
		"player_announcement_result": player_announcement_result,
		"ai_announcement_result": ai_announcement_result,
		"trick_log": trick_history.duplicate(true)
	}
	return result

func get_game_result() -> Dictionary:
	return summary()

func _points_by_suit(cards: Array) -> Dictionary:
	var suit_points := {"spades": 0, "hearts": 0, "diamonds": 0, "clubs": 0, "trump": 0}
	for card in cards:
		if card["suit"] != "excuse":
			# Un paquet de mod peut nommer ses couleurs autrement (mission 0019) :
			# la clé apparaît à la première carte au lieu de faire échouer le résumé.
			var suit := str(card["suit"])
			suit_points[suit] = int(suit_points.get(suit, 0)) + int(card["points"])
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
			"player_card": null,
			"ai_card": null,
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

		# Capture des bouts pour le replay (si on veut les icônes)
		# Note: On ne peut pas facilement savoir qui a capturé quoi sans l'historique complet, 
		# mais on peut déduire si la carte appartient au gagnant ou à l'autre.
		# Pour l'instant, on se contente de l'essentiel pour le replay des cartes.

		replay_data["tricks"].append(trick_data)

	return replay_data

func load_replay(replay_data: Dictionary) -> void:
	# Cette fonction est utilisée pour charger un fichier de replay
	# TODO: Implémenter la logique de reconstruction de l'état du jeu à partir des données de replay
	pass

# --- Synchronisation réseau (mission 0014) --------------------------------
# L'état complet d'une donne se décrit par serialize_state() et se restaure par
# deserialize_state() : le même dictionnaire part sur le réseau (texte JSON) pour
# les spectateurs, la réconciliation et le replay. compute_state_checksum() donne
# une empreinte stable de cet état, identique après un aller-retour JSON.

func get_seed() -> int:
	return seed

func set_seed(seed_value: int) -> void:
	seed = seed_value
	if seed_value != 0:
		ai_rng.seed = seed_value

func get_current_trick() -> Array:
	return current_trick.duplicate(true)

func get_current_player() -> String:
	if finished:
		return ""
	if current_trick.is_empty():
		return leader
	if current_trick.size() == 1:
		return "ai" if current_trick[0]["player"] == "player" else "player"
	return ""

func get_scores() -> Array:
	return [points["player"], points["ai"]]

func get_player_hands() -> Array:
	return [player_hand.duplicate(true), ai_hand.duplicate(true)]

func get_ai_memory() -> Dictionary:
	return {
		"known_played_cards": known_played_cards.duplicate(),
		"trumps_played": trumps_played,
		"bouts_played": bouts_played,
		"excuse_played": excuse_played,
		"points_by_suit": points_by_suit.duplicate(true),
		"talon_size": draw_pile.size(),
	}

func serialize_state() -> Dictionary:
	return {
		"mode": mode,
		"seed": seed,
		"difficulty": difficulty,
		"player_hand": player_hand.duplicate(true),
		"ai_hand": ai_hand.duplicate(true),
		"draw_pile": draw_pile.duplicate(true),
		"active_deck": active_deck.duplicate(true),
		"current_trick": current_trick.duplicate(true),
		"captured": captured.duplicate(true),
		"points": points.duplicate(true),
		"tricks_won": tricks_won.duplicate(true),
		"trick_history": trick_history.duplicate(true),
		"leader": leader,
		"trick_number": trick_number,
		"last_result": last_result,
		"finished": finished,
		# L'état du générateur est un entier 64 bits : Godot relit les nombres
		# JSON en flottants (précision perdue), on le transporte donc en texte.
		"ai_rng": {"seed": ai_rng.seed, "state": str(ai_rng.state)},
		"ai_memory": get_ai_memory(),
	}

func deserialize_state(state: Dictionary) -> void:
	if state.is_empty():
		return
	mode = str(state.get("mode", mode))
	seed = int(state.get("seed", seed))
	difficulty = str(state.get("difficulty", difficulty))
	var saved_hand: Array = state.get("player_hand", [])
	player_hand.assign(saved_hand)
	var saved_ai_hand: Array = state.get("ai_hand", [])
	ai_hand.assign(saved_ai_hand)
	var saved_draw: Array = state.get("draw_pile", [])
	draw_pile.assign(saved_draw)
	var saved_deck: Array = state.get("active_deck", [])
	active_deck.assign(saved_deck)
	var saved_trick: Array = state.get("current_trick", [])
	current_trick.assign(saved_trick)
	captured = (state.get("captured", captured) as Dictionary).duplicate(true)
	var saved_points: Dictionary = state.get("points", points)
	points = {"player": int(saved_points["player"]), "ai": int(saved_points["ai"])}
	var saved_won: Dictionary = state.get("tricks_won", tricks_won)
	tricks_won = {"player": int(saved_won["player"]), "ai": int(saved_won["ai"])}
	var saved_history: Array = state.get("trick_history", [])
	trick_history.assign(saved_history)
	leader = str(state.get("leader", leader))
	trick_number = int(state.get("trick_number", trick_number))
	last_result = str(state.get("last_result", last_result))
	finished = bool(state.get("finished", finished))
	# seed remis d'abord : l'écrire réinitialise aussi l'état du générateur.
	var saved_rng: Dictionary = state.get("ai_rng", {})
	if saved_rng.has("seed"):
		ai_rng.seed = int(saved_rng["seed"])
	if saved_rng.has("state"):
		ai_rng.state = int(saved_rng["state"])
	var memory: Dictionary = state.get("ai_memory", {})
	var saved_known: Array = memory.get("known_played_cards", [])
	known_played_cards.assign(saved_known)
	trumps_played = int(memory.get("trumps_played", trumps_played))
	bouts_played = int(memory.get("bouts_played", bouts_played))
	excuse_played = bool(memory.get("excuse_played", excuse_played))
	points_by_suit = (memory.get("points_by_suit", points_by_suit) as Dictionary).duplicate(true)

## Empreinte stable de l'état : mêmes cartes + même tour + mêmes scores ⇒ même
## valeur, y compris après un aller-retour JSON (les identifiants de carte sont
## comparés en texte et les nombres repassés en entiers).
func compute_state_checksum() -> int:
	var canonical := {
		"mode": mode,
		"seed": seed,
		"difficulty": difficulty,
		"leader": leader,
		"trick_number": trick_number,
		"finished": finished,
		"points": [int(points["player"]), int(points["ai"])],
		"tricks_won": [int(tricks_won["player"]), int(tricks_won["ai"])],
		"player_hand": _card_ids(player_hand),
		"ai_hand": _card_ids(ai_hand),
		"draw_pile": _card_ids(draw_pile),
		"current_trick": _trick_signature(),
		"captured": [_card_ids(captured["player"]), _card_ids(captured["ai"])],
		"ai_rng_state": str(ai_rng.state),
	}
	return JSON.stringify(canonical).hash()

func _card_ids(cards: Array) -> Array:
	var ids: Array = []
	for card in cards:
		ids.append(str(card["id"]))
	return ids

func _trick_signature() -> Array:
	var signature: Array = []
	for play in current_trick:
		signature.append([str(play["player"]), str(play["card"]["id"])])
	return signature

## Applique un coup reçu du réseau : joue la carte `card_id` pour le camp dont
## c'est le tour, puis résout le pli quand les deux cartes sont posées. Le coup
## transporte un identifiant de carte (pas un index de main : les index bougent
## avec le talon du mode B).
func play_move(card_id: String) -> bool:
	var who := get_current_player()
	if who.is_empty():
		return false
	var hand: Array[Dictionary] = player_hand if who == "player" else ai_hand
	var index := -1
	for i in range(hand.size()):
		if str(hand[i]["id"]) == card_id:
			index = i
			break
	if index < 0:
		return false
	if not play_card(who, index):
		return false
	if current_trick.size() == 2:
		resolve_trick()
	return true

## Retire une carte d'une main ou du talon sans la remplacer : provoque
## volontairement une divergence entre deux états (réconciliation, tests).
func _debug_remove_card_from_deck(card_id: String) -> bool:
	var piles: Array = [player_hand, ai_hand, draw_pile]
	for pile in piles:
		for i in range(pile.size()):
			if str(pile[i]["id"]) == card_id:
				pile.remove_at(i)
				return true
	return false

# --- Sauvegarde / chargement (mission 0017) --------------------------------
# Une sauvegarde de partie est l'état sérialisé (serialize_state) plus sa
# version et son horodatage : exactement ce qu'il faut pour reprendre la donne
# au pli près. Export/import « cloud » passe par une graine et une suite de
# coups, sans chemin de fichier, donc portable tel quel.

const SAVE_VERSION := 1
const CLOUD_FORMAT_VERSION := 1

func save_game() -> Dictionary:
	var data := serialize_state()
	data["version"] = SAVE_VERSION
	data["saved_at"] = Time.get_unix_time_from_system()
	return data

## Restaure l'état d'une sauvegarde relue (JSON : nombres en flottants).
## Refuse une version plus récente que celle que ce moteur sait lire.
func load_game(data) -> bool:
	if not data is Dictionary or data.is_empty():
		return false
	if data.has("version") and int(data["version"]) > SAVE_VERSION:
		return false
	deserialize_state(data)
	return true

func get_mode() -> String:
	return mode

## Gagnant de la donne : "player", "ai" ou "draw" (comme summary()).
func get_winner() -> String:
	if points["player"] > points["ai"]:
		return "player"
	if points["ai"] > points["player"]:
		return "ai"
	return "draw"

## Coups joués, dans l'ordre : les plis terminés puis le pli en cours.
## Un coup porte un identifiant de carte (stable), pas un index de main.
func export_moves() -> Array[Dictionary]:
	var moves: Array[Dictionary] = []
	for trick in trick_history:
		for play in trick["plays"]:
			moves.append({
				"trick": int(trick["number"]),
				"player": str(play["player"]),
				"card": str(play["card_id"]),
			})
	for play in current_trick:
		moves.append({
			"trick": trick_number + 1,
			"player": str(play["player"]),
			"card": str(play["card"]["id"]),
		})
	return moves

## Format portable pour une synchronisation cloud : JSON sans chemin absolu,
## avec la graine, les coups, l'horodatage et un instantané de secours.
func export_for_cloud() -> Dictionary:
	return {
		"version": CLOUD_FORMAT_VERSION,
		"seed": seed,
		"mode": mode,
		"difficulty": difficulty,
		"timestamp": Time.get_unix_time_from_system(),
		"moves": export_moves(),
		"final_scores": [points["player"], points["ai"]],
		"winner": get_winner(),
		"checksum": str(compute_state_checksum()),
		"state": serialize_state(),
	}

## Rejoue la donne depuis sa graine avec les coups reçus : le résultat doit
## être identique à la partie d'origine (déterminisme). Si un coup ne passe pas
## (format inconnu, graine aléatoire), on retombe sur l'instantané.
func import_from_cloud(exported) -> bool:
	if not exported is Dictionary or exported.is_empty():
		return false
	var saved_seed := int(exported.get("seed", 0))
	var saved_mode := str(exported.get("mode", mode))
	if saved_seed != 0 and exported.has("moves"):
		start_game_with_seed(saved_mode, saved_seed)
		difficulty = str(exported.get("difficulty", difficulty))
		var replayed := true
		for move in exported["moves"]:
			if not play_move(str(move.get("card", ""))):
				replayed = false
				break
		if replayed:
			return true
	var state = exported.get("state", {})
	if state is Dictionary and not state.is_empty():
		deserialize_state(state)
		return true
	return false
