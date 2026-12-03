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
	_test_empty_hands_and_turn_order()
	_test_excuse_half_points_and_conservation()
	_test_mode_b_draw_progression()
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
	hand = [{"suit": "clubs", "rank": 2}, {"suit": "hearts", "rank": 14}]
	_check(Rules.legal_indices(hand, [{"card": lead}]) == [0, 1], "Sans atout sur entame d'atout, la défausse est libre.")

func _test_excuse_and_trick_winner() -> void:
	var excuse := {"suit": "excuse", "rank": 0}
	var king := {"suit": "hearts", "rank": 14}
	_check(Rules.winner_index(excuse, king) == 1, "L'Excuse ne doit pas remporter le pli.")
	_check(Rules.winner_index(king, excuse) == 0, "Jouer l'Excuse en réponse ne doit pas perdre le pli déjà gagné.")
	_check(Rules.winner_index(excuse, excuse) == 0, "Deux Excuses doivent attribuer le pli à l'entameur.")
	_check(Rules.winner_index({"suit": "spades", "rank": 2}, {"suit": "trump", "rank": 1}) == 1, "Un atout doit battre une carte de couleur.")
	var hand := [{"suit": "hearts", "rank": 2}, {"suit": "clubs", "rank": 9}]
	_check(Rules.legal_indices(hand, [{"card": excuse}]) == [0, 1], "Sur entame de l'Excuse, la réponse doit être libre.")

func _test_empty_hands_and_turn_order() -> void:
	_check(Rules.legal_indices([], []).is_empty(), "Une main vide ne doit exposer aucun coup légal.")
	_check(Rules.ai_choose_index([], [], []) == -1, "L'IA normale doit renvoyer -1 sur main vide.")
	_check(Rules.ai_choose_index_hard([], [], []) == -1, "L'IA difficile doit renvoyer -1 sur main vide.")
	var game = Game.new()
	game.start_game_with_seed("A1", 20261202)
	_check(not game.play_card("ai", 0), "L'IA ne doit pas pouvoir jouer quand le joueur entame.")
	_check(game.play_card("player", 0), "Le joueur entameur doit pouvoir jouer une carte légale.")
	_check(not game.play_card("player", 0), "Un joueur ne doit pas pouvoir jouer deux fois dans le même pli.")
	_check(game.play_ai_card(), "L'IA doit pouvoir répondre au pli.")
	_check(not game.play_card("player", 0), "Aucun troisième coup ne doit être accepté avant résolution du pli.")
	game.resolve_trick()
	game.player_hand.clear()
	game.ai_hand.clear()
	_check(not game.play_card("player", 0), "Jouer avec une main vide doit être refusé.")
	_check(not game.play_ai_card(), "L'IA avec une main vide ne doit pas pouvoir jouer.")

func _test_excuse_half_points_and_conservation() -> void:
	var game = Game.new()
	game.start_game_with_seed("A1", 20261202)
	var excuse_card := {"id": "excuse", "suit": "excuse", "rank": 0, "name": "Excuse", "label": "☆ Excuse", "points": 9}
	var low_heart := {"id": "hearts_02", "suit": "hearts", "rank": 2, "name": "2", "label": "♥ 2", "points": 1}
	game.active_deck.assign([excuse_card, low_heart])
	game.player_hand.assign([excuse_card])
	game.ai_hand.assign([low_heart])
	game.draw_pile.clear()
	game.leader = "player"
	_check(game.play_card("player", 0), "Le joueur doit pouvoir entamer avec l'Excuse.")
	_check(game.play_card("ai", 0), "L'IA doit pouvoir répondre librement à l'Excuse.")
	var res := game.resolve_trick()
	_check(res["winner"] == "ai", "L'IA doit remporter le pli face à l'Excuse.")
	_check(game.points["player"] == 9, "Le propriétaire de l'Excuse doit garder 4,5 pts (9 demi-points).")
	_check(game.points["ai"] == 1, "Le gagnant du pli doit recevoir 0,5 pt (1 demi-point) pour le 2.")
	_check(Deck.points_text(game.points["player"]) == "4.5", "Un score impair en demi-points doit s'afficher en .5 (4.5).")
	_check(Deck.points_text(game.points["ai"]) == "0.5", "Un score impair en demi-points doit s'afficher en .5 (0.5).")
	_check(game.finished, "La donne doit se terminer quand les mains sont vides.")
	_check(game.summary()["score_conserved"], "La conservation des points doit rester vraie avec l'Excuse.")

