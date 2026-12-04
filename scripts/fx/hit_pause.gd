extends RefCounted

## Système Hit-Pause (Mission 23 — Polish).
##
## Figé global du temps (Engine.time_scale = 0) pour un effet "punch" à l'impact,
## tout en laissant l'UI critique (menus, aide, accessibilité) fonctionner.
## Respecte `accessibility/reduced_motion` → désactivé.
##
## Note : _process() doit être appelé depuis un Node global (HitPauseProcessor).

const MAX_DURATION := 0.5

static var _paused := false
static var _remaining := 0.0
static var _previous_scale := 1.0
static var _listeners: Array[Callable] = []


static func hit_pause(duration: float) -> void:
	## Déclenche un hit-pause de `duration` secondes.
	## Si un hit-pause est déjà actif, prolonge au maximum.
	if ProjectSettings.get_setting("accessibility/reduced_motion", false):
		return
	duration = clampf(duration, 0.0, MAX_DURATION)
	if duration <= 0.0:
		return
	if _paused:
		_remaining = maxf(_remaining, duration)
	else:
		_previous_scale = Engine.time_scale
		Engine.time_scale = 0.0
		_paused = true
		_remaining = duration
		# Notifier les listeners (UI critique)
		for listener in _listeners:
			listener.call(true)


static func tick(delta: float) -> void:
	## Appelé chaque frame par HitPauseProcessor (temps réel non affecté par time_scale).
	if not _paused:
		return
	var real_delta := delta
	if real_delta <= 0.0:
		real_delta = 1.0 / 60.0
	_remaining -= real_delta
	if _remaining <= 0.0:
		_resume()


static func _resume() -> void:
	_paused = false
	_remaining = 0.0
	Engine.time_scale = _previous_scale
	for listener in _listeners:
		listener.call(false)


static func register_listener(callable: Callable) -> void:
	## Enregistre un listener pour réagir à l'état de pause (ex: UI critique).
	if not _listeners.has(callable):
		_listeners.append(callable)


static func unregister_listener(callable: Callable) -> void:
	_listeners.erase(callable)


static func is_paused() -> bool:
	return _paused


static func get_remaining() -> float:
	return _remaining