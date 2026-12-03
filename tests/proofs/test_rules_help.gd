extends SceneTree

const Controller = preload("res://scripts/ui/game_controller.gd")

func _initialize() -> void:
	var controller_script: GDScript = load("res://scripts/ui/game_controller.gd")
	if controller_script == null or not controller_script.can_instantiate():
		fail("scripts/ui/game_controller.gd ne compile pas.")
		return

	var controller: Control = Controller.new()
	root.add_child(controller)
	if not controller.is_node_ready():
		controller._ready()

	for method_name in ["rules_help_text", "open_rules_help", "close_rules_help"]:
		if not controller.has_method(method_name):
			_cleanup_and_fail(controller, "Il manque %s() dans scripts/ui/game_controller.gd pour la fenêtre d'aide." % method_name)
			return

	var overlay = controller.get("help_overlay")
	if overlay == null or not (overlay is Control):
		_cleanup_and_fail(controller, "Il manque la propriété help_overlay (Control) dans scripts/ui/game_controller.gd.")
		return
	if overlay.visible:
		_cleanup_and_fail(controller, "La fenêtre d'aide doit être fermée au lancement de la partie.")
		return

	var text: String = str(controller.call("rules_help_text"))
	var lower := text.to_lower()
	var required_tokens := [
		"couleur",
		"couper",
		"surcouper",
		"atout",
		"21",
		"excuse",
		"a1",
		"a2",
		"b",
		"officiel",
		"contrat",
		"91",
		"18 plis",
		"39 plis",
	]
	for token in required_tokens:
		if not lower.contains(token):
			_cleanup_and_fail(controller, "Le texte d'aide doit expliquer '%s'." % token)
			return
	if not (lower.contains("4,5") or lower.contains("4.5")) or not (lower.contains("0,5") or lower.contains("0.5")):
		_cleanup_and_fail(controller, "Le texte d'aide doit indiquer les valeurs de cartes (0,5 à 4,5 pts).")
		return
	if not (lower.contains("touche") or lower.contains("raccourci") or lower.contains("échap") or lower.contains("echap")):
		_cleanup_and_fail(controller, "Le texte d'aide doit lister les touches disponibles.")
		return
	if not (lower.contains("maison") or lower.contains("prototype") or lower.contains("variante")):
		_cleanup_and_fail(controller, "Le texte d'aide doit distinguer clairement les règles maison du tarot officiel.")
		return

	# Avance d'un coup pour vérifier l'ouverture/fermeture en pleine donne
	var game = controller.game
	game.start_game_with_seed("B", 20261202)
	var legal: Array[int] = game.legal_player_indices()
	if legal.is_empty() or not game.play_card("player", legal[0]):
		_cleanup_and_fail(controller, "Impossible de jouer un coup légal avant d'ouvrir l'aide.")
		return
	var before_mode: String = game.mode
	var before_seed: int = game.seed
	var before_trick_num: int = game.trick_number
	var before_leader: String = game.leader
	var before_player_pts: int = game.points["player"]
	var before_ai_pts: int = game.points["ai"]
	var before_player_hand: Array = game.player_hand.duplicate(true)
	var before_ai_hand: Array = game.ai_hand.duplicate(true)
	var before_draw_pile: Array = game.draw_pile.duplicate(true)
	var before_trick: Array = game.current_trick.duplicate(true)

	controller.call("open_rules_help")
	if not overlay.visible:
		_cleanup_and_fail(controller, "open_rules_help() doit afficher help_overlay.")
		return
	var label = controller.get("help_label")
	if label == null or not (label is Label) or label.text != text:
		_cleanup_and_fail(controller, "help_label doit afficher exactement rules_help_text().")
		return

	controller.call("close_rules_help")
	if overlay.visible:
		_cleanup_and_fail(controller, "close_rules_help() doit fermer help_overlay.")
		return

	if game.mode != before_mode or game.seed != before_seed or game.trick_number != before_trick_num \
		or game.leader != before_leader or game.points["player"] != before_player_pts \
		or game.points["ai"] != before_ai_pts or game.player_hand != before_player_hand \
		or game.ai_hand != before_ai_hand or game.draw_pile != before_draw_pile \
		or game.current_trick != before_trick:
		_cleanup_and_fail(controller, "Ouvrir puis fermer l'aide ne doit jamais modifier l'état de la donne.")
		return

	controller.queue_free()
	print("PASS — aide aux règles accessible sans altérer la donne")
	quit(0)

func _cleanup_and_fail(controller: Node, message: String) -> void:
	if controller != null:
		controller.queue_free()
	fail(message)

func fail(message: String) -> void:
	push_error(message)
	quit(1)
