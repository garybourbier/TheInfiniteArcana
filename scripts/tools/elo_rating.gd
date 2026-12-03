class_name ELORating
extends RefCounted

## Classement ELO d'un ladder d'IA (mission 0018). Les cotes sont des entiers ;
## un match gagnant/1 défaite transfère exactement K×(1−espérance) et son
## symétrique, donc la somme des deux cotes est conservée.

const K_FACTOR := 32.0
const DEFAULT_RATING := 1000

var ratings: Dictionary = {}
var history: Dictionary = {}

func set_rating(id: String, rating: int) -> void:
	if id.is_empty():
		return
	ratings[id] = rating

func get_rating(id: String) -> int:
	return int(ratings.get(id, DEFAULT_RATING))

func expected_score(rating_a: int, rating_b: int) -> float:
	return 1.0 / (1.0 + pow(10.0, float(rating_b - rating_a) / 400.0))

## `winner` : identifiant du vainqueur, ou "draw".
func record_match(id1: String, id2: String, winner: String) -> void:
	if id1.is_empty() or id2.is_empty() or id1 == id2:
		return
	var rating1 := get_rating(id1)
	var rating2 := get_rating(id2)
	var expected1 := expected_score(rating1, rating2)
	var expected2 := 1.0 - expected1
	var score1 := 1.0 if winner == id1 else (0.5 if winner == "draw" else 0.0)
	var score2 := 1.0 - score1
	var new_rating1 := roundi(float(rating1) + K_FACTOR * (score1 - expected1))
	var new_rating2 := roundi(float(rating2) + K_FACTOR * (score2 - expected2))
	ratings[id1] = new_rating1
	ratings[id2] = new_rating2
	_add_history(id1, id2, new_rating1 - rating1, winner)
	_add_history(id2, id1, new_rating2 - rating2, winner)

func get_history(id: String) -> Array:
	return (history.get(id, []) as Array).duplicate(true)

func get_ratings() -> Dictionary:
	return ratings.duplicate()

func _add_history(id: String, opponent: String, delta: int, winner: String) -> void:
	if not history.has(id):
		history[id] = []
	(history[id] as Array).append({
		"opponent": opponent,
		"winner": winner,
		"delta": delta,
		"rating": get_rating(id),
	})
