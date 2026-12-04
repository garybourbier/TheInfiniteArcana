extends Node

## Processeur global pour le hit-pause (Mission 23).
## Doit être dans l'arbre de scène pour recevoir _process.

func _process(delta: float) -> void:
	var HitPause = preload("res://scripts/fx/hit_pause.gd")
	HitPause.tick(delta)