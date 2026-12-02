extends SceneTree
const Game = preload("res://scripts/core/tarot_game.gd")
const Rules = preload("res://scripts/core/tarot_rules.gd")

func _initialize() -> void:
	var game = Game.new()
	game.start_game("A1")
	while not game.finished:
		var who: String = game.leader if game.current_trick.is_empty() else ("ai" if game.current_trick[0]["player"] == "player" else "player")
		var hand: Array = game.player_hand if who == "player" else game.ai_hand
		var selected := Rules.ai_choose_index(hand, Rules.legal_indices(hand, game.current_trick), game.current_trick)
		if not game.play_card(who, selected):
			fail("La partie simulée a rencontré un coup illégal.")
			return
		if game.current_trick.size() == 2:
			game.resolve_trick()
	if not game.has_method("summary"):
		fail("Il manque TarotGame.summary() pour le récapitulatif de donne.")
		return
	var result: Dictionary = game.summary()
	for key in ["mode", "player_points", "ai_points", "player_bouts", "ai_bouts", "winner"]:
		if not result.has(key):
			fail("Le récapitulatif ne contient pas '%s'." % key)
			return
	print("PASS — récapitulatif de donne complet")
	quit(0)

func fail(message: String) -> void:
	push_error(message)
	quit(1)
