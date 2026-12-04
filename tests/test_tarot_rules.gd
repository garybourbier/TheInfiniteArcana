extends SceneTree

const Rules = preload("res://scripts/core/tarot_rules.gd")

var failures: Array[String] = []

func _initialize() -> void:
	var rules_script: GDScript = load("res://scripts/core/tarot_rules.gd")
	if rules_script == null or not rules_script.can_instantiate():
		push_error("TarotRules ne compile pas.")
		quit(1)
		return
	_test_leading()
	_test_follow_suit()
	_test_cut_and_overtrump()
	_test_no_trump_discard()
	_test_trump_led()
	_test_excuse_led()
	_test_excuse_always_legal()
	_test_winner_cases()
	if failures.is_empty():
		print("PASS — règles : coups légaux, fourniture, coupe, surcoupe, Excuse, gagnant du pli")
		quit(0)
	else:
		for failure in failures:
			push_error(failure)
		quit(1)

func _check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)

func _card(suit: String, rank: int, points: int = 1) -> Dictionary:
	return {"suit": suit, "rank": rank, "points": points}

func _trick(cards: Array) -> Array:
	var current_trick := []
	for card in cards:
		current_trick.append({"player": "ai", "card": card})
	return current_trick

func _test_leading() -> void:
	var hand := [_card("spades", 3), _card("hearts", 14, 9), _card("trump", 5), _card("excuse", 0, 9)]
	_check(Rules.legal_indices(hand, []) == [0, 1, 2, 3], "À l'entame, toute la main doit être légale.")
	_check(Rules.legal_indices([], []).is_empty(), "Une main vide ne doit exposer aucun coup légal.")

func _test_follow_suit() -> void:
	var lead := _card("hearts", 12, 5)
	var hand := [_card("hearts", 2), _card("spades", 14, 9), _card("hearts", 9)]
	_check(Rules.legal_indices(hand, _trick([lead])) == [0, 2], "La couleur demandée doit être fournie seule.")
	hand = [_card("hearts", 2)]
	_check(Rules.legal_indices(hand, _trick([lead])) == [0], "Avec une seule carte de la couleur, elle est imposée.")

func _test_cut_and_overtrump() -> void:
	var lead := _card("hearts", 12, 5)
	var hand := [_card("trump", 4), _card("trump", 16), _card("clubs", 2)]
	_check(Rules.legal_indices(hand, _trick([lead])) == [0, 1], "Chicane avec atouts : seule la coupe est légale.")
	# L'adversaire a déjà coupé : il faut surcouper si possible.
	hand = [_card("trump", 5), _card("trump", 12)]
	_check(Rules.legal_indices(hand, _trick([lead, _card("trump", 8)])) == [1], "Il faut surcouper le plus haut atout du pli.")
	# Pas de surcoupe possible : fournir un atout inférieur reste obligatoire.
	hand = [_card("trump", 3), _card("clubs", 2)]
	_check(Rules.legal_indices(hand, _trick([lead, _card("trump", 8)])) == [0], "Sans surcoupe possible, l'atout le plus bas reste jouable.")

func _test_no_trump_discard() -> void:
	var lead := _card("hearts", 12, 5)
	var hand := [_card("clubs", 1), _card("diamonds", 14, 9)]
	_check(Rules.legal_indices(hand, _trick([lead])) == [0, 1], "Sans couleur ni atout, la défausse est libre.")

func _test_trump_led() -> void:
	var lead := _card("trump", 10)
	var hand := [_card("clubs", 2), _card("trump", 4)]
	_check(Rules.legal_indices(hand, _trick([lead])) == [1], "Atout mené : il faut fournir un atout, même inférieur.")
	hand = [_card("trump", 4), _card("trump", 16), _card("clubs", 2)]
	_check(Rules.legal_indices(hand, _trick([lead])) == [1], "Atout mené : la surcoupe est obligatoire si possible.")
	hand = [_card("clubs", 2), _card("hearts", 14, 9)]
	_check(Rules.legal_indices(hand, _trick([lead])) == [0, 1], "Atout mené sans atout : la défausse est libre.")

func _test_excuse_led() -> void:
	var hand := [_card("hearts", 2), _card("clubs", 9), _card("trump", 3)]
	_check(Rules.legal_indices(hand, _trick([_card("excuse", 0, 9)])) == [0, 1, 2], "Sur entame de l'Excuse, la réponse est libre.")

func _test_excuse_always_legal() -> void:
	# L'Excuse est jouable à tout moment et dispense de fournir ou de couper.
	var lead := _card("hearts", 14, 9)
	var hand := [_card("hearts", 2), _card("excuse", 0, 9)]
	_check(Rules.legal_indices(hand, _trick([lead])) == [0, 1], "L'Excuse doit rester légale même en possédant la couleur demandée.")
	hand = [_card("trump", 3), _card("excuse", 0, 9)]
	_check(Rules.legal_indices(hand, _trick([lead])) == [0, 1], "L'Excuse doit dispenser de couper à l'atout.")
	hand = [_card("trump", 4), _card("trump", 16), _card("excuse", 0, 9)]
	_check(Rules.legal_indices(hand, _trick([_card("trump", 10)])) == [1, 2], "L'Excuse doit dispenser de la surcoupe obligatoire.")

func _test_winner_cases() -> void:
	var heart_king := _card("hearts", 14, 9)
	var club_king := _card("clubs", 14, 9)
	var small_trump := _card("trump", 1, 9)
	var excuse := _card("excuse", 0, 9)
	# Atout contre couleur.
	_check(Rules.winner_index(heart_king, small_trump) == 1, "Un atout doit battre une carte de couleur.")
	_check(Rules.winner_index(small_trump, heart_king) == 0, "L'entame à l'atout doit battre une couleur.")
	# Atout supérieur.
	_check(Rules.winner_index(_card("trump", 10), _card("trump", 21, 9)) == 1, "L'atout supérieur doit battre l'atout inférieur.")
	_check(Rules.winner_index(_card("trump", 21, 9), _card("trump", 10)) == 0, "L'atout le plus haut doit l'emporter.")
	# Même couleur.
	_check(Rules.winner_index(_card("spades", 2), _card("spades", 14, 9)) == 1, "À même couleur, le rang supérieur gagne.")
	_check(Rules.winner_index(_card("spades", 14, 9), _card("spades", 2)) == 0, "Le rang inférieur ne doit pas gagner.")
	_check(Rules.winner_index(_card("spades", 7), _card("spades", 7)) == 0, "À rang égal, l'entame (index 0) gagne.")
	# Excuse.
	_check(Rules.winner_index(excuse, heart_king) == 1, "L'Excuse ne doit jamais gagner le pli.")
	_check(Rules.winner_index(heart_king, excuse) == 0, "Jouer l'Excuse en réponse ne doit pas faire perdre le pli.")
	_check(Rules.winner_index(excuse, excuse) == 0, "Deux Excuses doivent laisser le pli au premier joueur.")
	# Couleurs différentes sans atout.
	_check(Rules.winner_index(heart_king, club_king) == 0, "Hors atout et hors couleur suivie, l'entame gagne.")
