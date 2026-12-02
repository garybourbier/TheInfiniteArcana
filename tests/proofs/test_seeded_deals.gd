extends SceneTree
const Game = preload("res://scripts/core/tarot_game.gd")

func _initialize() -> void:
	var a = Game.new()
	var b = Game.new()
	if not a.has_method("start_game_with_seed"):
		fail("TarotGame.start_game_with_seed(mode, seed) n'existe pas encore.")
		return
	a.start_game_with_seed("A1", 20261202)
	b.start_game_with_seed("A1", 20261202)
	var ids_a: Array[String] = []
	var ids_b: Array[String] = []
	for card in a.active_deck: ids_a.append(card["id"])
	for card in b.active_deck: ids_b.append(card["id"])
	if ids_a != ids_b:
		fail("La même graine doit produire exactement la même donne.")
	else:
		print("PASS — donne reproductible")
		quit(0)

func fail(message: String) -> void:
	push_error(message)
	quit(1)
