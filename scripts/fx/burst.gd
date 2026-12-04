extends CPUParticles2D

## Bouffée de particules one-shot (mission 0016).
##
## CPUParticles2D ne tient aucun compteur d'émissions : une bouffée one-shot
## émet exactement `amount` particules, c'est ce que renvoie emitted_count.

func get_emitted_count() -> int:
	return amount


## Rejoue la bouffée à un endroit donné (coordonnées locales au parent).
func play_at(where: Vector2) -> void:
	position = where
	if is_inside_tree():
		restart()
	emitting = true


func stop_burst() -> void:
	emitting = false
