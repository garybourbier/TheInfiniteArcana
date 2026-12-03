class_name Tournament
extends RefCounted

## Tournoi / ladder d'IA (mission 0018) : match unique, round-robin,
## élimination directe, série statistique, persistance et export.
##
## Un match se joue sur le vrai moteur : `TarotGame.start_game_with_seed()` puis
## `play_card()` avec l'index choisi par l'agent du camp dont c'est le tour.
## Les deux camps jouent des agents (aucun n'est piloté par la difficulté
## interne du jeu), ce qui rend le résultat attribuable aux stratégies.

const Game = preload("res://scripts/core/tarot_game.gd")
const Rules = preload("res://scripts/core/tarot_rules.gd")
const ConfigScript = preload("res://scripts/tools/tournament_config.gd")
const RegistryScript = preload("res://scripts/ai/ai_registry.gd")

const LOOP_GUARD := 400
const SAVE_VERSION := 1

var config
var base_seed := 0

var _agents: Array = []
var _ids: Array[String] = []
var _schedule: Array = []
var _matches: Array = []
var _seed_counter := 0

func _init(cfg = null) -> void:
	config = cfg if cfg != null else ConfigScript.new()
	if config == null:
		config = ConfigScript.new()

func setup_mode_b() -> void:
	config.mode = "B"

func set_seed(seed_value: int) -> void:
	base_seed = seed_value
	_seed_counter = 0

# --- match unique ---------------------------------------------------------

## `ai1` tient le camp « player » (siège 0), `ai2` le camp « ai » (siège 1).
## Graine -1 : graine dérivée de la politique de graine du tournoi.
func play_match(ai1, ai2, seed_value: int = -1) -> Dictionary:
	var used_seed := seed_value
	if used_seed < 0:
		used_seed = _next_seed()
	var started := Time.get_ticks_msec()
	var game = Game.new()
	game.start_game_with_seed(str(config.mode), used_seed)
	var moves: Array = []
	var illegal := 0
	var timed_out := false
	var guard := 0

	while not game.finished and guard < LOOP_GUARD:
		guard += 1
		if game.current_trick.size() >= 2:
			game.resolve_trick()
			continue
		var who: String = game.get_current_player()
		if who.is_empty():
			break
		if int(config.time_limit_ms) > 0 and Time.get_ticks_msec() - started > int(config.time_limit_ms):
			timed_out = true
			break
		var hand: Array = game.player_hand if who == "player" else game.ai_hand
		var legal: Array[int] = Rules.legal_indices(hand, game.current_trick)
		if legal.is_empty():
			break
		var agent = ai1 if who == "player" else ai2
		var choice := -1
		if agent != null:
			choice = int(agent.choose_move(_state_for(game, hand), legal))
		if not legal.has(choice):
			illegal += 1
			choice = legal[0]
		var card_id := str(hand[choice]["id"])
		if not game.play_card(who, choice):
			illegal += 1
			break
		moves.append({"trick": game.trick_number + 1, "player": who, "card": card_id})

	var summary: Dictionary = game.summary()
	var player_points := int(summary["player_points"])
	var ai_points := int(summary["ai_points"])
	var winner := 0
	if ai_points > player_points:
		winner = 1
	elif ai_points == player_points:
		winner = -1

	var result := {
		"winner": winner,
		"tie": winner == -1,
		"scores": [player_points, ai_points],
		"total_points": int(summary["total_points"]),
		"score_conserved": bool(summary["score_conserved"]),
		"tricks": [int(summary["player_tricks"]), int(summary["ai_tricks"])],
		"bouts": [int(summary["player_bouts"]), int(summary["ai_bouts"])],
		"moves": moves,
		"turns": moves.size(),
		"seed": used_seed,
		"mode": str(config.mode),
		"duration_ms": Time.get_ticks_msec() - started,
		"illegal_moves": illegal,
		"timeout": timed_out,
		"completed": game.finished and not timed_out,
	}
	if result["winner"] == -1 and not bool(config.allow_draws):
		result["winner"] = _break_tie(result, used_seed)
		result["tie"] = false
	return result

