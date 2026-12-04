class_name Mod
extends RefCounted

## Manifeste d'un mod (mission 0019). Les sous-classes DeckMod, RulesMod,
## AIMod et ThemeMod interprètent chacune un type de contenu ; elles sont
## chargées par chemin (extends "res://...") pour rester utilisables sans
## passage par l'éditeur, qui seul remplit le cache des `class_name`.

const TYPE_DECK := "deck"
const TYPE_RULES := "rules"
const TYPE_AI := "ai"
const TYPE_THEME := "theme"
const TYPES := [TYPE_DECK, TYPE_RULES, TYPE_AI, TYPE_THEME]

var manifest: Dictionary = {}
## Dossier du manifeste sur disque (user://mods/<id>/ par exemple) : sert à
## résoudre les chemins d'assets relatifs, par exemple à l'export.
var source_dir := ""

func _init(source_manifest: Dictionary = {}, dir: String = "") -> void:
	manifest = source_manifest.duplicate(true)
	source_dir = dir

func get_id() -> String:
	return str(manifest.get("id", ""))

func get_name() -> String:
	return str(manifest.get("name", ""))

func get_version() -> String:
	return str(manifest.get("version", ""))

func get_type() -> String:
	return str(manifest.get("type", ""))

func get_author() -> String:
	return str(manifest.get("author", ""))

func get_manifest() -> Dictionary:
	return manifest.duplicate(true)

func get_depends() -> Array:
	var raw = manifest.get("depends", [])
	return raw if raw is Array else []

func get_assets() -> Dictionary:
	var raw = manifest.get("assets", {})
	return raw if raw is Dictionary else {}

func get_asset(name: String) -> String:
	return str(get_assets().get(name, ""))
