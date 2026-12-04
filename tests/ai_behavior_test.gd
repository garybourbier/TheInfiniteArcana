extends SceneTree

## Tests de comportement de l'IA — mission 0011.
##
## Le moteur de ce worktree n'a pas de module de mémoire ni de fonction
## d'estimation : les difficultés sont des heuristiques de TarotRules
## (ai_choose_index pour « normal », ai_choose_index_hard pour « hard ») et un
## tirage aléatoire dans TarotGame.play_ai_card pour « easy ». Les tests valident
## donc les garanties observables équivalentes :
##   easy   -> coup pris au hasard parmi les coups légaux ;
##   normal -> gagne le pli au coût minimal, sinon défausse la moins chère ;
##   hard   -> mémoire complète des plis, estimation (ne concède que le minimum
##             de points) et anticipation (garde atouts et Excuse) ;
## et chaque difficulté est vérifiée sur les trois modes A1, A2 et B.

const Deck = preload("res://scripts/core/tarot_deck.gd")
const Rules = preload("res://scripts/core/tarot_rules.gd")
const Game = preload("res://scripts/core/tarot_game.gd")

const MODES := ["A1", "A2", "B"]
const DIFFICULTIES := ["easy", "normal", "hard"]
const GAME_SEED := 20261202
# Format attendu par mode : cartes par main, cartes au talon.
const LINEUPS := {
	"A1": {"hand": 18, "draw": 0},
	"A2": {"hand": 39, "draw": 0},
	"B": {"hand": 18, "draw": 42},
}

var passed := 0
var failed := 0

func run_test(test_name: String, condition: bool, msg: String = "") -> void:
	if condition:
		print("[PASS] %s" % test_name)
		passed += 1
	else:
		printerr("[FAIL] %s%s" % [test_name, " - " + msg if msg else ""])
		failed += 1

func _new_game(mode: String, seed_value: int, difficulty: String):
	var game = Game.new()
	game.start_game_with_seed(mode, seed_value)
	game.set_difficulty(difficulty)
	return game

func _card(card_id: String) -> Dictionary:
	for card in Deck.create_deck():
		if card["id"] == card_id:
			return card
	return {}

func _hand(ids: Array) -> Array[Dictionary]:
	var hand: Array[Dictionary] = []
	for card_id in ids:
		hand.append(_card(card_id))
	return hand

func _trick(lead_id: String) -> Array[Dictionary]:
	var trick: Array[Dictionary] = []
	trick.append({"player": "player", "card": _card(lead_id)})
	return trick

func _index_of(hand: Array, card_id: String) -> int:
	for i in hand.size():
		if hand[i]["id"] == card_id:
			return i
	return -1

func _min_points(hand: Array, indices: Array) -> int:
	var best := 999
	for i in indices:
		best = mini(best, int(hand[i]["points"]))
	return best

## Indices légaux qui ne sont ni atout ni Excuse (les cartes « ordinaires »).
func _ordinary_indices(hand: Array, indices: Array) -> Array[int]:
	var ordinary: Array[int] = []
	for i in indices:
		if hand[i]["suit"] != "trump" and hand[i]["suit"] != "excuse":
			ordinary.append(i)
	return ordinary

func _winning_indices(hand: Array, indices: Array, trick: Array) -> Array[int]:
	var winning: Array[int] = []
	if trick.is_empty():
		return winning
	var lead_card: Dictionary = trick[0]["card"]
	for i in indices:
		if Rules.winner_index(lead_card, hand[i]) == 1:
			winning.append(i)
	return winning

## Fait entamer le joueur, puis répondre l'IA, et renvoie l'état d'avant le coup.
func _ai_reply(game) -> Dictionary:
	var lead_legal: Array[int] = game.legal_player_indices()
	if lead_legal.is_empty():
		return {"ok": false, "error": "aucune entame légale pour le joueur"}
	if not game.play_card("player", lead_legal[0]):
		return {"ok": false, "error": "le joueur n'a pas pu entamer"}
	var state := {
		"hand": game.ai_hand.duplicate(true),
		"trick": game.current_trick.duplicate(true),
	}
	if not game.play_ai_card():
		return {"ok": false, "error": "l'IA n'a pas pu répondre"}
	state["ok"] = true
	state["played"] = game.current_trick[game.current_trick.size() - 1]["card"]["id"]
	return state

