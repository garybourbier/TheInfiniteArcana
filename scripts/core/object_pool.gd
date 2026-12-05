extends RefCounted

class_name ObjectPool

## Pool d'objets pour Mission 23 — Performance & Optimisation
## Réutilise les instances au lieu de créer/détruire constamment.

var _pooled_objects: Dictionary = {}
var _preallocated_count: int = 0

## Initialiser le pool avec un type d'objet
func init(object_type: String, initial_size: int = 10, scene_path: String = "") -> void:
	if _pooled_objects.has(object_type):
		return

	_pooled_objects[object_type] = {
		"available": [],
		"in_use": [],
		"scene_path": scene_path,
		"node_type": object_type
	}

	# Pré-allouer les objets
	if scene_path != "":
		var scene := load(scene_path) as PackedScene
		if scene:
			for i in range(initial_size):
				var instance := scene.instantiate()
				instance.name = object_type + "_pooled_" + str(i)
				_pooled_objects[object_type]["available"].append(instance)
				_preallocated_count += 1

## Obtenir un objet du pool
func acquire(object_type: String) -> Node:
	if not _pooled_objects.has(object_type):
		push_warning("ObjectPool: type '%s' non initialisé" % object_type)
		return null

	var pool := _pooled_objects[object_type]

	if pool["available"].size() > 0:
		var obj := pool["available"].pop_back()
		pool["in_use"].append(obj)
		return obj

	# Pas d'objet disponible, créer un nouveau (fallback)
	var scene_path := pool.get("scene_path", "")
	if scene_path != "":
		var scene := load(scene_path) as PackedScene
		if scene:
			var new_obj := scene.instantiate()
			pool["in_use"].append(new_obj)
			_preallocated_count += 1
			return new_obj

	return null

## Rendre un objet au pool
func release(object_type: String, obj: Node) -> void:
	if not _pooled_objects.has(object_type):
		obj.queue_free()
		return

	var pool := _pooled_objects[object_type]

	if pool["in_use"].has(obj):
		pool["in_use"].erase(obj)
		pool["available"].append(obj)

		# Reset de l'objet
		if obj.has_method("reset_pool_state"):
			obj.reset_pool_state()

## Nettoyer les objets non utilisés
func cleanup_unused() -> void:
	for type in _pooled_objects:
		var pool := _pooled_objects[type]
		for obj in pool["available"]:
			if obj and obj.get_instance_id() != 0:
				obj.queue_free()
		pool["available"].clear()

## Statistiques
func get_pool_stats(object_type: String) -> Dictionary:
	if not _pooled_objects.has(object_type):
		return {}
	var pool := _pooled_objects[object_type]
	return {
		"available": pool["available"].size(),
		"in_use": pool["in_use"].size(),
		"total": pool["available"].size() + pool["in_use"].size()
	}

func get_all_stats() -> Dictionary:
	var stats := {}
	for type in _pooled_objects:
		stats[type] = get_pool_stats(type)
	stats["preallocated_count"] = _preallocated_count
	return stats

## Singleton
static var _instance: ObjectPool = null

static func get_singleton() -> ObjectPool:
	if _instance == null:
		_instance = ObjectPool.new()
	return _instance