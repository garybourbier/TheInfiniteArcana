extends Node

@export var draw_duration := 0.6
@export var player_hand_area: Control
@export var ai_hand_area: Control
@export var draw_pile_position: Vector2
@export var player_draw_sound: AudioStream
@export var ai_draw_sound: AudioStream
@export var talon_empty_sound: AudioStream

func animate_draw(hand: Array, is_player: bool) -> void:
	var card := preload("res://scenes/card.tscn").instantiate()
	card.position = draw_pile_position
	add_child(card)
	
	var target_area := player_hand_area if is_player else ai_hand_area
	var tween := create_tween()
	tween.set_duration(draw_duration)
	
	# Trajectoire courbe vers la main
	var start_pos := card.position
	var end_pos := target_area.position + Vector2(randf_range(-50, 50), randf_range(-30, 30))
	
	# Rotation légère pendant le vol
	card.rotation = deg_to_rad(randf_range(-15, 15))
	
	tween.tween_property(card, "position", end_pos, draw_duration)
	tween.tween_property(card, "rotation", 0.0, draw_duration)
	
	# Effet de pop à l'arrivée
	if is_player:
		tween.tween_property(card, "scale", Vector2(1.1, 1.1), draw_duration * 0.3)
		tween.tween_property(card, "scale", Vector2(1.0, 1.0), draw_duration * 0.7)
	
	# Jouer le son
	var sound := player_draw_sound if is_player else ai_draw_sound
	var audio_player := AudioStreamPlayer.new()
	audio_player.stream = sound
	add_child(audio_player)
	audio_player.play()
	
	# Supprimer la carte après l'animation
	await tween.finished
	card.queue_free()

func play_talon_empty_sound() -> void:
	var audio_player := AudioStreamPlayer.new()
	audio_player.stream = talon_empty_sound
	add_child(audio_player)
	audio_player.play()