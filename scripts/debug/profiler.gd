extends RefCounted

class_name Profiler

## Profiler simple pour Mission 23 — Performance & Optimisation
## Fournit des marqueurs et un wrapper autour des métriques Godot.

static var frame_times: Array[float] = []
static var frame_count: int = 0
static var fps_samples: Array[float] = []
static var markers: Dictionary = {}

# Cible FPS
const TARGET_FPS := 60
const FRAME_WINDOW := 120  # Fenêtre glissante pour moyenne

## Initialisation - appeler au démarrage
static func init() -> void:
	frame_times.clear()
	fps_samples.clear()
	markers.clear()

## Enregistrer le temps d'une frame (appelé dans _process ou _physics_process)
static func record_frame(delta: float) -> void:
	frame_times.append(delta)
	frame_count += 1

	# Calculer FPS glissant
	if frame_times.size() >= 1:
		var fps := 1.0 / delta if delta > 0 else 0.0
		fps_samples.append(fps)
		if fps_samples.size() > FRAME_WINDOW:
			fps_samples.pop_front()

## Marqueur de performance
static func mark_start(name: String) -> void:
	markers[name] = {
		"start": Time.get_ticks_usec(),
		"duration": 0
	}

static func mark_end(name: String) -> int:
	if not markers.has(name):
		return 0
	var elapsed := Time.get_ticks_usec() - markers[name]["start"]
	markers[name]["duration"] = elapsed
	return elapsed

## Accesseurs
static func get_average_fps() -> float:
	if fps_samples.is_empty():
		return 0.0
	var sum := 0.0
	for fps in fps_samples:
		sum += fps
	return sum / fps_samples.size()

static func get_fps() -> float:
	if frame_times.is_empty() or frame_times[-1] == 0:
		return 0.0
	return 1.0 / frame_times[-1]

static func get_markers() -> Dictionary:
	return markers.duplicate(true)

static func get_marker_duration(name: String) -> int:
	if not markers.has(name):
		return 0
	return markers[name]["duration"]

static func export_json() -> Dictionary:
	return {
		"timestamp": Time.get_unix_time_from_system(),
		"average_fps": get_average_fps(),
		"current_fps": get_fps(),
		"frame_count": frame_count,
		"markers": markers.duplicate(true),
		"target_fps": TARGET_FPS,
		"below_target": get_average_fps() < TARGET_FPS
	}

static func reset() -> void:
	init()

## Vérification de performance
static func check_fps_threshold(threshold: float = 55.0) -> bool:
	"""Retourne vrai si le FPS moyen est au-dessus du seuil."""
	return get_average_fps() >= threshold

static func get_performance_status() -> Dictionary:
	var avg_fps := get_average_fps()
	return {
		"fps": avg_fps,
		"status": "good" if avg_fps >= TARGET_FPS else ("warning" if avg_fps >= TARGET_FPS * 0.9 else "critical"),
		"target_fps": TARGET_FPS
	}