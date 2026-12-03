class_name ReplayController
extends Control

signal replay_finished()
signal replay_step_requested()

var replay_data: Dictionary = {}
var current_step: int = 0
var is_playing: bool = false
var timer: Timer

var game: TarotGame
var game_controller: Control # Reference to the main UI to update it

func _ready() -> void:
	timer = Timer.new()
	timer.wait_time = 1.0
	timer.one_shot = true
	timer.timeout.connect(_on_timer_timeout)
	add_child(timer)

func setup_replay(data: Dictionary, game_instance: TarotGame) -> void:
	replay_data = data
	game = game_instance
	current_step = 0
	is_playing = false
	timer.stop()
	replay_finished.emit()

func next_step() -> void:
	if current_step < replay_data["tricks"].size() - 1:
		current_step += 1
		replay_step_requested.emit(current_step)
	else:
		stop_replay()
		replay_finished.emit()

func prev_step() -> void:
	if current_step > 0:
		current_step -= 1
		replay_step_requested.emit(current_step)

func play() -> void:
	if is_playing: return
	is_playing = true
	timer.start()

func pause() -> void:
	is_playing = false
	timer.stop()

func stop_replay() -> void:
	is_playing = false
	timer.stop()
	current_step = 0

func _on_timer_timeout() -> void:
	if is_playing:
		next_step()
		if is_playing:
			timer.start()
