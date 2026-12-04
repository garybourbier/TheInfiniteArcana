extends Camera2D

## Secousse d'écran (mission 0016).
##
## Trois événements forts du jeu ont une intensité et une durée propres. Le
## déplacement est tiré aléatoirement (graine fixe pour la reproductibilité) et
## décroît exponentiellement : la secousse s'éteint vite au lieu de s'arrêter
## net.

const PRESETS := {
	"excuse": {"intensity": 8.0, "duration": 0.4},
	"petit_bout": {"intensity": 6.0, "duration": 0.3},
	"chelem": {"intensity": 12.0, "duration": 0.8},
}

const DECAY := 4.0
const SEED := 20261203

var _intensity := 0.0
var _duration := 0.0
var _elapsed := 0.0
var _max_offset := 0.0
var _rng := RandomNumberGenerator.new()
var _seeded := false


func _ready() -> void:
	if not _seeded:
		_rng.seed = SEED
		_seeded = true
	set_process(false)


func start_shake(intensity: float, duration: float) -> void:
	if not _seeded:
		_rng.seed = SEED
		_seeded = true
	_intensity = maxf(intensity, 0.0)
	_duration = maxf(duration, 0.0)
	_elapsed = 0.0
	_max_offset = 0.0
	offset = Vector2.ZERO
	set_process(_duration > 0.0)


func start_shake_for(event_name: String) -> void:
	var preset: Dictionary = PRESETS.get(event_name, {})
	if preset.is_empty():
		return
	start_shake(float(preset["intensity"]), float(preset["duration"]))


func _process(delta: float) -> void:
	if _duration <= 0.0:
		return
	_elapsed += delta
	var t := clampf(_elapsed / _duration, 0.0, 1.0)
	var amplitude := _intensity * exp(-DECAY * t)
	var direction := Vector2(_rng.randf_range(-1.0, 1.0), _rng.randf_range(-1.0, 1.0)).normalized()
	offset = direction * amplitude
	_max_offset = maxf(_max_offset, offset.length())
	if t >= 1.0:
		offset = Vector2.ZERO
		_duration = 0.0
		set_process(false)


func get_max_shake_offset() -> float:
	return _max_offset


func get_intensity() -> float:
	return _intensity


func is_shaking() -> bool:
	return _duration > 0.0
