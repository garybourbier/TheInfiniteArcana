extends Control

## Pli de cartes animées (mission 0016).
##
## Ramasser un pli fait converger les cartes vers le gagnant avec un décalage
## de STAGGER entre elles et une courbe EASE_IN_QUART : le mouvement démarre
## lentement puis s'accélère, ce qui donne le « ramassage » plutôt qu'une
## translation uniforme.

const CardScene = preload("res://scenes/ui/card.tscn")
const Easing = preload("res://scripts/ui/easing.gd")

const STAGGER := 0.05
const COLLECT_DURATION := 0.35
const COLLECT_EASE := Easing.EASE_IN_QUART

var cards: Array = []
var _collecting := false


func set_trick_cards(ids: Array, positions: Array) -> void:
	for card in cards:
		if is_instance_valid(card):
			card.queue_free()
	cards.clear()
	_collecting = false
	var count: int = mini(ids.size(), positions.size())
	for index in count:
		var card: Control = CardScene.instantiate()
		add_child(card)
		card.set_card(ids[index])
		card.show_face_up()
		card.position = (positions[index] as Vector2) - global_position
		cards.append(card)


func get_card(index: int) -> Control:
	if index < 0 or index >= cards.size():
		return null
	return cards[index]


## `winner_pos` est exprimé en coordonnées écran.
func collect_trick(winner_pos: Vector2) -> void:
	_collecting = true
	var target := winner_pos - global_position
	for index in cards.size():
		var card: Control = cards[index]
		card.travel_to(target, COLLECT_DURATION, COLLECT_EASE, index * STAGGER)


func are_all_cards_collected() -> bool:
	if not _collecting:
		return false
	for card in cards:
		if is_instance_valid(card) and card.is_travelling():
			return false
	return true


func get_stagger_delay() -> float:
	return STAGGER


func get_collect_ease() -> int:
	return COLLECT_EASE


func advance(delta: float) -> void:
	for card in cards:
		if is_instance_valid(card):
			card.advance(delta)
