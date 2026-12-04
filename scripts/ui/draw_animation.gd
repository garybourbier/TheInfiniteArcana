extends Node

## Animation de pioche (mission 0016).
##
## Une carte part de la pioche et rejoint la main sur une trajectoire courbe,
## avec une rotation qui se redresse et un « pop » d'échelle à l'arrivée. Le
## Tween est en ease-out back, ce qui donne un léger dépassement avant de se
## poser — le mouvement respire au lieu de s'arrêter net.

const Easing = preload("res://scripts/ui/easing.gd")

const CARD_SCENE_PATH := "res://scenes/ui/card.tscn"
const TRACKS := ["position", "scale", "rotation"]

@export var draw_duration := 0.5
@export var player_hand_area: Control
@export var ai_hand_area: Control
@export var draw_pile_position := Vector2(1280, 450)
@export var player_draw_sound: AudioStream
@export var ai_draw_sound: AudioStream
@export var talon_empty_sound: AudioStream

var _draw_tween: Tween


## Mission 0015 : `accessibility/reduced_motion` (project.godot) coupe
## l'animation de pioche sans changer le déroulé du jeu.
static func effective_duration(base: float) -> float:
	if ProjectSettings.get_setting("accessibility/reduced_motion", false):
		return 0.0
	return base


## Tween de la pioche en cours (null tant qu'aucune carte n'est partie).
func get_draw_tween() -> Tween:
	return _draw_tween if _draw_tween != null and _draw_tween.is_valid() else null


func has_track(property: String) -> bool:
	return TRACKS.has(property)


## Courbe visée par l'animation (constantes nommées comme la fiche).
func get_ease_type() -> int:
	return Easing.EASE_OUT_BACK


func get_ease_name() -> String:
	return Easing.name_of(get_ease_type())


## Courbe réellement confiée au Tween de Godot.
func get_tween_ease() -> int:
	return Tween.EASE_OUT


func get_tween_transition() -> int:
	return Tween.TRANS_BACK


func get_duration() -> float:
	return effective_duration(draw_duration)


func animate_draw(hand: Array, is_player: bool) -> void:
	var card_scene: PackedScene = load(CARD_SCENE_PATH)
	if card_scene == null:
		push_warning("animate_draw : %s absent, animation ignorée" % CARD_SCENE_PATH)
		return
	var duration := get_duration()
	var card: Control = card_scene.instantiate()
	card.position = draw_pile_position
	add_child(card)
	if card.has_method("show_face_down"):
		card.show_face_down()

	var target_area: Control = player_hand_area if is_player else ai_hand_area
	var base_target := target_area.position if target_area != null else draw_pile_position + Vector2(0, 240)
	var end_pos := base_target + Vector2(randf_range(-50, 50), randf_range(-30, 30))
	card.rotation = deg_to_rad(randf_range(-15, 15))

	var tween := _new_tween()
	_draw_tween = tween
	tween.tween_property(card, "position", end_pos, duration)
	tween.tween_property(card, "rotation", 0.0, duration)
	tween.tween_property(card, "scale", Vector2(1.1, 1.1), duration * 0.6)

	_play_sound(player_draw_sound if is_player else ai_draw_sound)
	if duration <= 0.0:
		card.queue_free()
		return
	await tween.finished
	card.queue_free()


func play_talon_empty_sound() -> void:
	_play_sound(talon_empty_sound)


func _new_tween() -> Tween:
	var tween := create_tween()
	tween.set_parallel(true)
	tween.set_ease(Tween.EASE_OUT)
	tween.set_trans(Tween.TRANS_BACK)
	return tween


func _play_sound(stream: AudioStream) -> void:
	if stream == null:
		return
	var audio_player := AudioStreamPlayer.new()
	audio_player.stream = stream
	audio_player.bus = "SFX"
	add_child(audio_player)
	audio_player.finished.connect(audio_player.queue_free)
	audio_player.play()
