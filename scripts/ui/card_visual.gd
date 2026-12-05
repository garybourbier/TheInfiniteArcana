@tool
extends Control

# Card visual script for Godot - implementation using atlas and card definitions

const CARD_DEFINITIONS := "res://assets/cards/card_definitions.json"
const ATLAS := preload("res://assets/cards/atlas_cards.png")

func _ready():
	pass

func get_card_region(card_id: int) -> Rect2:
	# Load card definitions
	var file = FileAccess.open(CARD_DEFINITIONS, FileAccess.READ)
	if file == null:
		push_warning("Could not open card definitions file")
		return Rect2(0, 0, 140, 240)
	
	var content = file.get_as_text()
	file.close()
	
	var json = JSON.new()
	var error = json.parse_string(content)
	if error != OK:
		push_warning("Failed to parse card definitions JSON")
		return Rect2(0, 0, 140, 240)
	
	var data = json.data
	var card_data = data["cards"][str(card_id)]
	if card_data == null:
		push_warning("Card ID " + str(card_id) + " not found in definitions")
		return Rect2(0, 0, 140, 240)
	
	var atlas_data = card_data["atlas"]
	return Rect2(atlas_data["x"], atlas_data["y"], atlas_data["w"], atlas_data["h"])

func get_card_texture(card_id: int) -> TextureRect:
	# This function returns a TextureRect with the correct region from the atlas
	var texture_rect = TextureRect.new()
	texture_rect.texture = ATLAS
	texture_rect.region_rect = get_card_region(card_id)
	return texture_rect

func set_card_visual(card_id: int) -> void:
	# Set the visual representation of a card based on its ID
	pass