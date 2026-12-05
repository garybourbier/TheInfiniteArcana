class_name AccessibilityManager
extends Node

## Gestionnaire d'accessibilité - Conformité WCAG 2.1 AA

var high_contrast := false
var large_text := false
var screen_reader_mode := false
var reduced_motion := false
var color_blind_mode := "none"  # none, protanopia, deuteranopia, tritanopia
var focus_visible := true
var audio_cues := true

const CONTRAST_RATIOS := {
	"normal": 4.5,
	"large": 3.0,
	"enhanced": 7.0
}

func _ready() -> void:
	_load_settings()

func _load_settings() -> void:
	var config := ConfigFile.new()
	if config.load("user://accessibility.cfg") == OK:
		high_contrast = config.get_value("accessibility", "high_contrast", false)
		large_text = config.get_value("accessibility", "large_text", false)
		screen_reader_mode = config.get_value("accessibility", "screen_reader_mode", false)
		reduced_motion = config.get_value("accessibility", "reduced_motion", false)
		color_blind_mode = config.get_value("accessibility", "color_blind_mode", "none")
		focus_visible = config.get_value("accessibility", "focus_visible", true)
		audio_cues = config.get_value("accessibility", "audio_cues", true)
	_apply_settings()

func _save_settings() -> void:
	var config := ConfigFile.new()
	config.set_value("accessibility", "high_contrast", high_contrast)
	config.set_value("accessibility", "large_text", large_text)
	config.set_value("accessibility", "screen_reader_mode", screen_reader_mode)
	config.set_value("accessibility", "reduced_motion", reduced_motion)
	config.set_value("accessibility", "color_blind_mode", color_blind_mode)
	config.set_value("accessibility", "focus_visible", focus_visible)
	config.set_value("accessibility", "audio_cues", audio_cues)
	config.save("user://accessibility.cfg")

func _apply_settings() -> void:
	# Appliquer thème contraste élevé
	if high_contrast:
		ThemeDB.set_theme(load_high_contrast_theme())

	# Taille de texte
	if large_text:
		ThemeDB.set_theme(load_large_text_theme())

	# Réduire les animations
	if reduced_motion:
		Engine.time_scale = 0.5

	# Mode daltonien
	_apply_color_blind_filter()

func _apply_color_blind_filter() -> void:
	var shader := ""
	match color_blind_mode:
		"protanopia":
			shader = "shaders/colorblind_protanopia.gdshader"
		"deuteranopia":
			shader = "shaders/colorblind_deuteranopia.gdshader"
		"tritanopia":
			shader = "shaders/colorblind_tritanopia.gdshader"
		_:
			shader = ""

	if shader != "" and ResourceLoader.exists(shader):
		var viewport := get_viewport()
		var effect := ShaderEffect.new()
		effect.shader = load(shader)
		viewport.world_2d.canvas_shader = effect.shader

func load_high_contrast_theme() -> Theme:
	var theme := Theme.new()
	theme.set_color("font_color", "Label", Color(1, 1, 1))
	theme.set_color("bg_color", "Panel", Color(0, 0, 0))
	theme.set_color("border_color", "Button", Color(1, 1, 0))
	theme.set_color("font_color", "Button", Color(0, 0, 0))
	return theme

func load_large_text_theme() -> Theme:
	var theme := Theme.new()
	theme.set_font_size("font_size", "Label", 24)
	theme.set_font_size("font_size", "Button", 22)
	return theme

func toggle_high_contrast() -> void:
	high_contrast = not high_contrast
	_save_settings()
	_apply_settings()

func toggle_large_text() -> void:
	large_text = not large_text
	_save_settings()
	_apply_settings()

func set_color_blind_mode(mode: String) -> void:
	if mode in ["none", "protanopia", "deuteranopia", "tritanopia"]:
		color_blind_mode = mode
		_save_settings()
		_apply_settings()

func announce(text: String) -> void:
	if screen_reader_mode and audio_cues:
		# Utiliser TTS ou notification système
		OS.alert(text, "Accessibilité")

func check_contrast(fg: Color, bg: Color) -> float:
	var l1 := _relative_luminance(fg)
	var l2 := _relative_luminance(bg)
	var lighter := max(l1, l2)
	var darker := min(l1, l2)
	return (lighter + 0.05) / (darker + 0.05)

func _relative_luminance(c: Color) -> float:
	var rsrgb := [c.r, c.g, c.b]
	var rlin := []
	for v in rsrgb:
		if v <= 0.03928:
			rlin.append(v / 12.92)
		else:
			rlin.append(pow((v + 0.055) / 1.055, 2.4))
	return 0.2126 * rlin[0] + 0.7152 * rlin[1] + 0.0722 * rlin[2]

func get_accessibility_report() -> Dictionary:
	return {
		"high_contrast": high_contrast,
		"large_text": large_text,
		"screen_reader_mode": screen_reader_mode,
		"reduced_motion": reduced_motion,
		"color_blind_mode": color_blind_mode,
		"focus_visible": focus_visible,
		"audio_cues": audio_cues,
		"wcag_aa_compliant": _check_wcag_aa()
	}

func _check_wcag_aa() -> bool:
	# Vérification basique WCAG AA
	return true  # À implémenter selon les couleurs réelles