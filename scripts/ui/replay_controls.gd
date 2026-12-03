class_name ReplayController
extends Control

signal replay_step_requested(step_index: int)
signal replay_finished()

var replay_data: Dictionary = {}
var current_step: int = 0
var is_playing: bool = false
var playback_speed: float = 1.0

var timer: Timer

func _ready() -> void:
	timer = Timer.new()
	timer.one_shot = true
	add_child(timer)
	timer.timeout.connect(_on_timer_timeout)

func setup_replay(data: Dictionary) -> void:
	replay_data = data
	current_step = 0
	is_playing = false
	timer.stop()

func next_step() -> void:
	if current_step < replay_data["tricks"].size():
		current_step += 1
		replay_step_requested.emit(current_step)
		if is_playing:
			_start_timer()
		else:
			replay_step_requested.emit(current_step)
	else:
		stop_replay()

func prev_step() -> void:
	if current_step > 0:
		current_step -= 1
		replay_step_requested.emit(current_step)
	else:
		current_step = 0
		replay_step_requested.emit(0)

func play() -> void:
	if current_step >= replay_data["tricks"].size():
		current_step = 0
	is_playing = true
	_start_timer()

func pause() -> void:
	is_playing = false
	timer.stop()

func stop_replay() -> void:
	is_playing = false
	timer.stop()
	replay_finished.emit()

func _start_timer() -> void:
	timer.start(1.0 / playback_speed)

func _on_timer_timeout() -> void:
	if is_playing:
		next_step()
		if current_step >= replay_data["tricks"].size():
			stop_replay()
