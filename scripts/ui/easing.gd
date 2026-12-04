extends RefCounted

## Courbes d'easing partagées par les animations de cartes (mission 0016).
##
## Les constantes portent les noms de la fiche de mission. apply() renvoie une
## progression interpolée : [0, 1] pour les courbes classiques, avec
## dépassement pour EASE_OUT_BACK (le « pop » du retour de carte).

const EASE_LINEAR := 0
const EASE_OUT_QUAD := 1
const EASE_OUT_BACK := 2
const EASE_OUT_ELASTIC := 3
const EASE_IN_QUART := 4

const BACK_OVERSHOOT := 1.70158


static func apply(ease_type: int, t: float) -> float:
	var clamped := clampf(t, 0.0, 1.0)
	match ease_type:
		EASE_OUT_QUAD:
			return 1.0 - pow(1.0 - clamped, 2.0)
		EASE_OUT_BACK:
			var c1 := BACK_OVERSHOOT
			var c3 := c1 + 1.0
			var shifted := clamped - 1.0
			return 1.0 + c3 * pow(shifted, 3.0) + c1 * pow(shifted, 2.0)
		EASE_OUT_ELASTIC:
			if clamped == 0.0 or clamped == 1.0:
				return clamped
			var c4 := TAU / 3.0
			return pow(2.0, -10.0 * clamped) * sin((clamped * 10.0 - 0.75) * c4) + 1.0
		EASE_IN_QUART:
			return pow(clamped, 4.0)
	return clamped


static func name_of(ease_type: int) -> String:
	match ease_type:
		EASE_OUT_QUAD:
			return "ease_out_quad"
		EASE_OUT_BACK:
			return "ease_out_back"
		EASE_OUT_ELASTIC:
			return "ease_out_elastic"
		EASE_IN_QUART:
			return "ease_in_quart"
	return "linear"
