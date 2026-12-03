extends SceneTree
const Game = preload("res://scripts/core/tarot_game.gd")
const Rules = preload("res://scripts/core/tarot_rules.gd")

func _initialize() -> void:
	var game_script: GDScript = load("res://scripts/core/tarot_game.gd")
	var rules_script: GDScript = load("res://scripts/core/tarot_rules.gd")
	if game_script == null or not game_script.can_instantiate() or rules_script == null or not rules_script.can_instantiate():
		fail("Le moteur de jeu ou les règles ne compilent pas.")
		return
	var game = Game.new()
	if not game.has_method("set_difficulty"):
		fail("Il manque TarotGame.set_difficulty(level).")
		return
	for level in ["easy", "normal", "hard"]:
		var first_run := _simulate(level, "A1")
		var replay := _simulate(level, "A1")
		if first_run.is_empty():
			fail("La partie %s n'a pas fini légalement." % level)
			return
		if first_run != replay:
			fail("La graine ne reproduit pas les coups de l'IA %s." % level)
			return
	
	# Test Mode B
	for level in ["easy", "normal", "hard"]:
		var first_run := _simulate(level, "B")
		var replay := _simulate(level, "B")
		if first_run.is_empty():
			fail("La partie Mode B %s n'a pas fini légalement." % level)
			return
		if first_run != replay:
			fail("La graine ne reproduit pas les coups de l'IA Mode B %s." % level)
			return

	print("PASS — niveaux de difficulté sélectionnables (A1 et B)")
	quit(0)

func _simulate(level: String, mode: String = "A1") -> String:
	var game = Game.new()
	game.start_game_with_seed(mode, 20261202)
	game.set_difficulty(level)
	var transcript := ""
	var guard := 0
	while not game.finished and guard < 200:
		guard += 1
		if game.current_trick.is_empty():
			if game.leader == "ai":
				if not game.play_ai_card(): return ""
			else:
				var lead_legal := Rules.legal_indices(game.player_hand, [])
				# On simule un joueur humain qui joue la plus petite carte possible pour la reproductibilité
				var lead_choice := -1
				if not lead_legal.is_empty():
					lead_choice = lead_legal[0]
				if lead_choice == -1 or not game.play_card("player", lead_choice): return ""
		else:
			if game.current_trick[0]["player"] == "ai":
				var reply_legal := Rules.legal_indices(game.player_hand, game.current_trick)
				var reply_choice := Rules.ai_choose_index(game.player_hand, reply_legal, game.current_trick)
				if not game.play_card("player", reply_choice): return ""
			else:
				if not game.play_ai_card(): return ""
		for play in game.current_trick:
			transcript += "%s:%s;" % [play["player"], play["card"]["id"]]
		if game.current_trick.size() == 2:
			game.resolve_trick()
	if not game.finished or game.points.player + game.points.ai != game.total_points():
		return ""
	return "%s|%d|%d" % [transcript, game.points.player, game.points.ai]

func fail(message: String) -> void:
	push_error(message)
	quit(1)