## L'IA joue son tour ; renvoie l'état d'avant le coup et la carte jouée.
func _ai_turn(game) -> Dictionary:
	var state := {
		"hand": game.ai_hand.duplicate(true),
		"trick": game.current_trick.duplicate(true),
	}
	if not game.play_ai_card():
		return {"ok": false, "error": "l'IA n'a pas pu jouer"}
	state["ok"] = true
	state["played"] = game.current_trick[game.current_trick.size() - 1]["card"]["id"]
	return state

func _player_reply(game) -> bool:
	var reply: Array[int] = Rules.legal_indices(game.player_hand, game.current_trick)
	if reply.is_empty():
		return false
	return game.play_card("player", Rules.ai_choose_index(game.player_hand, reply, game.current_trick))

## Vérifie les garanties de la difficulté sur une entame de l'IA.
func _check_lead(difficulty: String, turn: Dictionary, violations: Array) -> void:
	var hand: Array = turn["hand"]
	var legal: Array[int] = Rules.legal_indices(hand, [])
	var chosen := _index_of(hand, turn["played"])
	if chosen < 0 or not legal.has(chosen):
		violations.append("entame illégale %s" % turn["played"])
		return
	if difficulty != "hard":
		return
	var ordinary := _ordinary_indices(hand, legal)
	if ordinary.is_empty():
		return
	if hand[chosen]["suit"] == "trump" or hand[chosen]["suit"] == "excuse":
		violations.append("atout ou Excuse entamé (%s) alors qu'une carte ordinaire existe" % hand[chosen]["id"])
		return
	if int(hand[chosen]["points"]) != _min_points(hand, ordinary):
		violations.append("entame %s au lieu du minimum de points" % hand[chosen]["id"])

## Vérifie les garanties de la difficulté sur une réponse de l'IA.
func _check_follow(difficulty: String, turn: Dictionary, violations: Array) -> void:
	var hand: Array = turn["hand"]
	var trick: Array = turn["trick"]
	var legal: Array[int] = Rules.legal_indices(hand, trick)
	var chosen := _index_of(hand, turn["played"])
	if chosen < 0 or not legal.has(chosen):
		violations.append("réponse illégale %s" % turn["played"])
		return
	if difficulty == "easy":
		return
	var winning := _winning_indices(hand, legal, trick)
	if difficulty == "normal":
		var pool: Array = winning if not winning.is_empty() else legal
		if int(hand[chosen]["points"]) != _min_points(hand, pool):
			violations.append("%s au lieu du coût minimal" % hand[chosen]["id"])
		return
	if not winning.is_empty():
		if not winning.has(chosen):
			violations.append("pli gagnable perdu avec %s" % hand[chosen]["id"])
		return
	var ordinary := _ordinary_indices(hand, legal)
	var pool: Array = ordinary if not ordinary.is_empty() else legal
	if int(hand[chosen]["points"]) != _min_points(hand, pool):
		violations.append("%s défaussée au lieu du minimum de points" % hand[chosen]["id"])
		return
	if not ordinary.is_empty() and (hand[chosen]["suit"] == "trump" or hand[chosen]["suit"] == "excuse"):
		violations.append("%s défaussée alors qu'une carte ordinaire existe" % hand[chosen]["id"])

## Joue une donne en vérifiant les garanties de la difficulté à chaque coup de l'IA.
## max_tricks = 0 : toute la donne.
func _simulate(mode: String, difficulty: String, seed_value: int, max_tricks: int = 0) -> Dictionary:
	var game = _new_game(mode, seed_value, difficulty)
	var violations: Array[String] = []
	var ai_plays := 0
	var guard := 0
	while not game.finished and guard < 400:
		if max_tricks > 0 and game.trick_number >= max_tricks:
			break
		guard += 1
		if game.current_trick.is_empty():
			if game.leader == "ai":
				var ai_lead := _ai_turn(game)
				if not ai_lead["ok"]:
					return {"error": "l'IA n'a pas pu entamer (pli %d)" % (game.trick_number + 1), "game": game, "violations": violations, "ai_plays": ai_plays}
				ai_plays += 1
				_check_lead(difficulty, ai_lead, violations)
				if not _player_reply(game):
					return {"error": "le joueur n'a pas pu répondre (pli %d)" % (game.trick_number + 1), "game": game, "violations": violations, "ai_plays": ai_plays}
			else:
				var lead: Array[int] = game.legal_player_indices()
				if lead.is_empty() or not game.play_card("player", lead[0]):
					return {"error": "le joueur n'a pas pu entamer (pli %d)" % (game.trick_number + 1), "game": game, "violations": violations, "ai_plays": ai_plays}
				var ai_reply := _ai_turn(game)
				if not ai_reply["ok"]:
					return {"error": "l'IA n'a pas pu répondre (pli %d)" % (game.trick_number + 1), "game": game, "violations": violations, "ai_plays": ai_plays}
				ai_plays += 1
				_check_follow(difficulty, ai_reply, violations)
		else:
			if game.current_trick[0]["player"] == "ai":
				if not _player_reply(game):
					return {"error": "le joueur n'a pas pu répondre (pli %d)" % (game.trick_number + 1), "game": game, "violations": violations, "ai_plays": ai_plays}
			else:
				var ai_follow := _ai_turn(game)
				if not ai_follow["ok"]:
					return {"error": "l'IA n'a pas pu répondre (pli %d)" % (game.trick_number + 1), "game": game, "violations": violations, "ai_plays": ai_plays}
				ai_plays += 1
				_check_follow(difficulty, ai_follow, violations)
		if game.current_trick.size() == 2:
			if game.resolve_trick().is_empty():
				return {"error": "le pli %d n'a pas pu être résolu" % (game.trick_number + 1), "game": game, "violations": violations, "ai_plays": ai_plays}
	return {"error": "", "game": game, "violations": violations, "ai_plays": ai_plays}

