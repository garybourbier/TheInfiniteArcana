class_name ThemeManager
extends RefCounted

## Thème courant du jeu (mission 0019). Les valeurs sont statiques : l'écran qui
## dessine la table lit la palette ici, sans avoir à transporter l'objet Mod.
## Les assets sont des chemins (res://, user://) que l'appelant charge lui-même :
## un thème ne peut donc pas installer une scène ou un script à la place du jeu.

static var current_theme := "default"
static var _colors: Dictionary = {}
static var _assets: Dictionary = {}
static var _sounds: Dictionary = {}
static var _font := ""

static func apply_theme(mod) -> bool:
	if mod == null or not mod.has_method("get_id") or not mod.has_method("get_type"):
		push_error("ThemeManager : mod invalide")
		return false
	if str(mod.get_type()) != "theme":
		push_warning("ThemeManager : %s n'est pas un thème" % mod.get_id())
		return false
	_colors = mod.get_colors()
	_assets = (mod.get_assets() as Dictionary).duplicate(true)
	_sounds = mod.get_sounds() if mod.has_method("get_sounds") else {}
	_font = str(mod.get_font()) if mod.has_method("get_font") else ""
	current_theme = str(mod.get_id())
	return true

static func get_current_theme() -> String:
	return current_theme

static func get_colors() -> Dictionary:
	return _colors.duplicate()

static func get_color(name: String, fallback := Color.TRANSPARENT) -> Color:
	return _colors.get(name, fallback)

static func get_asset(name: String) -> String:
	return str(_assets.get(name, ""))

static func get_sound(name: String) -> String:
	return str(_sounds.get(name, ""))

static func get_font() -> String:
	return _font

static func reset() -> void:
	current_theme = "default"
	_colors = {}
	_assets = {}
	_sounds = {}
	_font = ""
