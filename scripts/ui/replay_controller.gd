extends Control
class_name ReplayController

const Game = preload("res://scripts/core/tarot_game.gd")
const Deck = preload("res://scripts/core/tarot_deck.gd")

signal replay_finished

var replay_game = Game.new()
var replay_data: Dictionary = {}
var current_trick_index: int = 0
var auto_playing: bool = false
var auto_play_timer: float = 1.0
var paused: bool = false

@onready var status_label: Label = $StatusLabel
@onready var trick_label: Label = $TrickLabel
@onready var score_label: Label = $ScoreLabel
@onready var hand_row: HBoxContainer = $HandRow
@onready var controls: HBoxContainer = $Controls
@onready var prev_button: Button = $Controls/PrevButton
@onready var play_pause_button: Button = $Controls/PlayPauseButton
@onready var next_button: Button = $Controls/NextButton
@onready var close_button: Button = $Controls/CloseButton

func _ready() -> void:
	prev_button.pressed.connect(_on_prev_pressed)
	play_pause_button.pressed.connect(_on_play_pause_pressed)
	next_button.pressed.connect(_on_next_pressed)
	close_button.pressed.connect(_on_close_pressed)
	visible = false

func start_replay(data: Dictionary) -> void:
	replay_data = data
	current_trick_index = 0
	auto_playing = false
	paused = false
	play_pause_button.text = tr("▶ Auto")

	# Configurer la partie replay
	replay_game.start_game_with_seed(data["mode"], data["seed"])
	replay_game.difficulty = "replay"  # Mode spécial pour replay

	_refresh_replay()
	visible = true

func _refresh_replay() -> void:
	if replay_data.is_empty():
		return

	var tricks = replay_data["tricks"]
	var total_tricks = tricks.size()

	if current_trick_index >= total_tricks:
		# Replay terminé
		status_label.text = tr("Replay terminé")
		trick_label.text = tr("Fin de la donne")
		score_label.text = tr("Score final : Toi %s — IA %s") % [Deck.points_text(replay_data["final_score"]["player"]), Deck.points_text(replay_data["final_score"]["ai"])]
		prev_button.disabled = current_trick_index <= 0
		next_button.disabled = true
		play_pause_button.disabled = true
		_on_replay_finished()
		return

	var trick = tricks[current_trick_index]
	var leader = "Toi" if trick["leader"] == "player" else "IA"
	var winner = "Toi" if trick["winner"] == "player" else "IA"

	status_label.text = tr("Replay · Pli %d / %d · Entame : %s") % [current_trick_index + 1, total_tricks, leader]

	var trick_text = ""
	if trick.has("player_card"):
		trick_text += "Toi : %s\n" % trick["player_card"]["name"]
	if trick.has("ai_card"):
		trick_text += "IA : %s\n" % trick["ai_card"]["name"]
	trick_text += "Gagnant : %s · %s pts" % [winner, Deck.points_text(trick["trick_points"])]
	trick_label.text = trick_text

	# Score cumulé jusqu'à ce pli
	var player_score = 0.0
	var ai_score = 0.0
	for i in range(current_trick_index + 1):
		var t = tricks[i]
		if t["winner"] == "player":
			player_score += t["trick_points"]
		else:
			ai_score += t["trick_points"]

	score_label.text = tr("Score : Toi %s — IA %s") % [Deck.points_text(player_score), Deck.points_text(ai_score)]

	# Boutons
	prev_button.disabled = current_trick_index <= 0
	next_button.disabled = current_trick_index >= total_tricks - 1
	play_pause_button.disabled = false

func _on_prev_pressed() -> void:
	if current_trick_index > 0:
		current_trick_index -= 1
		_refresh_replay()

func _on_next_pressed() -> void:
	var tricks = replay_data["tricks"]
	if current_trick_index < tricks.size() - 1:
		current_trick_index += 1
		_refresh_replay()

func _on_play_pause_pressed() -> void:
	auto_playing = not auto_playing
	paused = not auto_playing
	play_pause_button.text = tr("⏸ Pause") if auto_playing else tr("▶ Auto")

func _on_close_pressed() -> void:
	auto_playing = false
	visible = false
	replay_finished.emit()

func _process(delta: float) -> void:
	if auto_playing and not paused:
		auto_play_timer -= delta
		if auto_play_timer <= 0:
			auto_play_timer = 1.0
			_on_next_pressed()

func _on_replay_finished() -> void:
	replay_finished.emit()