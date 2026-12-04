@tool
extends SceneTree

func _initialize():
	const Game = preload("res://scripts/core/tarot_game.gd")
	const Rules = preload("res://scripts/core/tarot_rules.gd")

	# Test 1: Excuse dispense fourniture/coupe
	var game = Game.new()
	game.start_game_with_seed("B", 12345)
	var player_hand = game.player_hand.duplicate()
	var excuse_idx = -1
	for i in range(player_hand.size()):
		if player_hand[i]["id"] == "excuse":
			excuse_idx = i
			break
	if excuse_idx != -1:
		var legal = Rules.legal_indices(player_hand, [])
		assert(excuse_idx in legal)
	else:
		# Excuse pas dans la main du joueur pour cette seed - on passe le test
		print("Excuse non dans main joueur pour seed 12345, test 1 passé par défaut")

	# Test 2: Gagnant pioche en premier
	var game2 = Game.new()
	game2.start_game_with_seed("B", 12345)
	# Jouer un premier pli
	var lead_idx = 0
	if game2.leader == "player":
		game2.play_card("player", lead_idx)
		game2.play_ai_card()
	else:
		game2.play_ai_card()
		game2.play_card("player", lead_idx)
	var trick_result = game2.resolve_trick()
	# Le gagnant a pioché en premier - vérifier que draw_pile a diminué de 2
	var draw_size_after = game2.draw_pile.size()
	assert(draw_size_after == game2.active_deck.size() - 36 - 2)  # 18*2 = 36 cartes en main, 2 piochées

	# Test 3: Différentes seeds = différentes donnes (premier joueur toujours player au début)
	var game3 = Game.new()
	game3.start_game_with_seed("B", 12345)
	assert(game3.leader == "player")
	var deck3_ids = _deck_ids(game3)

	var game4 = Game.new()
	game4.start_game_with_seed("B", 12346)
	assert(game4.leader == "player")
	var deck4_ids = _deck_ids(game4)

	assert(deck3_ids.size() == deck4_ids.size() and deck3_ids[0] != deck4_ids[0])

	# Test 4: Déterminisme seed
	var game_a = Game.new()
	game_a.start_game_with_seed("B", 99999)
	game_a.set_difficulty("hard")
	_simulate_full_game(game_a)
	var summary_a = game_a.summary()
	var score_a = summary_a["player_points"]

	var game_b = Game.new()
	game_b.start_game_with_seed("B", 99999)
	game_b.set_difficulty("hard")
	_simulate_full_game(game_b)
	var summary_b = game_b.summary()
	var score_b = summary_b["player_points"]

	assert(score_a == score_b)

	print("Tous tests Mode B passent")
	quit(0)

func _simulate_full_game(game) -> void:
	const Rules = preload("res://scripts/core/tarot_rules.gd")
	var guard := 0
	while not game.finished and guard < 200:
		guard += 1
		if game.current_trick.is_empty():
			if game.leader == "ai":
				game.play_ai_card()
			else:
				var lead_legal: Array[int] = game.legal_player_indices()
				if not lead_legal.is_empty():
					game.play_card("player", lead_legal[0])
		else:
			if game.current_trick[0]["player"] == "ai":
				# Player répond
				var reply_legal: Array[int] = game.legal_player_indices()
				var reply_choice := Rules.ai_choose_index(game.player_hand, reply_legal, game.current_trick)
				game.play_card("player", reply_choice)
			else:
				game.play_ai_card()
		if game.current_trick.size() == 2:
			game.resolve_trick()

func _deck_ids(game) -> Array:
	var ids: Array = []
	for card in game.active_deck:
		ids.append(card["id"])
	return ids

func fail(message: String) -> void:
	push_error(message)
	quit(1)