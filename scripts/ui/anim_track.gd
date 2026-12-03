extends RefCounted

## Piste d'interpolation élémentaire (mission 0016).
##
## Une piste a une valeur de départ, une valeur d'arrivée, une durée, un retard
## et une courbe d'easing. Elle se pilote avec step(delta) plutôt qu'avec une
## horloge de moteur : les animations restent déterministes dans les tests
## headless, et une action interrompue se réduit à jeter sa piste.

const Easing = preload("res://scripts/ui/easing.gd")

var from: Variant
var to: Variant
var duration: float
var ease_type: int
var delay: float
var elapsed := 0.0
var finished := false


func _init(p_from: Variant, p_to: Variant, p_duration: float, p_ease: int = Easing.EASE_LINEAR, p_delay: float = 0.0) -> void:
	from = p_from
	to = p_to
	duration = maxf(p_duration, 0.0001)
	ease_type = p_ease
	delay = maxf(p_delay, 0.0)


## Avance la piste ; renvoie false quand elle vient de se terminer.
func step(delta: float) -> bool:
	if finished:
		return false
	elapsed += delta
	if elapsed - delay >= duration:
		finished = true
		return false
	return true


func progress() -> float:
	return Easing.apply(ease_type, clampf((elapsed - delay) / duration, 0.0, 1.0))


func value() -> Variant:
	if typeof(from) == TYPE_VECTOR2:
		return (from as Vector2).lerp(to, progress())
	return lerpf(float(from), float(to), progress())