## État transmis aux agents (lecture seule) : main, pli, talon, mémoire.
func _state_for(game, hand: Array) -> Dictionary:
	return {
		"mode": game.mode,
		"hand": hand,
		"trick": game.current_trick,
		"talon_size": game.draw_pile.size(),
		"trumps_played": game.trumps_played,
		"bouts_played": game.bouts_played,
		"excuse_played": game.excuse_played,
		"points_by_suit": game.points_by_suit,
		"trick_history": game.trick_history,
	}

func _next_seed() -> int:
	_seed_counter += 1
	match str(config.seed_policy):
		"fixed_tournament":
			return base_seed
		"random":
			return randi() % 2000000000
		_:
			return base_seed + _seed_counter

## Décision d'un match à élimination : points, puis plis, puis bouts, puis
## parité de la graine (jamais de nul dans un tableau).
func _break_tie(result: Dictionary, used_seed: int) -> int:
	var tricks: Array = result["tricks"]
	if int(tricks[0]) != int(tricks[1]):
		return 0 if int(tricks[0]) > int(tricks[1]) else 1
	var bouts: Array = result["bouts"]
	if int(bouts[0]) != int(bouts[1]):
		return 0 if int(bouts[0]) > int(bouts[1]) else 1
	return 0 if used_seed % 2 == 0 else 1

# --- round-robin ----------------------------------------------------------

## Prépare un round-robin : chaque paire ordonnée, `matches_per_pairing` fois.
## n IA → n×(n−1)×m matchs (chaque IA joue donc autant de fois aux deux sièges).
func start_round_robin(ais: Array, matches_per_pairing: int = 0) -> void:
	_assign_ids(ais)
	var per_pair := matches_per_pairing
	if per_pair <= 0:
		per_pair = int(config.matches_per_pairing)
	_schedule = []
	_matches = []
	_seed_counter = 0
	for i in range(_ids.size()):
		for j in range(_ids.size()):
			if i == j:
				continue
			for _m in range(per_pair):
				_schedule.append({"a": _ids[i], "b": _ids[j], "seed": _next_seed(), "played": false})

func play_next_match() -> bool:
	for index in range(_schedule.size()):
		var entry: Dictionary = _schedule[index]
		if bool(entry.get("played", false)):
			continue
		var result := play_match(_agent(str(entry["a"])), _agent(str(entry["b"])), int(entry["seed"]))
		result["a"] = str(entry["a"])
		result["b"] = str(entry["b"])
		entry["played"] = true
		_schedule[index] = entry
		_matches.append(result)
		return true
	return false

func is_complete() -> bool:
	for entry in _schedule:
		if not bool((entry as Dictionary).get("played", false)):
			return false
	return true

func get_progress() -> float:
	if _schedule.is_empty():
		return 0.0
	return clampf(float(_matches.size()) / float(_schedule.size()), 0.0, 1.0)

func get_results() -> Dictionary:
	return {"matches": _matches.duplicate(true), "standings": _standings()}

## Joue tout le round-robin d'un coup et rend le classement.
## `matches_per_pairing` = 0 : la valeur de la configuration du tournoi.
func run_round_robin(ais: Array, matches_per_pairing: int = 0) -> Dictionary:
	start_round_robin(ais, matches_per_pairing)
	while play_next_match():
		pass
	return {
		"matches": _matches.duplicate(true),
		"standings": _standings(),
		"progress": get_progress(),
	}

# --- élimination ----------------------------------------------------------

