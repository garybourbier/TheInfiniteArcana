extends "res://scripts/modding/mod_base.gd"

## Thème visuel et sonore (mission 0019) : couleurs, assets (dos de carte,
## feutre, cadres, particules), sons et police. Les chemins restent déclaratifs ;
## ThemeManager les rend disponibles au reste du jeu.

func get_colors() -> Dictionary:
	var colors := {}
	var raw = manifest.get("colors", {})
	if not raw is Dictionary:
		return colors
	for key in raw:
		var text := str(raw[key])
		if Color.html_is_valid(text):
			colors[str(key)] = Color(text)
		else:
			push_warning("thème %s : couleur invalide pour %s (%s)" % [get_id(), key, text])
	return colors

func get_sounds() -> Dictionary:
	var raw = manifest.get("sounds", {})
	return raw if raw is Dictionary else {}

func get_font() -> String:
	return str(manifest.get("font", ""))
