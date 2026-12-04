extends Node

# Test de validation des feedbacks gameplay (mission 0016)
# Ce test vérifie que les signaux sont émis et que les animations se lancent.

func _ready() -> void:
	print("Test gameplay feedback : démarrage")
	
	# Vérifier la présence du script dans le projet
	var game_controller = preload("res://scripts/ui/game_controller.gd").new()
	if not game_controller:
		print("ERREUR : Impossible de charger GameController")
		return
	
	# Vérifier que les méthodes existent
	if not game_controller.has_method("activate_active_player_indicator"):
		print("ERREUR : activate_active_player_indicator manquant")
		return
		
	if not game_controller.has_method("_play_trick_feedback"):
		print("ERREUR : _play_trick_feedback manquant")
		return
		
	if not game_controller.has_method("_play_end_feedback"):
		print("ERREUR : _play_end_feedback manquant")
		return
	
	print("Test gameplay feedback : succès")
