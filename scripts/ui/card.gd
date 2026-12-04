extends Control

## Carte animée (mission 0016).
##
## Le prototype n'affichait les cartes que comme des Button statiques. Cette
## scène apporte le « game feel » mesuré par tests/animation_polish_test.gd :
## flip face cachée → face visible, survol qui grossit et s'illumine, pression
## qui s'enfonce, fantôme de glisser, et départ en arc parabolique.
##
## Les animations sont des pistes interpolées maison (anim_track.gd) plutôt que
## des Tween : elles se pilotent image par image avec advance(delta), donc les
## tests headless n'attendent aucune horloge, et interrompre une action revient
## à jeter ses pistes — aucune ne survit à l'annulation.

const Easing = preload("res://scripts/ui/easing.gd")
const AnimTrack = preload("res://scripts/ui/anim_track.gd")
const GLOW_SHADER := preload("res://assets/shaders/card_glow.gdshader")

const CARD_SIZE := Vector2(96, 142)
const HOVER_SCALE := 1.06
const PRESS_SCALE := 0.96
const CARD_FACE := "ded0b5"
const CARD_BACK := "211a2c"
const CARD_BORDER := "bd9652"
const CARD_TEXT := "28202b"
const ACCENT := "e8c982"

signal flip_finished(card_id)

@export var flip_duration := 0.4
@export var travel_duration := 0.4
@export var hover_duration := 0.12

var card_id: Variant = 0
var face_up := false
var flip_angle := 0.0
var glow_amount := 0.0
var base_scale := 1.0
var ghost: Control = null
var ghost_offset := Vector2.ZERO

var _panel: Panel
var _label: Label
var _glow: ColorRect
var _glow_material: ShaderMaterial
var _tracks := {}
var _arc := {}
var _arc_peak_y := 0.0


## Mission 0015 : le mouvement réduit coupe les animations, pas le jeu.
static func effective_duration(base: float) -> float:
	if ProjectSettings.get_setting("accessibility/reduced_motion", false):
		return 0.0
	return base


func _ready() -> void:
	focus_mode = Control.FOCUS_ALL
	_ensure_visuals()
	_refresh_face()
	_apply_visuals()
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)
	focus_entered.connect(_on_focus_entered)
	focus_exited.connect(_on_focus_exited)
	gui_input.connect(_on_gui_input)


func _process(delta: float) -> void:
	advance(delta)


# --- construction visuelle --------------------------------------------------

func _ensure_visuals() -> void:
	if _panel != null:
		return
	if size == Vector2.ZERO:
		size = CARD_SIZE
	_panel = Panel.new()
	_panel.name = "Face"
	_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color(CARD_FACE)
	style.border_color = Color(CARD_BORDER)
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	_panel.add_theme_stylebox_override("panel", style)
	add_child(_panel)

	_glow = ColorRect.new()
	_glow.name = "Glow"
	_glow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glow_material = ShaderMaterial.new()
	_glow_material.shader = GLOW_SHADER
	_glow.material = _glow_material
	add_child(_glow)

	_label = Label.new()
	_label.name = "Title"
	_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.add_theme_font_size_override("font_size", 14)
	add_child(_label)


func _face_text() -> String:
	if typeof(card_id) == TYPE_INT or typeof(card_id) == TYPE_FLOAT:
		return tr("Carte %d") % int(card_id)
	return str(card_id)


func _refresh_face() -> void:
	_ensure_visuals()
	var style := _panel.get_theme_stylebox("panel") as StyleBoxFlat
	style.bg_color = Color(CARD_FACE) if face_up else Color(CARD_BACK)
	style.border_color = Color(CARD_BORDER)
	if face_up:
		_label.text = _face_text()
		_label.add_theme_color_override("font_color", Color(CARD_TEXT))
	else:
		_label.text = tr("✦")
		_label.add_theme_color_override("font_color", Color(ACCENT))