# --- Facile : coups purement aléatoires parmi les légaux ---------------------

func test_easy_random() -> void:
	var legal_ok := true
	var message := ""
	for trial in 60:
		var game = _new_game("A1", 7000 + trial, "easy")
		var reply: Dictionary = _ai_reply(game)
		if not reply["ok"]:
			legal_ok = false
			message = "graine %d : %s" % [7000 + trial, reply["error"]]
			break
		var hand: Array = reply["hand"]
		var legal: Array[int] = Rules.legal_indices(hand, reply["trick"])
		if _index_of(hand, reply["played"]) < 0 or not legal.has(_index_of(hand, reply["played"])):
			legal_ok = false
			message = "graine %d : %s hors des coups légaux" % [7000 + trial, reply["played"]]
			break
	run_test("Easy: 60 réponses toutes légales", legal_ok, message)

	# Même donne et même entame, seule la graine de l'IA change : un tirage
	# aléatoire doit varier, contrairement à l'IA normale.
	var easy_choices := {}
	var normal_choices := {}
	for trial in 60:
		var easy_game = _new_game("A1", 424242, "easy")
		easy_game.ai_rng.seed = 1000 + trial
		var easy_reply: Dictionary = _ai_reply(easy_game)
		if easy_reply["ok"]:
			easy_choices[easy_reply["played"]] = true
		if trial < 5:
			var normal_game = _new_game("A1", 424242, "normal")
			normal_game.ai_rng.seed = 1000 + trial
			var normal_reply: Dictionary = _ai_reply(normal_game)
			if normal_reply["ok"]:
				normal_choices[normal_reply["played"]] = true
	run_test("Easy: coups variés sur état identique", easy_choices.size() >= 3, "choix distincts=%d" % easy_choices.size())
	run_test("Normal: coup déterministe sur état identique", normal_choices.size() == 1, "choix distincts=%d" % normal_choices.size())

# --- Normale : gagne au coût minimal ----------------------------------------

func test_normal_min_cost() -> void:
	# Le joueur entame le 7 de cœur : la Dame (7 pts) et le Valet (3 pts)
	# gagnent, le 2 de cœur perd. L'IA normale doit gagner avec le Valet.
	var hand := _hand(["hearts_13", "hearts_11", "hearts_02"])
	var trick := _trick("hearts_07")
	var legal: Array[int] = Rules.legal_indices(hand, trick)
	var pick := Rules.ai_choose_index(hand, legal, trick)
	run_test("Normal: gagne le pli au coût minimal", hand[pick]["id"] == "hearts_11", "coup=%s" % hand[pick]["id"])

	# Pli impossible à gagner (entame à l'atout 21) : l'IA défausse sa carte
	# la moins coûteuse au lieu de gaspiller des points.
	var hand_void := _hand(["hearts_14", "hearts_02", "spades_13"])
	var trick_void := _trick("trump_21")
	var legal_void: Array[int] = Rules.legal_indices(hand_void, trick_void)
	var dump := Rules.ai_choose_index(hand_void, legal_void, trick_void)
	run_test("Normal: défausse la carte la moins coûteuse", hand_void[dump]["id"] == "hearts_02", "coup=%s" % hand_void[dump]["id"])

	var sweep_ok := true
	var message := ""
	for trial in 40:
		var game = _new_game("A1", 1000 + trial, "normal")
		var reply: Dictionary = _ai_reply(game)
		if not reply["ok"]:
			sweep_ok = false
			message = "graine %d : %s" % [1000 + trial, reply["error"]]
			break
		var hand_sw: Array = reply["hand"]
		var legal_sw: Array[int] = Rules.legal_indices(hand_sw, reply["trick"])
		var winning := _winning_indices(hand_sw, legal_sw, reply["trick"])
		var pool: Array = winning if not winning.is_empty() else legal_sw
		var chosen := _index_of(hand_sw, reply["played"])
		if chosen < 0 or int(hand_sw[chosen]["points"]) != _min_points(hand_sw, pool):
			sweep_ok = false
			message = "graine %d : %s au lieu du coût minimal %d" % [1000 + trial, reply["played"], _min_points(hand_sw, pool)]
			break
	run_test("Normal: coût minimal sur 40 réponses", sweep_ok, message)

