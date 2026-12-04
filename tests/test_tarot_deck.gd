extends SceneTree

const Deck = preload("res://scripts/core/tarot_deck.gd")

# Barème en demi-points des figures d'une couleur.
const SUIT_HONOURS := {14: 9, 13: 7, 12: 5, 11: 3}

var failures: Array[String] = []

func _initialize() -> void:
	var deck_script: GDScript = load("res://scripts/core/tarot_deck.gd")
	if deck_script == null or not deck_script.can_instantiate():
		push_error("TarotDeck ne compile pas.")
		quit(1)
		return
	_test_structure()
	_test_suit_points()
	_test_trump_and_excuse_points()
	_test_total_points()
	_test_points_text()
	if failures.is_empty():
		print("PASS — paquet tarot : 78 cartes, ids uniques, barème, 182 demi-points")
		quit(0)
	else:
		for failure in failures:
			push_error(failure)
		quit(1)

func _check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)

func _by_id(cards: Array) -> Dictionary:
	var by_id := {}
	for card in cards:
		by_id[card["id"]] = card
	return by_id

func _test_structure() -> void:
	var cards := Deck.create_deck()
	_check(cards.size() == 78, "create_deck() doit retourner 78 cartes (reçu %d)." % cards.size())
	var valid_suits := ["spades", "hearts", "diamonds", "clubs", "trump", "excuse"]
	var ids := {}
	for card in cards:
		_check(not ids.has(card["id"]), "Identifiant de carte dupliqué : %s." % card["id"])
		ids[card["id"]] = true
		_check(valid_suits.has(card["suit"]), "Couleur invalide pour %s : %s." % [card["id"], str(card["suit"])])
		_check(not str(card["name"]).is_empty(), "Nom manquant pour %s." % card["id"])
		_check(not str(card["label"]).is_empty(), "Libellé manquant pour %s." % card["id"])
		_check(int(card["points"]) > 0, "Points non positifs pour %s." % card["id"])
	_check(ids.size() == 78, "Les 78 cartes doivent avoir des identifiants uniques (reçu %d)." % ids.size())
	for suit in Deck.SUITS:
		var count := 0
		for card in cards:
			if card["suit"] == suit:
				count += 1
		_check(count == 14, "La couleur %s doit compter 14 cartes (reçu %d)." % [suit, count])
	var trumps := 0
	var excused := 0
	for card in cards:
		if card["suit"] == "trump":
			trumps += 1
		elif card["suit"] == "excuse":
			excused += 1
	_check(trumps == 21, "Le paquet doit contenir 21 atouts (reçu %d)." % trumps)
	_check(excused == 1, "Le paquet doit contenir exactement une Excuse (reçu %d)." % excused)

func _test_suit_points() -> void:
	var by_id := _by_id(Deck.create_deck())
	for suit in Deck.SUITS:
		for rank in range(1, 15):
			var card: Dictionary = by_id.get("%s_%02d" % [suit, rank], {})
			_check(not card.is_empty(), "Carte manquante : %s_%02d." % [suit, rank])
			if card.is_empty():
				continue
			var expected: int = SUIT_HONOURS.get(rank, 1)
			_check(int(card["points"]) == expected, "%s doit valoir %d demi-point(s), reçu %d." % [card["id"], expected, int(card["points"])])
	# L'As vaut 0,5 pt (1 demi-point) comme les cartes basses : c'est la seule
	# valeur compatible avec le total de 182 demi-points et le règlement FFT.
	_check(int(by_id["spades_01"]["points"]) == 1, "L'As doit valoir 1 demi-point (0,5 pt).")
	_check(int(by_id["spades_14"]["points"]) == 9, "Le Roi doit valoir 9 demi-points (4,5 pts).")
	_check(int(by_id["hearts_13"]["points"]) == 7, "La Dame doit valoir 7 demi-points (3,5 pts).")
	_check(int(by_id["diamonds_12"]["points"]) == 5, "Le Cavalier doit valoir 5 demi-points (2,5 pts).")
	_check(int(by_id["clubs_11"]["points"]) == 3, "Le Valet doit valoir 3 demi-points (1,5 pts).")
	_check(int(by_id["hearts_02"]["points"]) == 1, "Une carte basse doit valoir 1 demi-point (0,5 pt).")

func _test_trump_and_excuse_points() -> void:
	var by_id := _by_id(Deck.create_deck())
	for rank in range(1, 22):
		var card: Dictionary = by_id.get("trump_%02d" % rank, {})
		_check(not card.is_empty(), "Atout manquant : %d." % rank)
		if card.is_empty():
			continue
		var expected := 9 if rank == 1 or rank == 21 else 1
		_check(int(card["points"]) == expected, "Atout %d doit valoir %d demi-point(s), reçu %d." % [rank, expected, int(card["points"])])
	var excuse: Dictionary = by_id.get("excuse", {})
	_check(not excuse.is_empty(), "L'Excuse est absente du paquet.")
	if not excuse.is_empty():
		_check(excuse["suit"] == "excuse", "L'Excuse doit avoir la couleur excuse.")
		_check(int(excuse["rank"]) == 0, "L'Excuse doit avoir le rang 0.")
		_check(int(excuse["points"]) == 9, "L'Excuse doit valoir 9 demi-points (4,5 pts).")

func _test_total_points() -> void:
	var total := 0
	for card in Deck.create_deck():
		total += int(card["points"])
	_check(total == 182, "Le paquet complet doit valoir 182 demi-points (91 pts), reçu %d." % total)

func _test_points_text() -> void:
	_check(Deck.points_text(9) == "4.5", "points_text(9) doit afficher 4.5.")
	_check(Deck.points_text(1) == "0.5", "points_text(1) doit afficher 0.5.")
	_check(Deck.points_text(182) == "91.0", "points_text(182) doit afficher 91.0.")
