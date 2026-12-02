extends SceneTree
const Game = preload("res://scripts/core/tarot_game.gd")

func _initialize() -> void:
	var game = Game.new()
	game.start_game("A1")
	if not game.has_method("set_difficulty"):
		fail("Il manque TarotGame.set_difficulty(level).")
		return
	for level in ["easy", "normal", "hard"]:
		game.set_difficulty(level)
		if game.difficulty != level:
			fail("Le niveau %s n'est pas conservé." % level)
			return
	print("PASS — niveaux de difficulté sélectionnables")
	quit(0)

func fail(message: String) -> void:
	push_error(message)
	quit(1)
