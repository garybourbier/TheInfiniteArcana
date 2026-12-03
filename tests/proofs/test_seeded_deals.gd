extends SceneTree
const Game = preload("res://scripts/core/tarot_game.gd")

func _initialize() -> void:
	var game_script: GDScript = load("res://scripts/core/tarot_game.gd")
	if game_script == null or not game_script.can_instantiate():
		fail("TarotGame ne compile pas.")
		return
	var a = Game.new()
	var b = Game.new()
	var c = Game.new()
	if not a.has_method("start_game_with_seed"):
		fail("TarotGame.start_game_with_seed(mode, seed) n'existe pas encore.")
		return
	for mode in ["A1", "A2", "B"]:
		a.start_game_with_seed(mode, 20261202)
		b.start_game_with_seed(mode, 20261202)
		c.start_game_with_seed(mode, 20261203)
		if _deck_ids(a) != _deck_ids(b):
			fail("%s : la même graine doit produire exactement la même donne." % mode)
			return
		if _deck_ids(a) == _deck_ids(c):
			fail("%s : deux graines différentes doivent produire des donnes différentes." % mode)
			return
	print("PASS — donnes A1/A2/B reproductibles")
	quit(0)

func _deck_ids(game) -> Array[String]:
	var ids: Array[String] = []
	for card in game.active_deck:
		ids.append(card["id"])
	return ids

func fail(message: String) -> void:
	push_error(message)
	quit(1)
