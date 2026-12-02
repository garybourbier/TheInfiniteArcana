class_name TarotDeck
extends RefCounted

const SUITS := ["spades", "hearts", "diamonds", "clubs"]
const SUIT_SYMBOLS := {"spades": "♠", "hearts": "♥", "diamonds": "♦", "clubs": "♣"}
const RANK_NAMES := {1: "As", 11: "Valet", 12: "Cavalier", 13: "Dame", 14: "Roi"}

static func create_deck() -> Array[Dictionary]:
	var cards: Array[Dictionary] = []
	for suit in SUITS:
		for rank in range(1, 15):
			cards.append(_card("%s_%02d" % [suit, rank], suit, rank, _rank_name(rank), _points(rank, suit)))
	for rank in range(1, 22):
		cards.append(_card("trump_%02d" % rank, "trump", rank, "Atout %d" % rank, 9 if rank == 1 or rank == 21 else 1))
	cards.append(_card("excuse", "excuse", 0, "Excuse", 9))
	return cards

static func _card(card_id: String, suit: String, rank: int, title: String, points: int) -> Dictionary:
	var symbol: String = str(SUIT_SYMBOLS.get(suit, "✦" if suit == "trump" else "☆"))
	var rank_text := str(rank) if suit == "trump" else title
	return {
		"id": card_id,
		"suit": suit,
		"rank": rank,
		"name": title,
		"label": "%s %s" % [symbol, rank_text],
		"points": points,
	}

static func _rank_name(rank: int) -> String:
	return str(RANK_NAMES.get(rank, rank))

static func _points(rank: int, suit: String) -> int:
	if rank == 14:
		return 9
	if rank == 13:
		return 7
	if rank == 12:
		return 5
	if rank == 11:
		return 3
	return 1

static func points_text(half_points: int) -> String:
	return "%.1f" % (float(half_points) / 2.0)
