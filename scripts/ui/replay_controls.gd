extends Control

signal replay_finished()
signal replay_step_requested()

var timer: Timer
var is_replaying := false
var current_step := 0
var replay_data: Dictionary = {}
var step_delay := 1.0 # secondes entre chaque étape

func _ready() -> void:
	timer = Timer.new()
	timer.connect("timeout", Callable(self, "_on_timer_timeout"))
	add_child(timer)

func setup_replay(data: Dictionary) -> void:
	replay_data = data
	current_step = 0
	is_replaying = false

func next_step() -> void:
	if current_step < replay_data["tricks"].size():
		emit_signal("replay_step_requested")
		current_step += 1
		if current_step >= replay_data["tricks"].size():
			emit_signal("replay_finished")

func prev_step() -> void:
	if current_step > 0:
		current_step -= 1

func play() -> void:
	is_replaying = true
	timer.start(step_delay)

func pause() -> void:
	is_replaying = false
	timer.stop()

func stop_replay() -> void:
	is_replaying = false
	timer.stop()
	current_step = 0

func _on_timer_timeout() -> void:
	if is_replaying:
		next_step()