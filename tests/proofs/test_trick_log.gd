extends SceneTree

const Game = preload("res://scripts/core/tarot_game.gd")

func _initialize() -> void:
	var game_script: GDScript = load("res://scripts/core/tarot_game.gd")
	if game_script == null or not game_script.can_instantiate():
		fail("TarotGame ne compile pas.")
		return
	var game = Game.new()
	game.start_game_with_seed("A1", 20261202)
	var player_legal: Array[int] = game.legal_player_indices()
	if player_legal.is_empty() or not game.play_card("player", player_legal[0]):
		fail("Le joueur doit pouvoir entamer légalement.")
		return
	if not game.trick_history.is_empty():
		fail("Un pli incomplet ne doit pas entrer dans le journal.")
	if not game.play_ai_card():
		fail("L'IA doit répondre légalement.")
		return
	game.resolve_trick()
	if game.trick_history.size() != 1:
		fail("Le pli résolu doit être enregistré une seule fois.")
		return
	var entry: Dictionary = game.trick_history[0]
	for key in ["number", "leader", "plays", "winner", "points", "score_after"]:
		if not entry.has(key):
			fail("Le journal de pli ne contient pas '%s'." % key)
			return
	if entry["number"] != 1 or entry["plays"].size() != 2:
		fail("Le journal doit enregistrer le numéro et les deux cartes du pli.")
		return
	var exported_json := JSON.stringify(game.export_trick_history())
	if exported_json.contains("ai_hand"):
		fail("L'export ne doit jamais inclure la main cachée de l'IA.")
		return
	var hidden_card: Dictionary = game.ai_hand[0]
	if exported_json.contains(hidden_card["id"]):
		fail("L'export contient une carte encore dans la main cachée de l'IA.")
		return
	if game.summary()["trick_log"].size() != 1:
		fail("Le récapitulatif doit exposer le même journal structuré.")
		return
	print("PASS — journal des plis sans cartes cachées")
	quit(0)

func fail(message: String) -> void:
	push_error(message)
	quit(1)
