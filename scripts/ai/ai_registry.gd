class_name AIRegistry
extends RefCounted

## Registre des IA disponibles pour un tournoi (mission 0018) : identifiant,
## instance, métadonnées. `create()` reconstruit un agent depuis son type et ses
## paramètres, ce qui permet de reprendre un tournoi sauvegardé sans garder les
## objets en mémoire.

const RandomAgent = preload("res://scripts/ai/ai_random.gd")
const FirstLegalAgent = preload("res://scripts/ai/ai_first_legal.gd")
const GreedyAgent = preload("res://scripts/ai/ai_greedy.gd")
const PointHunterAgent = preload("res://scripts/ai/ai_point_hunter.gd")
const HardAgent = preload("res://scripts/ai/ai_hard.gd")
const HardModeBAgent = preload("res://scripts/ai/ai_hard_mode_b.gd")

var _ids: Array[String] = []
var _agents: Array = []
var _metadata: Array = []

func register(id: String, agent, metadata: Dictionary = {}) -> bool:
	if id.is_empty() or agent == null or not agent.has_method("choose_move"):
		return false
	if _ids.has(id):
		return false
	_ids.append(id)
	_agents.append(agent)
	_metadata.append(metadata.duplicate(true))
	# Les classements et exports d'un tournoi portent l'identifiant du registre.
	agent.label = id
	return true

func unregister(id: String) -> bool:
	var index := _ids.find(id)
	if index < 0:
		return false
	_ids.remove_at(index)
	_agents.remove_at(index)
	_metadata.remove_at(index)
	return true

func clear() -> void:
	_ids.clear()
	_agents.clear()
	_metadata.clear()

func count() -> int:
	return _ids.size()

func has(id: String) -> bool:
	return _ids.has(id)

func ids() -> Array[String]:
	return _ids.duplicate()

# `get` est un mot-clé d'accesseur en GDScript : la méthode porte un autre nom.
func get_agent(id: String):
	var index := _ids.find(id)
	return _agents[index] if index >= 0 else null

func get_metadata(id: String) -> Dictionary:
	var index := _ids.find(id)
	if index < 0:
		return {}
	return (_metadata[index] as Dictionary).duplicate(true)

func list_all() -> Array:
	return _agents.duplicate()

## Instancie un agent depuis son type (`get_id()`) et ses paramètres.
static func create(kind: String, params: Dictionary = {}):
	match kind:
		"random":
			return RandomAgent.new(int(params.get("seed", 0)))
		"first_legal":
			return FirstLegalAgent.new()
		"greedy":
			return GreedyAgent.new()
		"point_hunter":
			return PointHunterAgent.new()
		"hard":
			return HardAgent.new()
		"hard_mode_b":
			return HardModeBAgent.new()
	return null
