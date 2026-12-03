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
		game.start_game_with_seed("A1", 20261202)
		game.set_difficulty(level)
		if game.difficulty != level:
			fail("Le niveau %s n'est pas conservé." % level)
			return
		var guard := 0
		while not game.finished and guard < 100:
			guard += 1
			if game.current_trick.is_empty():
				if game.leader == "ai":
					if not game.play_ai_card():
						fail("L'IA %s n'a pas joué son entame." % level)
						return
				else:
					var player_legal := Rules.legal_indices(game.player_hand, [])
					var player_choice := Rules.ai_choose_index(game.player_hand, player_legal, [])
					game.play_card("player", player_choice)
			else:
				if game.current_trick[0]["player"] == "ai":
					var player_legal := Rules.legal_indices(game.player_hand, game.current_trick)
					var player_choice := Rules.ai_choose_index(game.player_hand, player_legal, game.current_trick)
					game.play_card("player", player_choice)
				else:
					if not game.play_ai_card():
						fail("L'IA %s n'a pas répondu légalement." % level)
						return
			if game.current_trick.size() == 2:
				game.resolve_trick()
		if not game.finished or game.points.player + game.points.ai != game.total_points():
			fail("La partie %s ne se termine pas avec un score valide." % level)
			return
	print("PASS — niveaux de difficulté sélectionnables")
	quit(0)

func fail(message: String) -> void:
	push_error(message)
	quit(1)
