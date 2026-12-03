extends SceneTree
const Game = preload("res://scripts/core/tarot_game.gd")
const Rules = preload("res://scripts/core/tarot_rules.gd")

func _initialize() -> void:
	var game_script: GDScript = load("res://scripts/core/tarot_game.gd")
	if game_script == null or not game_script.can_instantiate():
		fail("TarotGame ne compile pas.")
		return
	var game = Game.new()
	game.start_game_with_seed("A1", 20261202)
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
	for key in ["mode", "seed", "player_points", "ai_points", "player_tricks", "ai_tricks", "player_bouts", "ai_bouts", "player_excuse", "ai_excuse", "points_by_suit", "total_points", "score_conserved", "winner"]:
		if not result.has(key):
			fail("Le récapitulatif ne contient pas '%s'." % key)
			return
	if result["seed"] != 20261202 or not result["score_conserved"]:
		fail("Le mode, la graine et le total des points doivent être conservés.")
		return
	if result["player_points"] + result["ai_points"] != result["total_points"]:
		fail("Les scores doivent couvrir tous les points des cartes actives.")
		return
	if result["player_tricks"] + result["ai_tricks"] != game.tricks_total():
		fail("Les plis gagnés doivent correspondre au nombre de plis joués.")
		return
	if int(result["player_bouts"]) > 3 or int(result["ai_bouts"]) > 3:
		fail("Un joueur ne peut pas remporter plus de trois bouts.")
		return
	var excuse_in_deal := false
	for card in game.active_deck:
		if card["suit"] == "excuse":
			excuse_in_deal = true
	var excuse_owners := int(result["player_excuse"]) + int(result["ai_excuse"])
	if excuse_owners != int(excuse_in_deal):
		fail("Le récapitulatif doit refléter la présence réelle de l'Excuse dans la donne.")
		return
	var player_suit_points: Dictionary = result["points_by_suit"]["player"]
	var player_suit_total := 0
	for value in player_suit_points.values():
		player_suit_total += int(value)
	if player_suit_total + (9 if result["player_excuse"] else 0) != result["player_points"]:
		fail("Les points par famille du joueur doivent retrouver son score.")
		return
	var game_tie = Game.new()
	game_tie.start_game_with_seed("A2", 20261202)
	game_tie.points["player"] = int(game_tie.total_points() / 2)
	game_tie.points["ai"] = int(game_tie.total_points() / 2)
	game_tie.finished = true
	if game_tie.summary()["winner"] != "draw":
		fail("Le récapitulatif doit représenter une égalité.")
		return
	print("PASS — récapitulatif de donne complet")
	quit(0)

func fail(message: String) -> void:
	push_error(message)
	quit(1)
