extends SceneTree

const Deck = preload("res://scripts/core/tarot_deck.gd")
const Rules = preload("res://scripts/core/tarot_rules.gd")
const Game = preload("res://scripts/core/tarot_game.gd")

var failures: Array[String] = []

func _initialize() -> void:
	for script in [Deck, Rules, Game]:
		if script == null or not script.can_instantiate():
			push_error("Un script du moteur n'a pas pu être compilé.")
			quit(1)
			return
	_test_deck()
	_test_follow_and_cut()
	_test_overtrump()
	_test_excuse_and_trick_winner()
	_test_modes_finish_legally()
	if failures.is_empty():
		print("PASS — tests du duel tarot : paquet, règles, Excuse, A1/A2/B")
		quit(0)
	else:
		for failure in failures:
			push_error(failure)
		quit(1)

func _check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)

func _test_deck() -> void:
	var cards := Deck.create_deck()
	_check(cards.size() == 78, "Le paquet doit contenir 78 cartes.")
	var ids := {}
	var points := 0
	for card in cards:
		ids[card["id"]] = true
		points += int(card["points"])
	_check(ids.size() == 78, "Les identifiants de cartes doivent être uniques.")
	_check(points == 182, "Le paquet doit contenir 91 points (stockés en demi-points).")

func _test_follow_and_cut() -> void:
	var lead := {"suit": "hearts", "rank": 8}
	var hand := [{"suit": "hearts", "rank": 2}, {"suit": "spades", "rank": 1}]
	_check(Rules.legal_indices(hand, [{"card": lead}]) == [0], "Fournir la couleur doit être obligatoire.")
	hand = [{"suit": "trump", "rank": 1}, {"suit": "clubs", "rank": 2}]
	_check(Rules.legal_indices(hand, [{"card": lead}]) == [0], "Couper doit être obligatoire si l'on n'a pas la couleur.")
	hand = [{"suit": "clubs", "rank": 1}, {"suit": "diamonds", "rank": 2}]
	_check(Rules.legal_indices(hand, [{"card": lead}]) == [0, 1], "Défausser est permis sans couleur ni atout.")

func _test_overtrump() -> void:
	var lead := {"suit": "trump", "rank": 10}
	var hand := [{"suit": "trump", "rank": 4}, {"suit": "trump", "rank": 16}]
	_check(Rules.legal_indices(hand, [{"card": lead}]) == [1], "Surcouper doit être obligatoire si c'est possible.")
	hand = [{"suit": "trump", "rank": 4}, {"suit": "clubs", "rank": 2}]
	_check(Rules.legal_indices(hand, [{"card": lead}]) == [0], "À défaut de surcoupe, jouer un atout inférieur reste obligatoire.")

func _test_excuse_and_trick_winner() -> void:
	var excuse := {"suit": "excuse", "rank": 0}
	var king := {"suit": "hearts", "rank": 14}
	_check(Rules.winner_index(excuse, king) == 1, "L'Excuse ne doit pas remporter le pli.")
	_check(Rules.winner_index(king, excuse) == 0, "Jouer l'Excuse en réponse ne doit pas perdre le pli déjà gagné.")
	_check(Rules.winner_index({"suit": "spades", "rank": 2}, {"suit": "trump", "rank": 1}) == 1, "Un atout doit battre une carte de couleur.")

func _test_modes_finish_legally() -> void:
	for mode in ["A1", "A2", "B"]:
		var game = Game.new()
		game.start_game(mode)
		var guard := 0
		while not game.finished and guard < 100:
			guard += 1
			var who: String
			if game.current_trick.is_empty():
				who = game.leader
			else:
				who = "ai" if game.current_trick[0]["player"] == "player" else "player"
			var hand: Array = game.player_hand if who == "player" else game.ai_hand
			var legal := Rules.legal_indices(hand, game.current_trick)
			var index := Rules.ai_choose_index(hand, legal, game.current_trick)
			_check(game.play_card(who, index), "%s : l'action légale du joueur %s doit être acceptée." % [mode, who])
			if game.current_trick.size() == 2:
				game.resolve_trick()
		_check(game.finished, "%s : la donne doit se terminer." % mode)
		_check(game.points["player"] + game.points["ai"] == game.total_points(), "%s : tous les points doivent être distribués." % mode)
		if mode == "A1":
			_check(game.trick_number == 18, "A1 doit jouer 18 plis.")
		else:
			_check(game.trick_number == 39, "%s doit jouer 39 plis." % mode)
		if mode == "B":
			_check(game.draw_pile.is_empty(), "B doit vider la pioche.")
