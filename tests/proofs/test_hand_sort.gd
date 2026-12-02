extends SceneTree
const Game = preload("res://scripts/core/tarot_game.gd")

func _initialize() -> void:
	var game = Game.new()
	game.start_game("A2")
	if not game.has_method("sort_player_hand"):
		fail("Il manque TarotGame.sort_player_hand().")
		return
	game.sort_player_hand()
	var order := {"spades": 0, "hearts": 1, "diamonds": 2, "clubs": 3, "trump": 4, "excuse": 5}
	for i in range(1, game.player_hand.size()):
		var previous: Dictionary = game.player_hand[i - 1]
		var current: Dictionary = game.player_hand[i]
		var previous_suit: int = order[previous["suit"]]
		var current_suit: int = order[current["suit"]]
		if current_suit < previous_suit or (current_suit == previous_suit and int(current["rank"]) < int(previous["rank"])):
			fail("Le tri doit grouper les familles et ordonner les cartes par rang.")
			return
	print("PASS — main triée par famille et rang")
	quit(0)

func fail(message: String) -> void:
	push_error(message)
	quit(1)