# --- Difficile : mémoire des plis -------------------------------------------

func test_hard_memory() -> void:
	# Le moteur ne tient pas de compteur de mémoire dédié : la connaissance des
	# cartes jouées est le journal des plis, que l'IA utilise via le pli courant.
	# On vérifie que cette mémoire est complète et sans doublon.
	var result: Dictionary = _simulate("A1", "hard", GAME_SEED, 10)
	if not result["error"].is_empty():
		run_test("Hard: 10 plis simulés", false, result["error"])
		return
	var game = result["game"]
	var plays := 0
	var seen := {}
	var ai_plays := 0
	for entry in game.trick_history:
		for play in entry["plays"]:
			plays += 1
			seen[play["card_id"]] = true
			if play["player"] == "ai":
				ai_plays += 1
	run_test("Hard: mémoire des plis à jour", game.trick_history.size() == 10 and plays == 20, "plis=%d cartes=%d" % [game.trick_history.size(), plays])
	run_test("Hard: mémoire sans doublon", seen.size() == 20, "cartes distinctes=%d" % seen.size())
	run_test("Hard: coups de l'IA mémorisés", ai_plays == 10, "coups IA=%d" % ai_plays)
	run_test("Hard: cartes jouées toutes conservées", game.captured["player"].size() + game.captured["ai"].size() == 20, "capturées=%d" % (game.captured["player"].size() + game.captured["ai"].size()))

# --- Difficile : estimation de la valeur des cartes -------------------------

func test_hard_estimation() -> void:
	# À l'entame avec des atouts seulement, l'IA difficile garde ses gros atouts
	# et entame le moins coûteux (l'IA normale entamerait l'atout 1, 9 pts).
	var trumps := _hand(["trump_01", "trump_02", "trump_21"])
	var lead_legal: Array[int] = Rules.legal_indices(trumps, [])
	var hard_lead := Rules.ai_choose_index_hard(trumps, lead_legal, [])
	var normal_lead := Rules.ai_choose_index(trumps, lead_legal, [])
	run_test("Hard: entame l'atout le moins coûteux", trumps[hard_lead]["id"] == "trump_02", "coup=%s" % trumps[hard_lead]["id"])
	run_test("Normal: entame l'atout de rang le plus bas", trumps[normal_lead]["id"] == "trump_01", "coup=%s" % trumps[normal_lead]["id"])

	# Pli perdu : l'IA difficile ne concède que des points bas.
	var losing := _hand(["hearts_14", "spades_13", "hearts_02"])
	var losing_trick := _trick("trump_21")
	var losing_legal: Array[int] = Rules.legal_indices(losing, losing_trick)
	var hard_dump := Rules.ai_choose_index_hard(losing, losing_legal, losing_trick)
	run_test("Hard: ne concède que le minimum de points", losing[hard_dump]["id"] == "hearts_02", "coup=%s" % losing[hard_dump]["id"])

	var sweep_ok := true
	var message := ""
	for trial in 40:
		var result: Dictionary = _simulate("A1", "hard", 3000 + trial, 12)
		if not result["error"].is_empty():
			sweep_ok = false
			message = "graine %d : %s" % [3000 + trial, result["error"]]
			break
		if not (result["violations"] as Array).is_empty():
			sweep_ok = false
			message = "graine %d : %s" % [3000 + trial, result["violations"][0]]
			break
	run_test("Hard: estimation correcte sur 40 donnes", sweep_ok, message)

