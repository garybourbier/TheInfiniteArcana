class_name TarotBenchmarkRunner
extends RefCounted

const Game = preload("res://scripts/core/tarot_game.gd")
const Rules = preload("res://scripts/core/tarot_rules.gd")
const MODES := ["A1", "A2", "B"]

static func generate_csv(game_count: int = 100, seed_start: int = 20261202) -> String:
	var safe_count := clampi(game_count, 1, 10000)
	var rows: Array[String] = ["mode,seed_start,games,avg_tricks,avg_player_points,avg_ai_points,ties_percent,avg_player_bouts,avg_ai_bouts,avg_duration_ms"]
	for mode in MODES:
		var total_tricks := 0
		var player_points := 0
		var ai_points := 0
		var ties := 0
		var player_bouts := 0
		var ai_bouts := 0
		var elapsed_ms := 0
		for offset in safe_count:
			var started := Time.get_ticks_msec()
			var game = Game.new()
			game.start_game_with_seed(mode, seed_start + offset)
			var guard := 0
			while not game.finished and guard < 100:
				guard += 1
				var who: String
				if game.current_trick.is_empty():
					who = game.leader
				else:
					who = "ai" if game.current_trick[0]["player"] == "player" else "player"
				var hand: Array = game.player_hand if who == "player" else game.ai_hand
				var legal: Array[int] = Rules.legal_indices(hand, game.current_trick)
				var choice := Rules.ai_choose_index(hand, legal, game.current_trick)
				if not game.play_card(who, choice):
					return "ERROR,%s,%d,illegal_move\n" % [mode, seed_start + offset]
				if game.current_trick.size() == 2:
					game.resolve_trick()
			if not game.finished:
				return "ERROR,%s,%d,match_guard_exceeded\n" % [mode, seed_start + offset]
			var result: Dictionary = game.summary()
			total_tricks += int(result["player_tricks"]) + int(result["ai_tricks"])
			player_points += int(result["player_points"])
			ai_points += int(result["ai_points"])
			player_bouts += int(result["player_bouts"])
			ai_bouts += int(result["ai_bouts"])
			if result["winner"] == "draw":
				ties += 1
			elapsed_ms += Time.get_ticks_msec() - started
		rows.append("%s,%d,%d,%.2f,%.2f,%.2f,%.2f,%.2f,%.2f,%d" % [
			mode, seed_start, safe_count,
			float(total_tricks) / safe_count,
			float(player_points) / safe_count / 2.0,
			float(ai_points) / safe_count / 2.0,
			100.0 * float(ties) / safe_count,
			float(player_bouts) / safe_count,
			float(ai_bouts) / safe_count,
			int(float(elapsed_ms) / safe_count)
		])
	return "\n".join(rows)