# --- API carte --------------------------------------------------------------

func set_card(value: Variant) -> void:
	card_id = value
	_ensure_visuals()
	_refresh_face()


func show_face_down() -> void:
	_kill("flip")
	face_up = false
	flip_angle = 0.0
	_refresh_face()
	_apply_visuals()


func show_face_up() -> void:
	_kill("flip")
	face_up = true
	flip_angle = PI
	_refresh_face()
	_apply_visuals()


func flip_to_face_up() -> void:
	_ensure_visuals()
	if face_up:
		return
	var duration := effective_duration(flip_duration)
	_track("flip", "flip_angle", flip_angle, PI, duration, Easing.EASE_OUT_QUAD)


func is_face_up() -> bool:
	return face_up


func get_rotation_y() -> float:
	return flip_angle


func get_flip_duration() -> float:
	return flip_duration


func get_glow() -> float:
	return glow_amount


func get_glow_material() -> ShaderMaterial:
	return _glow_material


func is_travelling() -> bool:
	return not _arc.is_empty()


func get_max_height_during_anim() -> float:
	return _arc_peak_y


## Nombre d'animations encore actives (pistes + vol). Zéro = rien ne fuit.
func get_active_tween_count() -> int:
	return _tracks.size() + (0 if _arc.is_empty() else 1)


func get_ghost_offset() -> Vector2:
	return ghost_offset


func get_ghost_position() -> Vector2:
	return ghost.global_position if ghost != null and is_instance_valid(ghost) else Vector2.ZERO


func has_ghost() -> bool:
	return ghost != null and is_instance_valid(ghost) and not ghost.is_queued_for_deletion()


# --- vol en arc -------------------------------------------------------------

## Envoie la carte vers `target` (coordonnées locales au parent) sur un arc
## parabolique. Un flip en cours est conclu proprement au lieu d'être laissé
## à mi-chemin : pas de carte à demi retournée, pas d'échelle écrasée.
func travel_to(target: Vector2, duration: float = -1.0, ease_type: int = Easing.EASE_OUT_QUAD, delay: float = 0.0) -> void:
	_ensure_visuals()
	_settle_flip()
	_kill("position")
	var span := duration if duration >= 0.0 else travel_duration
	span = effective_duration(span)
	var from := position
	var height := clampf(from.distance_to(target) * 0.22, 40.0, 180.0)
	_arc = {
		"from": from,
		"to": target,
		"height": height,
		"duration": maxf(span, 0.0001),
		"ease": ease_type,
		"delay": maxf(delay, 0.0),
		"elapsed": 0.0,
	}
	_arc_peak_y = from.y


## Alias lisible côté mission : jouer la carte vers une position.
func play_to_position(target: Vector2) -> void:
	travel_to(target, travel_duration, Easing.EASE_OUT_QUAD)


# --- micro-interactions -----------------------------------------------------

func _on_mouse_entered() -> void:
	_track("hover", "base_scale", base_scale, HOVER_SCALE, hover_duration, Easing.EASE_OUT_BACK)
	_track("glow", "glow_amount", glow_amount, 1.0, hover_duration, Easing.EASE_OUT_QUAD)


func _on_mouse_exited() -> void:
	_track("hover", "base_scale", base_scale, 1.0, hover_duration, Easing.EASE_OUT_QUAD)
	_track("glow", "glow_amount", glow_amount, 0.0, hover_duration, Easing.EASE_OUT_QUAD)


func _on_focus_entered() -> void:
	_track("glow", "glow_amount", glow_amount, 1.0, hover_duration, Easing.EASE_OUT_QUAD)


func _on_focus_exited() -> void:
	_track("glow", "glow_amount", glow_amount, 0.0, hover_duration, Easing.EASE_OUT_QUAD)