## Tableau à élimination directe (taille idéale : puissance de 2) avec match
## pour la troisième place entre les perdants des demi-finales.
func run_elimination(ais: Array) -> Dictionary:
	_assign_ids(ais)
	_matches = []
	_seed_counter = 0
	var current: Array = _ids.duplicate()
	var rounds: Array = []
	var losers_by_round: Array = []

	while current.size() > 1:
		var round_matches: Array = []
		var next: Array = []
		var losers: Array = []
		var index := 0
		while index + 1 < current.size():
			var id_a := str(current[index])
			var id_b := str(current[index + 1])
			var result := play_match(_agent(id_a), _agent(id_b))
			result["a"] = id_a
			result["b"] = id_b
			_matches.append(result)
			var winner := _decisive_index(result)
			next.append(id_a if winner == 0 else id_b)
			losers.append(id_b if winner == 0 else id_a)
			round_matches.append(result)
			index += 2
		if index < current.size():
			# Exempt au tour suivant (nombre d'IA non puissance de 2).
			next.append(str(current[index]))
		rounds.append({"round": rounds.size() + 1, "matches": round_matches})
		losers_by_round.append(losers)
		current = next

	var champion = current[0] if not current.is_empty() else null
	var third_place = null
	if losers_by_round.size() >= 2:
		var semifinal_losers: Array = losers_by_round[losers_by_round.size() - 2]
		if semifinal_losers.size() >= 2:
			var id_a := str(semifinal_losers[0])
			var id_b := str(semifinal_losers[1])
			var result := play_match(_agent(id_a), _agent(id_b))
			result["a"] = id_a
			result["b"] = id_b
			_matches.append(result)
			third_place = {
				"a": id_a,
				"b": id_b,
				"winner": id_a if _decisive_index(result) == 0 else id_b,
				"match": result,
			}

	return {
		"rounds": rounds,
		"champion": champion,
		"third_place_match": third_place,
		"matches": _matches.duplicate(true),
		"standings": _standings(),
	}

func _decisive_index(result: Dictionary) -> int:
	var winner := int(result.get("winner", -1))
	if winner >= 0:
		return winner
	return _break_tie(result, int(result.get("seed", 0)))

# --- série statistique ----------------------------------------------------

## Série de `count` matchs entre deux agents, sièges alternés, graines
## consécutives à partir de `seed_base`. Toutes les valeurs sont relatives à
## `ai1` : winrate, intervalle de confiance à 95 % (Wilson).
func run_match_series(ai1, ai2, count: int, seed_base: int = 0) -> Dictionary:
	var total := maxi(count, 0)
	var wins := 0
	var losses := 0
	var draws := 0
	var matches: Array = []
	var elapsed := 0
	for index in range(total):
		var seed_value := seed_base + index
		var result: Dictionary
		var ai1_seat := 0
		if index % 2 == 0:
			result = play_match(ai1, ai2, seed_value)
		else:
			result = play_match(ai2, ai1, seed_value)
			ai1_seat = 1
		elapsed += int(result["duration_ms"])
		var winner := int(result["winner"])
		if winner < 0:
			draws += 1
		elif winner == ai1_seat:
			wins += 1
		else:
			losses += 1
		result["ai1_seat"] = ai1_seat
		matches.append(result)

	var winrate := 0.0
	if total > 0:
		winrate = float(wins) / float(total)
	return {
		"total": total,
		"wins": wins,
		"losses": losses,
		"draws": draws,
		"winrate": winrate,
		"ci_95": wilson_interval(wins, total),
		"p_value": binomial_test(wins, total, 0.5),
		"duration_ms": elapsed,
		"matches": matches,
	}

## Intervalle de confiance de Wilson (plus fiable que l'approximation normale
## quand le taux est proche de 0 ou 1).
func wilson_interval(successes: int, total: int, z: float = 1.959963984540054) -> Array:
	if total <= 0:
		return [0.0, 1.0]
	var n := float(total)
	var phat := float(successes) / n
	var z2 := z * z
	var denominator := 1.0 + z2 / n
	var center := (phat + z2 / (2.0 * n)) / denominator
	var margin := z * sqrt((phat * (1.0 - phat) + z2 / (4.0 * n)) / n) / denominator
	return [maxf(0.0, center - margin), minf(1.0, center + margin)]

