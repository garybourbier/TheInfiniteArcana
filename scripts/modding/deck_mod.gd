extends "res://scripts/modding/mod_base.gd"

## Paquet personnalisé (mission 0019). Le manifeste décrit les cartes à la
## manière d'un jeu de tarot (arcane majeure / mineure, numéro, couleur) :
## on les convertit ici en cartes du moteur (suit "trump" / "excuse" et
## couleurs mineures libres, rank et points), pour que TarotGame puisse jouer
## la donne sans rien changer à ses règles.

const MAJOR_SUIT := "trump"
const EXCUSE_SUIT := "excuse"

var _raw_cards: Array[Dictionary] = []
var _engine_cards: Array[Dictionary] = []

func _init(source_manifest: Dictionary = {}, dir: String = "") -> void:
	super._init(source_manifest, dir)
	var raw = manifest.get("cards", [])
	if raw is Array:
		for entry in raw:
			if entry is Dictionary:
				_raw_cards.append(entry.duplicate(true))
				_engine_cards.append(_to_engine_card(entry, _engine_cards.size()))

func _to_engine_card(entry: Dictionary, index: int) -> Dictionary:
	var arcana := str(entry.get("arcana", ""))
	var raw_suit = entry.get("suit", "")
	var suit := "" if raw_suit == null else str(raw_suit)
	var number := int(entry.get("number", entry.get("rank", index)))
	var rank := number
	var is_major := arcana == "major" or suit == "major" or suit == MAJOR_SUIT or suit == EXCUSE_SUIT
	if is_major:
		# Le Mat (numéro 0) est l'Excuse : elle ne se coupe pas et se garde.
		if number == 0 or suit == EXCUSE_SUIT:
			suit = EXCUSE_SUIT
			rank = 0
		else:
			suit = MAJOR_SUIT
			rank = number
	elif suit.is_empty():
		suit = "minor_%d" % index
	var name := str(entry.get("name", "Carte %d" % index))
	return {
		"id": str(entry.get("id", index)),
		"name": name,
		"label": str(entry.get("label", name)),
		"suit": suit,
		"rank": rank,
		"points": _points_for(suit, rank),
		"image": str(entry.get("image", "")),
		"arcana": "major" if is_major else "minor",
	}

func _points_for(suit: String, rank: int) -> int:
	if suit == EXCUSE_SUIT or suit == MAJOR_SUIT:
		return 9 if rank == 1 or rank == 21 or suit == EXCUSE_SUIT else 1
	match rank:
		14:
			return 9
		13:
			return 7
		12:
			return 5
		11:
			return 3
	return 1

func get_cards() -> Array[Dictionary]:
	return _engine_cards.duplicate(true)

func get_card_count() -> int:
	return _engine_cards.size()

func count_major_arcana() -> int:
	var count := 0
	for card in _engine_cards:
		if card["suit"] == MAJOR_SUIT or card["suit"] == EXCUSE_SUIT:
			count += 1
	return count

func count_minor_arcana() -> int:
	return get_card_count() - count_major_arcana()

## Vrai si les quatre couleurs mineures comptent chacune 14 cartes.
func has_complete_suits() -> bool:
	var counts := {}
	for card in _engine_cards:
		var suit := str(card["suit"])
		if suit == MAJOR_SUIT or suit == EXCUSE_SUIT:
			continue
		counts[suit] = int(counts.get(suit, 0)) + 1
	if counts.size() != 4:
		return false
	for suit in counts:
		if int(counts[suit]) != 14:
			return false
	return true