func _on_gui_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton):
		return
	var button := event as InputEventMouseButton
	if button.button_index != MOUSE_BUTTON_LEFT:
		return
	if button.pressed:
		_kill("hover")
		base_scale = PRESS_SCALE
		_apply_visuals()
	else:
		_track("hover", "base_scale", base_scale, HOVER_SCALE if _is_pointed() else 1.0, hover_duration, Easing.EASE_OUT_BACK)


func _is_pointed() -> bool:
	return Rect2(Vector2.ZERO, size).has_point(get_local_mouse_position())


func _on_drag_start(global_point: Vector2 = Vector2.ZERO) -> void:
	_ensure_visuals()
	if ghost != null and is_instance_valid(ghost):
		ghost.queue_free()
	ghost_offset = Vector2.ZERO
	ghost = ColorRect.new()
	ghost.name = "Ghost"
	ghost.size = size
	ghost.color = Color(1.0, 1.0, 1.0, 0.55)
	ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var host: Node = get_parent()
	if host == null:
		host = self
	host.add_child(ghost)
	ghost.global_position = global_point - size * 0.5 + ghost_offset
	modulate = Color(1.0, 1.0, 1.0, 0.6)


func drag_to(global_point: Vector2) -> void:
	if not has_ghost():
		return
	ghost.global_position = global_point - size * 0.5 + ghost_offset


func _on_drag_end() -> void:
	if ghost != null and is_instance_valid(ghost):
		ghost.queue_free()
	ghost = null
	modulate = Color(1.0, 1.0, 1.0, 1.0)


# --- moteur d'animation -----------------------------------------------------

func advance(delta: float) -> void:
	_step_tracks(delta)
	_step_arc(delta)
	_apply_visuals()


func _track(name: String, property: String, from: Variant, to: Variant, duration: float, ease_type: int) -> void:
	_tracks[name] = {
		"track": AnimTrack.new(from, to, duration, ease_type),
		"property": property,
	}


func _kill(name: String) -> void:
	_tracks.erase(name)


## Conclut un flip interrompu pour que la carte reste cohérente.
func _settle_flip() -> void:
	if not _tracks.has("flip"):
		return
	_tracks.erase("flip")
	flip_angle = PI
	face_up = true
	_refresh_face()


func cancel_animations() -> void:
	_tracks.clear()
	_arc.clear()
	base_scale = 1.0
	glow_amount = 0.0
	_apply_visuals()


func _step_tracks(delta: float) -> void:
	for name in _tracks.keys():
		var entry: Dictionary = _tracks[name]
		var track = entry["track"]
		track.step(delta)
		var property: String = entry["property"]
		match property:
			"base_scale":
				base_scale = float(track.value())
			"glow_amount":
				glow_amount = float(track.value())
			"flip_angle":
				flip_angle = float(track.value())
		if track.finished:
			_tracks.erase(name)
			if property == "flip_angle":
				flip_angle = PI
				face_up = true
				_refresh_face()
				flip_finished.emit(card_id)


func _step_arc(delta: float) -> void:
	if _arc.is_empty():
		return
	_arc["elapsed"] = float(_arc["elapsed"]) + delta
	var local := float(_arc["elapsed"]) - float(_arc["delay"])
	if local < 0.0:
		return
	var span := float(_arc["duration"])
	var t := clampf(local / span, 0.0, 1.0)
	var eased: float = Easing.apply(int(_arc["ease"]), t)
	var point: Vector2 = (_arc["from"] as Vector2).lerp(_arc["to"], eased)
	point.y -= float(_arc["height"]) * 4.0 * t * (1.0 - t)
	position = point
	_arc_peak_y = minf(_arc_peak_y, position.y)
	if t >= 1.0:
		position = _arc["to"]
		_arc.clear()


func _apply_visuals() -> void:
	scale = Vector2(base_scale * maxf(absf(cos(flip_angle)), 0.02), base_scale)
	if _glow_material != null:
		_glow_material.set_shader_parameter("glow_amount", glow_amount)