func _test_mode_b_draw_progression() -> void:
	var game = Game.new()
	game.start_game_with_seed("B", 20261202)
	_check(game.player_hand.size() == 18 and game.ai_hand.size() == 18 and game.draw_pile.size() == 42, "Mode B doit démarrer avec 18/18 cartes et un talon de 42.")
	for trick_idx in range(1, 40):
		var who: String = game.leader
		var hand: Array = game.player_hand if who == "player" else game.ai_hand
		var first_idx := Rules.ai_choose_index(hand, Rules.legal_indices(hand, []), [])
		_check(game.play_card(who, first_idx), "Mode B pli %d : l'entame doit réussir." % trick_idx)
		var other := "ai" if who == "player" else "player"
		var other_hand: Array = game.player_hand if other == "player" else game.ai_hand
		var second_idx := Rules.ai_choose_index(other_hand, Rules.legal_indices(other_hand, game.current_trick), game.current_trick)
		_check(game.play_card(other, second_idx), "Mode B pli %d : la réponse doit réussir." % trick_idx)
		game.resolve_trick()
		if trick_idx <= 21:
			_check(game.draw_pile.size() == 42 - trick_idx * 2, "Mode B pli %d : la pioche doit diminuer de 2 cartes." % trick_idx)
			_check(game.player_hand.size() == 18 and game.ai_hand.size() == 18, "Mode B pli %d : les mains doivent revenir à 18 tant que la pioche n'est pas vide." % trick_idx)
			_check(not game.finished, "Mode B ne doit pas finir tant que le talon n'est pas vide.")
		else:
			_check(game.draw_pile.is_empty(), "Mode B pli %d : le talon doit être vide." % trick_idx)
			var expected_hand := 39 - trick_idx
			_check(game.player_hand.size() == expected_hand and game.ai_hand.size() == expected_hand, "Mode B pli %d : les mains doivent décroître jusqu'à 0." % trick_idx)
	_check(game.finished, "Mode B doit se terminer au 39e pli.")

func _test_modes_finish_legally() -> void:
	for level in ["easy", "normal", "hard"]:
		for mode in ["A1", "A2", "B"]:
			var game = Game.new()
			game.start_game_with_seed(mode, 20261202)
			game.set_difficulty(level)
			var guard := 0
			while not game.finished and guard < 100:
				guard += 1
				if game.current_trick.is_empty():
					if game.leader == "ai":
						_check(game.play_ai_card(), "%s/%s : l'entame de l'IA doit être acceptée." % [mode, level])
					else:
						var legal := Rules.legal_indices(game.player_hand, [])
						var index := Rules.ai_choose_index(game.player_hand, legal, [])
						_check(game.play_card("player", index), "%s/%s : l'entame du joueur doit être acceptée." % [mode, level])
				else:
					if game.current_trick[0]["player"] == "player":
						_check(game.play_ai_card(), "%s/%s : la réponse de l'IA doit être acceptée." % [mode, level])
					else:
						var legal := Rules.legal_indices(game.player_hand, game.current_trick)
						var index := Rules.ai_choose_index(game.player_hand, legal, game.current_trick)
						_check(game.play_card("player", index), "%s/%s : la réponse du joueur doit être acceptée." % [mode, level])
				if game.current_trick.size() == 2:
					game.resolve_trick()
			_check(game.finished, "%s/%s : la donne doit se terminer." % [mode, level])
			_check(game.points["player"] + game.points["ai"] == game.total_points(), "%s/%s : tous les points doivent être distribués." % [mode, level])
			if mode == "A1":
				_check(game.trick_number == 18, "A1/%s doit jouer 18 plis." % level)
			else:
				_check(game.trick_number == 39, "%s/%s doit jouer 39 plis." % [mode, level])
			if mode == "B":
				_check(game.draw_pile.is_empty(), "B/%s doit vider la pioche." % level)