## Test binomial exact bilatéral : probabilité d'obtenir un résultat au moins
## aussi extrême que `wins` sur `total` essais, sous l'hypothèse `p`.
func binomial_test(wins: int, total: int, p: float = 0.5) -> float:
	if total <= 0:
		return 1.0
	var success := clampf(p, 0.0, 1.0)
	var failure := 1.0 - success
	if failure <= 0.0:
		return 1.0 if wins == total else 0.0
	var pmf: Array[float] = []
	var probability := pow(failure, total)
	for index in range(total + 1):
		pmf.append(probability)
		if index < total:
			probability *= float(total - index) / float(index + 1) * success / failure
	var observed := pmf[clampi(wins, 0, total)]
	var tail := 0.0
	for value in pmf:
		if value <= observed * (1.0 + 1e-9):
			tail += value
	return clampf(tail, 0.0, 1.0)

# --- classement -----------------------------------------------------------

func _assign_ids(ais: Array) -> void:
	_agents = []
	_ids = []
	var used := {}
	for agent in ais:
		if agent == null:
			continue
		var base := str(agent.label) if not str(agent.label).is_empty() else str(agent.get_id())
		var unique := base
		var suffix := 1
		while used.has(unique):
			suffix += 1
			unique = "%s_%d" % [base, suffix]
		used[unique] = true
		_ids.append(unique)
		_agents.append(agent)

func _agent(id: String):
	var index := _ids.find(id)
	return _agents[index] if index >= 0 else null

func _standings() -> Array:
	var stats := {}
	for id in _ids:
		stats[id] = {
			"ai_id": id,
			"played": 0,
			"wins": 0,
			"losses": 0,
			"draws": 0,
			"points": 0,
			"score_for": 0,
			"score_against": 0,
			"score_diff": 0,
			"total_score": 0,
		}
	var win_points := int(config.scoring.get("win", 3))
	var draw_points := int(config.scoring.get("draw", 1))
	var loss_points := int(config.scoring.get("loss", 0))
	for match in _matches:
		var id_a := str((match as Dictionary).get("a", ""))
		var id_b := str((match as Dictionary).get("b", ""))
		if not stats.has(id_a) or not stats.has(id_b):
			continue
		var scores: Array = match["scores"]
		var score_a := int(scores[0])
		var score_b := int(scores[1])
		var winner := int(match.get("winner", -1))
		for pair in [[id_a, id_b, score_a, score_b, 0], [id_b, id_a, score_b, score_a, 1]]:
			var id := str(pair[0])
			var opponent := str(pair[1])
			var self_score := int(pair[2])
			var other_score := int(pair[3])
			var seat := int(pair[4])
			var entry: Dictionary = stats[id]
			entry["played"] += 1
			entry["score_for"] += self_score
			entry["score_against"] += other_score
			entry["score_diff"] = int(entry["score_for"]) - int(entry["score_against"])
			entry["total_score"] = int(entry["score_for"])
			if winner < 0:
				entry["draws"] += 1
				entry["points"] += draw_points
			elif winner == seat:
				entry["wins"] += 1
				entry["points"] += win_points
			else:
				entry["losses"] += 1
				entry["points"] += loss_points
			stats[id] = entry
			if opponent.is_empty():
				continue
	var standings: Array = []
	for id in _ids:
		standings.append(stats[id])
	standings.sort_custom(_compare_standings)
	return standings

func _compare_standings(x: Dictionary, y: Dictionary) -> bool:
	if int(x["points"]) != int(y["points"]):
		return int(x["points"]) > int(y["points"])
	for key in config.tiebreakers:
		var name := str(key)
		if name == "head_to_head":
			var direct := _head_to_head(str(x["ai_id"]), str(y["ai_id"]))
			if direct != 0:
				return direct > 0
		elif x.has(name) and y.has(name) and int(x[name]) != int(y[name]):
			return int(x[name]) > int(y[name])
	return str(x["ai_id"]) < str(y["ai_id"])

