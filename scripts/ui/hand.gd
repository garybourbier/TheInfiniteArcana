extends Control

## Main de cartes animées (mission 0016).
##
## La main réelle du prototype est un HBoxContainer de Button ; cette scène sert
## les scènes et les tests d'animation : elle aligne des cartes (card.tscn) et
## sait en envoyer une vers une position cible en arc parabolique.

const CardScene = preload("res://scenes/ui/card.tscn")
const Easing = preload("res://scripts/ui/easing.gd")

const CARD_WIDTH := 96.0
const CARD_GAP := 8.0
const PLAY_DURATION := 0.4

var cards: Array = []


func setup_test_hand(ids: Array) -> void:
	clear_hand()
	for index in ids.size():
		var card: Control = CardScene.instantiate()
		add_child(card)
		card.set_card(ids[index])
		card.show_face_up()
		card.position = Vector2(index * (CARD_WIDTH + CARD_GAP), 0.0)
		cards.append(card)


func clear_hand() -> void:
	for card in cards:
		if is_instance_valid(card):
			card.queue_free()
	cards.clear()


func get_card(index: int) -> Control:
	if index < 0 or index >= cards.size():
		return null
	return cards[index]


## `target` est exprimé en coordonnées écran (comme la zone de pli).
func play_card(index: int, target: Vector2, duration: float = PLAY_DURATION) -> Control:
	var card := get_card(index)
	if card == null:
		return null
	card.travel_to(target - global_position, duration, Easing.EASE_OUT_QUAD)
	return card


## Pilote toutes les cartes d'un coup (tests headless déterministes).
func advance(delta: float) -> void:
	for card in cards:
		if is_instance_valid(card):
			card.advance(delta)
