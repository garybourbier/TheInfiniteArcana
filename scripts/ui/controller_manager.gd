class_name ControllerManager
extends Node

## Gestionnaire de contrôleurs MIDI pour APC Key 25 + APC40 MK2 (Mission 21)
## Support mapping personnalisé des touches

enum APCKey {
	NOTE_0 = 0,
	NOTE_1 = 1,
	NOTE_2 = 2
}

var apc_key_25_connected := false
var apc40_mk2_connected := false

var _input_map := {}

func _ready() -> void:
	_update_connection_status()

func _update_connection_status() -> void:
	# Vérifie les connexions MIDI
	apc_key_25_connected = Input.is_joy_button_pressed(0) if Input.get_connected_joypads().has(0) else false
	apc40_mk2_connected = Input.is_joy_button_pressed(1) if Input.get_connected_joypads().has(1) else false

func connect_apc_key_25() -> bool:
	## Configure le mapping pour APC Key 25
	if not Input.is_joy_axis_exists(0, 0):
		return false

	# Mapping standard pour navigation
	_map_key("play", 0, 60)      # C3 - Play
	_map_key("select", 0, 61)    # C#3 - Select
	_map_key("back", 0, 62)       # D3 - Back
	_map_key("menu", 0, 63)      # D#3 - Menu
	_map_key("up", 0, 72)         # E4 - Up
	_map_key("down", 0, 74)       # F#4 - Down
	_map_key("left", 0, 75)       # G4 - Left
	_map_key("right", 0, 76)      # G#4 - Right
	_map_key("shoot", 0, 81)      # C#5 - Shoot
	_map_key("action", 0, 82)     # D5 - Action

	apc_key_25_connected = true
	return true

func connect_apc40_mk2() -> bool:
	## Configure le mapping pour APC40 MK2
	if not Input.is_joy_button_exists(1, 0):
		return false

	# Mapping pour tableau de bord
	_map_key("pad_00", 1, 0)
	_map_key("pad_01", 1, 1)
	_map_key("pad_02", 1, 2)
	_map_key("pad_03", 1, 3)
	_map_key("pad_04", 1, 4)
	_map_key("pad_05", 1, 5)
	_map_key("pad_06", 1, 6)
	_map_key("pad_07", 1, 7)
	_map_key("pad_10", 1, 8)
	_map_key("pad_11", 1, 9)
	_map_key("pad_12", 1, 10)
	_map_key("pad_13", 1, 11)
	_map_key("pad_14", 1, 12)
	_map_key("pad_15", 1, 13)

	apc40_mk2_connected = true
	return true

func _map_key(action: String, device: int, midi_note: int) -> void:
	key := "%s_%d_%d" % [action, device, midi_note]
	_input_map[action] = key

func is_pressed(action: String) -> bool:
	## Vérifie si une action est enfoncée
	var key := _input_map.get(action, "")
	if key == "":
		return false
	return Input.is_action_pressed(key)

func get_mapped_note(action: String) -> int:
	## Retourne le numéro de note MIDI mappé
	return _input_map.get(action, -1)

func disconnect_controllers() -> void:
	apc_key_25_connected = false
	apc40_mk2_connected = false
	_input_map.clear()

func get_status() -> Dictionary:
	return {
		"apc_key_25": apc_key_25_connected,
		"apc40_mk2": apc40_mk2_connected,
		"mapped_actions": _input_map.keys()
	}