## Différence de victoires entre `id_a` et `id_b` dans leurs confrontations.
func _head_to_head(id_a: String, id_b: String) -> int:
	var score := 0
	for match in _matches:
		var match_a := str((match as Dictionary).get("a", ""))
		var match_b := str((match as Dictionary).get("b", ""))
		var winner := int((match as Dictionary).get("winner", -1))
		if match_a == id_a and match_b == id_b:
			if winner == 0:
				score += 1
			elif winner == 1:
				score -= 1
		elif match_a == id_b and match_b == id_a:
			if winner == 0:
				score -= 1
			elif winner == 1:
				score += 1
	return score

# --- persistance ----------------------------------------------------------

func save_state() -> Dictionary:
	return {
		"version": SAVE_VERSION,
		"mode": str(config.mode),
		"base_seed": base_seed,
		"seed_counter": _seed_counter,
		"agents": _agent_specs(),
		"schedule": _schedule.duplicate(true),
		"matches": _matches.duplicate(true),
		"partial_results": _matches.duplicate(true),
		"progress": get_progress(),
		"total": _schedule.size(),
		"played": _matches.size(),
	}

func load_state(state: Dictionary) -> void:
	if state.is_empty():
		return
	base_seed = int(state.get("base_seed", base_seed))
	_seed_counter = int(state.get("seed_counter", _seed_counter))
	config.mode = str(state.get("mode", config.mode))
	_ids = []
	_agents = []
	for spec in state.get("agents", []):
		var entry: Dictionary = spec
		var agent = RegistryScript.create(str(entry.get("kind", "")), entry.get("params", {}))
		if agent == null:
			continue
		_ids.append(str(entry.get("id", "")))
		_agents.append(agent)
	_schedule = []
	for entry in state.get("schedule", []):
		_schedule.append((entry as Dictionary).duplicate(true))
	_matches = []
	var saved: Array = state.get("matches", state.get("partial_results", []))
	for match in saved:
		_matches.append((match as Dictionary).duplicate(true))

func _agent_specs() -> Array:
	var specs: Array = []
	for index in range(_agents.size()):
		var agent = _agents[index]
		specs.append({
			"id": _ids[index],
			"kind": str(agent.get_id()),
			"params": agent.get_params(),
			"name": str(agent.get_name()),
			"version": str(agent.get_version()),
		})
	return specs

# --- export ---------------------------------------------------------------

## CSV ligne par match, en-tête `ai_id,opponent,winner,score`.
func export_csv() -> String:
	var rows: Array[String] = ["ai_id,opponent,winner,score"]
	for match in _matches:
		var entry: Dictionary = match
		var id_a := str(entry.get("a", ""))
		var id_b := str(entry.get("b", ""))
		var scores: Array = entry.get("scores", [0, 0])
		var winner := "draw"
		var winner_index := int(entry.get("winner", -1))
		if winner_index == 0:
			winner = id_a
		elif winner_index == 1:
			winner = id_b
		rows.append("%s,%s,%s,%d-%d" % [id_a, id_b, winner, int(scores[0]), int(scores[1])])
	return "\n".join(rows) + "\n"

## JSON avec métadonnées, matchs et classement pour analyse externe.
func export_json() -> String:
	return JSON.stringify({
		"metadata": {
			"generated_at": Time.get_unix_time_from_system(),
			"mode": str(config.mode),
			"seed": base_seed,
			"seed_policy": str(config.seed_policy),
			"matches": _matches.size(),
			"scoring": config.scoring,
			"tiebreakers": config.tiebreakers,
			"agents": _agent_specs(),
		},
		"matches": _matches,
		"standings": _standings(),
	}, "\t")