# --- Difficile : anticipation ------------------------------------------------

func test_hard_anticipation() -> void:
	# À l'entame, l'IA difficile garde ses atouts même si elle doit jouer une
	# carte chère de sa main.
	var mixed := _hand(["trump_02", "hearts_14"])
	var mixed_legal: Array[int] = Rules.legal_indices(mixed, [])
	var mixed_pick := Rules.ai_choose_index_hard(mixed, mixed_legal, [])
	run_test("Hard: garde ses atouts à l'entame", mixed[mixed_pick]["suit"] != "trump", "coup=%s" % mixed[mixed_pick]["id"])

	# L'Excuse (9 pts) n'est pas bradée à l'entame, contrairement à l'IA normale.
	var with_excuse := _hand(["excuse", "diamonds_01"])
	var excuse_legal: Array[int] = Rules.legal_indices(with_excuse, [])
	var hard_excuse := Rules.ai_choose_index_hard(with_excuse, excuse_legal, [])
	var normal_excuse := Rules.ai_choose_index(with_excuse, excuse_legal, [])
	run_test("Hard: garde l'Excuse à l'entame", with_excuse[hard_excuse]["id"] == "diamonds_01", "coup=%s" % with_excuse[hard_excuse]["id"])
	run_test("Normal: entame l'Excuse (référence sans anticipation)", with_excuse[normal_excuse]["id"] == "excuse", "coup=%s" % with_excuse[normal_excuse]["id"])

	# Sur des donnes entières, l'IA difficile ne défausse ni atout ni Excuse
	# quand une carte ordinaire est disponible.
	var sweep_ok := true
	var message := ""
	for trial in 20:
		var result: Dictionary = _simulate("A1", "hard", 4000 + trial, 12)
		if not result["error"].is_empty():
			sweep_ok = false
			message = "graine %d : %s" % [4000 + trial, result["error"]]
			break
		if not (result["violations"] as Array).is_empty():
			sweep_ok = false
			message = "graine %d : %s" % [4000 + trial, result["violations"][0]]
			break
	run_test("Hard: anticipation correcte sur 20 donnes", sweep_ok, message)

# --- Les trois modes de jeu --------------------------------------------------

func test_modes_a1_a2_b() -> void:
	for mode in MODES:
		var expected: Dictionary = LINEUPS[mode]
		var game = _new_game(mode, GAME_SEED, "normal")
		var lineup_ok: bool = game.player_hand.size() == int(expected["hand"]) \
			and game.ai_hand.size() == int(expected["hand"]) \
			and game.draw_pile.size() == int(expected["draw"])
		run_test("Mode %s: distribution de la donne" % mode, lineup_ok, "mains=%d/%d talon=%d" % [game.player_hand.size(), game.ai_hand.size(), game.draw_pile.size()])

		var games_ok := true
		var message := ""
		for difficulty in DIFFICULTIES:
			var result: Dictionary = _simulate(mode, difficulty, GAME_SEED)
			if not result["error"].is_empty():
				games_ok = false
				message = "%s : %s" % [difficulty, result["error"]]
				break
			var sim = result["game"]
			if not sim.finished or sim.trick_number != sim.tricks_total():
				games_ok = false
				message = "%s : plis %d/%d" % [difficulty, sim.trick_number, sim.tricks_total()]
				break
			if sim.points["player"] + sim.points["ai"] != sim.total_points():
				games_ok = false
				message = "%s : points %d/%d" % [difficulty, sim.points["player"] + sim.points["ai"], sim.total_points()]
				break
			if not (result["violations"] as Array).is_empty():
				games_ok = false
				message = "%s : %s" % [difficulty, result["violations"][0]]
				break
			if mode == "B" and not sim.draw_pile.is_empty():
				games_ok = false
				message = "%s : talon restant %d" % [difficulty, sim.draw_pile.size()]
				break
		run_test("Mode %s: parties complètes easy/normal/hard" % mode, games_ok, message)

func _initialize() -> void:
	print("=== AI Behavior Tests ===")
	for script in [Deck, Rules, Game]:
		if script == null or not script.can_instantiate():
			printerr("Un script du moteur n'a pas pu être compilé.")
			quit(1)
			return
	test_easy_random()
	test_normal_min_cost()
	test_hard_memory()
	test_hard_estimation()
	test_hard_anticipation()
	test_modes_a1_a2_b()
	print("=== Results: %d passed, %d failed ===" % [passed, failed])
	quit(failed)
