extends "res://scripts/modding/mod_base.gd"

## Variante de règles (mission 0019) : nombre de joueurs, taille de main et de
## talon, déclarations, barème, règle de l'Excuse. Le moteur actuel est un duel
## à deux sièges : une variante à 3 joueurs se charge et s'expose, mais seule
## une variante à 2 joueurs change la donne (TarotGame._duel_hand_size).

func get_player_count() -> int:
	return int(manifest.get("player_count", 4))

func get_hand_size() -> int:
	return int(manifest.get("hand_size", 18))

func get_talon_size() -> int:
	return int(manifest.get("talon_size", 6))

func get_declarations() -> Array:
	var raw = manifest.get("declarations", [])
	return raw if raw is Array else []

func get_scoring() -> Dictionary:
	var raw = manifest.get("scoring", {})
	return raw if raw is Dictionary else {}

func get_excuse_rule() -> String:
	return str(manifest.get("excuse_rule", "traditional"))

func is_dog_visible() -> bool:
	return bool(manifest.get("dog_visible", false))

## Le moteur ne distribue que deux mains : au-delà, la variante est décrite
## mais pas appliquée à la donne.
func fits_duel() -> bool:
	return get_player_count() == 2
