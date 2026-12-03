extends SceneTree

const Deck = preload("res://scripts/core/tarot_deck.gd")
const Rules = preload("res://scripts/core/tarot_rules.gd")
const Game = preload("res://scripts/core/tarot_game.gd")

# Format attendu par mode : cartes en jeu, cartes par main, cartes au talon.
const LINEUPS := {
	"A1": {"active": 36, "hand": 18, "draw": 0},
	"A2": {"active": 78, "hand": 39, "draw": 0},
	"B": {"active": 78, "hand": 18, "draw": 42},
}

var failures: Array[String] = []

func _initialize() -> void:
	for script in [Deck, Rules, Game]:
		if script == null or not script.can_instantiate():
			push_error("Un script du moteur n'a pas pu être compilé.")
			quit(1)
			return
	_test_deal_sizes()
	_test_seed_reproducibility()
	_test_invalid_mode()
	_test_full_games()
	if failures.is_empty():
		print("PASS — donne tarot : distributions A1/A2/B, graine reproductible, parties complètes")
		quit(0)
	else:
		for failure in failures:
			push_error(failure)
		quit(1)

func _check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)

func _ids(cards: Array) -> Array[String]:
	var ids: Array[String] = []
	for card in cards:
		ids.append(card["id"])
	return ids

func _test_deal_sizes() -> void:
	for mode in LINEUPS:
		var expected: Dictionary = LINEUPS[mode]
		var game = Game.new()
		game.start_game_with_seed(mode, 20261202)
		_check(game.active_deck.size() == int(expected["active"]), "%s : %d cartes en jeu attendues, reçu %d." % [mode, int(expected["active"]), game.active_deck.size()])
		_check(game.player_hand.size() == int(expected["hand"]), "%s : %d cartes pour le joueur attendues, reçu %d." % [mode, int(expected["hand"]), game.player_hand.size()])
		_check(game.ai_hand.size() == int(expected["hand"]), "%s : %d cartes pour l'IA attendues, reçu %d." % [mode, int(expected["hand"]), game.ai_hand.size()])
		_check(game.draw_pile.size() == int(expected["draw"]), "%s : talon de %d cartes attendu, reçu %d." % [mode, int(expected["draw"]), game.draw_pile.size()])
		var unique := {}
		for card in game.active_deck:
			unique[card["id"]] = true
		_check(unique.size() == int(expected["active"]), "%s : les cartes en jeu doivent être uniques (reçu %d)." % [mode, unique.size()])
		_check(game.active_deck.size() == game.player_hand.size() + game.ai_hand.size() + game.draw_pile.size(), "%s : mains + talon doivent couvrir toutes les cartes en jeu." % mode)
		var playable_cards: int = game.player_hand.size() + game.ai_hand.size() + game.draw_pile.size()
		_check(playable_cards == game.tricks_total() * 2, "%s : mains + talon doivent fournir deux cartes par pli." % mode)
		_check(not game.finished, "%s : la donne ne doit pas être terminée au départ." % mode)
		_check(game.total_points() > 0, "%s : la donne doit contenir des points." % mode)
		_check(game.points["player"] == 0 and game.points["ai"] == 0, "%s : les scores doivent partir de zéro." % mode)

func _test_seed_reproducibility() -> void:
	for mode in LINEUPS:
		var first = Game.new()
		var second = Game.new()
		var other = Game.new()
		first.start_game_with_seed(mode, 20261202)
		second.start_game_with_seed(mode, 20261202)
		other.start_game_with_seed(mode, 20261203)
		_check(_ids(first.active_deck) == _ids(second.active_deck), "%s : même graine, même paquet attendu." % mode)
		_check(_ids(first.player_hand) == _ids(second.player_hand), "%s : même graine, même main joueur attendue." % mode)
		_check(_ids(first.ai_hand) == _ids(second.ai_hand), "%s : même graine, même main IA attendue." % mode)
		_check(_ids(first.draw_pile) == _ids(second.draw_pile), "%s : même graine, même talon attendu." % mode)
		_check(first.seed == 20261202 and second.seed == 20261202, "%s : la graine doit être conservée." % mode)
		_check(_ids(first.active_deck) != _ids(other.active_deck), "%s : deux graines différentes doivent changer la donne." % mode)

func _test_invalid_mode() -> void:
	var game = Game.new()
	game.start_game_with_seed("Z9", 20261202)
	_check(game.mode == "A1", "Un mode inconnu doit retomber sur A1.")
	_check(game.player_hand.size() == 18, "Le mode de repli A1 doit distribuer 18 cartes.")

func _test_full_games() -> void:
	for difficulty in ["easy", "normal", "hard"]:
		for mode in LINEUPS:
			var result := _play_full_game(mode, difficulty)
			var label := "%s/%s" % [mode, difficulty]
			if not result["error"].is_empty():
				_check(false, "%s : %s." % [label, result["error"]])
				continue
			var game = result["game"]
			_check(game.finished, "%s : la donne doit se terminer." % label)
			_check(game.trick_number == game.tricks_total(), "%s : %d plis attendus, reçu %d." % [label, game.tricks_total(), game.trick_number])
			_check(game.player_hand.is_empty() and game.ai_hand.is_empty(), "%s : les mains doivent être vides en fin de donne." % label)
			_check(game.current_trick.is_empty(), "%s : aucun pli ne doit rester en cours." % label)
			_check(game.trick_history.size() == game.trick_number, "%s : le journal doit contenir tous les plis." % label)
			_check(game.points["player"] + game.points["ai"] == game.total_points(), "%s : tous les points doivent être distribués." % label)
			_check(game.summary()["score_conserved"], "%s : la conservation des points doit être vérifiée." % label)
			if mode == "B":
				_check(game.draw_pile.is_empty(), "%s : le talon doit être vidé." % label)
			if mode == "A1":
				_check(game.trick_number == 18, "%s : A1 doit jouer 18 plis." % label)

func _play_full_game(mode: String, difficulty: String) -> Dictionary:
	var game = Game.new()
	game.start_game_with_seed(mode, 20261202)
	game.set_difficulty(difficulty)
	var guard := 0
	while not game.finished and guard < 200:
		guard += 1
		if game.current_trick.is_empty():
			if game.leader == "ai":
				if not game.play_ai_card():
					return {"error": "l'IA n'a pas pu entamer (pli %d)" % (game.trick_number + 1)}
			else:
				var lead_legal := Rules.legal_indices(game.player_hand, [])
				var lead_choice := Rules.ai_choose_index(game.player_hand, lead_legal, [])
				if not game.play_card("player", lead_choice):
					return {"error": "le joueur n'a pas pu entamer (pli %d)" % (game.trick_number + 1)}
		else:
			if game.current_trick[0]["player"] == "ai":
				var reply_legal := Rules.legal_indices(game.player_hand, game.current_trick)
				var reply_choice := Rules.ai_choose_index(game.player_hand, reply_legal, game.current_trick)
				if not game.play_card("player", reply_choice):
					return {"error": "le joueur n'a pas pu répondre (pli %d)" % (game.trick_number + 1)}
			else:
				if not game.play_ai_card():
					return {"error": "l'IA n'a pas pu répondre (pli %d)" % (game.trick_number + 1)}
		if game.current_trick.size() == 2:
			if game.resolve_trick().is_empty():
				return {"error": "le pli %d n'a pas pu être résolu" % (game.trick_number + 1)}
	if not game.finished:
		return {"error": "la boucle de jeu n'a pas terminé"}
	return {"game": game, "error": ""}
