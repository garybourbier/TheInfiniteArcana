class_name ModLoader
extends RefCounted

## Chargeur de mods (mission 0019).
##
## Structure sur disque (user://mods/) :
##   <dossier>/manifest.json   (+ assets à côté)
##   <fichier>.json / .gdmod   (manifeste seul)
##
## Le chargeur ne compile jamais un mod de lui-même : un script d'IA n'est
## compilé qu'au moment de `AIMod.instantiate_ai()`, après le contrôle statique
## de ModSandbox. Les écritures disque se limitent à user://mods/ (découverte,
## export d'un zip partageable).

const MOD_DIR := "user://mods/"
const MANIFEST_NAMES := ["manifest.json", "mod.json"]
const REQUIRED_FIELDS := ["id", "name", "version", "type"]

const Semver = preload("res://scripts/modding/mod_semver.gd")
const Sandbox = preload("res://scripts/modding/mod_sandbox.gd")
const ModScript = preload("res://scripts/modding/mod_base.gd")
const DeckModScript = preload("res://scripts/modding/deck_mod.gd")
const RulesModScript = preload("res://scripts/modding/rules_mod.gd")
const AIModScript = preload("res://scripts/modding/ai_mod.gd")
const ThemeModScript = preload("res://scripts/modding/theme_mod.gd")

## id -> tableau de manifestes (une entrée par version).
var registered_mods: Dictionary = {}
## Dernier refus, lisible par l'appelant (GDScript n'a pas d'exception).
var last_error := ""

func _init() -> void:
	last_error = ""
	DirAccess.make_dir_recursive_absolute(MOD_DIR)

func has_error() -> bool:
	return not last_error.is_empty()

# --- Découverte ------------------------------------------------------------

## Rend [{path, dir, manifest}] trié par id. Ne lève pas : un manifeste illisible
## est signalé par push_warning et ignoré.
func discover_mods() -> Array:
	var found: Array = []
	var dir := DirAccess.open(MOD_DIR)
	if dir == null:
		last_error = "dossier de mods inaccessible : %s" % MOD_DIR
		return found
	dir.list_dir_begin()
	var entry := dir.get_next()
	while entry != "":
		if not entry.begins_with("."):
			var full := MOD_DIR.path_join(entry)
			if dir.current_is_dir():
				for name in MANIFEST_NAMES:
					var path := full.path_join(name)
					if FileAccess.file_exists(path):
						var manifest := _read_manifest(path)
						if not manifest.is_empty():
							found.append({"path": path, "dir": full, "manifest": manifest})
						break
			elif entry.ends_with(".json") or entry.ends_with(".gdmod"):
				var manifest := _read_manifest(full)
				if not manifest.is_empty():
					found.append({"path": full, "dir": MOD_DIR, "manifest": manifest})
		entry = dir.get_next()
	dir.list_dir_end()
	found.sort_custom(func(a, b): return str(a["manifest"].get("id", "")) < str(b["manifest"].get("id", "")))
	return found

func _read_manifest(path: String) -> Dictionary:
	var text := FileAccess.get_file_as_string(path)
	if text.strip_edges().is_empty():
		push_warning("manifeste vide : %s" % path)
		return {}
	var data = JSON.parse_string(text)
	if not data is Dictionary:
		push_warning("manifeste illisible (JSON) : %s" % path)
		return {}
	return data

# --- Validation et chargement ---------------------------------------------

## Vérifie les champs obligatoires, le type, la version semver, les dépendances
## et, pour une IA, le script (sandbox). Renseigne last_error en cas de refus.
func validate_manifest(manifest: Dictionary) -> bool:
	last_error = ""
	if manifest.is_empty():
		last_error = "manifeste vide"
		return false
	for field in REQUIRED_FIELDS:
		if not manifest.has(field) or str(manifest[field]).strip_edges().is_empty():
			last_error = "champ obligatoire manquant : %s" % field
			return false
	if not ModScript.TYPES.has(str(manifest["type"])):
		last_error = "type inconnu : %s" % manifest["type"]
		return false
	if not Semver.is_valid(str(manifest["version"])):
		last_error = "version non semver : %s" % manifest["version"]
		return false
	var depends = manifest.get("depends", [])
	if not depends is Array:
		last_error = "depends doit être un tableau"
		return false
	for dep in depends:
		if str(dep).strip_edges().is_empty():
			last_error = "dépendance sans identifiant"
			return false
	if str(manifest["type"]) == ModScript.TYPE_AI:
		var verdict := Sandbox.scan(str(manifest.get("script", "")))
		if not verdict["safe"]:
			last_error = "sandbox : %s" % verdict["reason"]
			return false
	return true

func load_mod(manifest: Dictionary, source_dir: String = ""):
	if not validate_manifest(manifest):
		return null
	match str(manifest["type"]):
		ModScript.TYPE_DECK:
			return DeckModScript.new(manifest, source_dir)
		ModScript.TYPE_RULES:
			return RulesModScript.new(manifest, source_dir)
		ModScript.TYPE_AI:
			return AIModScript.new(manifest, source_dir)
		ModScript.TYPE_THEME:
			return ThemeModScript.new(manifest, source_dir)
	last_error = "type inconnu : %s" % manifest["type"]
	return null

# --- Registre et versions --------------------------------------------------

## Enregistre un manifeste sous son id. Un même couple id/version n'entre
## qu'une fois ; une version non semver est refusée.
func register_mod(manifest: Dictionary) -> bool:
	last_error = ""
	var id := str(manifest.get("id", "")).strip_edges()
	if id.is_empty():
		last_error = "mod sans id"
		return false
	var version := str(manifest.get("version", ""))
	if not Semver.is_valid(version):
		last_error = "version non semver pour %s : %s" % [id, version]
		return false
	if not registered_mods.has(id):
		registered_mods[id] = []
	for existing in registered_mods[id]:
		if str(existing.get("version", "")) == version:
			return true
	registered_mods[id].append(manifest.duplicate(true))
	return true

func is_registered(id: String) -> bool:
	return registered_mods.has(id) and not (registered_mods[id] as Array).is_empty()

func get_latest_version(id: String) -> String:
	if not registered_mods.has(id):
		return ""
	var best := ""
	for manifest in registered_mods[id]:
		var version := str(manifest.get("version", ""))
		if best.is_empty() or Semver.compare(version, best) > 0:
			best = version
	return best

## Version la plus récente qui satisfait l'intervalle, ou "" si aucune.
func find_compatible(id: String, range_text: String) -> String:
	if not registered_mods.has(id):
		return ""
	var best := ""
	for manifest in registered_mods[id]:
		var version := str(manifest.get("version", ""))
		if not Semver.satisfies(version, range_text):
			continue
		if best.is_empty() or Semver.compare(version, best) > 0:
			best = version
	return best

func _latest_manifest(id: String) -> Dictionary:
	if not registered_mods.has(id):
		return {}
	var best: Dictionary = {}
	for manifest in registered_mods[id]:
		if best.is_empty() or Semver.compare(str(manifest.get("version", "")), str(best.get("version", ""))) > 0:
			best = manifest
	return best

# --- Ordre de chargement ---------------------------------------------------

## Ordre topologique : une dépendance passe avant celui qui la demande.
## Rend [] et renseigne last_error sur dépendance manquante ou cycle.
func resolve_load_order(mod_ids: Array) -> Array:
	last_error = ""
	var order: Array = []
	var state := {}
	for id in mod_ids:
		if not _visit(str(id), state, order):
			return []
	return order

func _visit(id: String, state: Dictionary, order: Array) -> bool:
	var seen := int(state.get(id, -1))
	if seen == 1:
		return true
	if seen == 0:
		last_error = "dépendance circulaire : %s" % id
		return false
	var manifest := _latest_manifest(id)
	if manifest.is_empty():
		last_error = "mod introuvable : %s" % id
		return false
	state[id] = 0
	var depends = manifest.get("depends", [])
	if depends is Array:
		for dep in depends:
			if not _visit(str(dep), state, order):
				return false
	state[id] = 1
	order.append(id)
	return true

# --- Export partageable ----------------------------------------------------

## Écrit un zip : manifest.json, assets/<nom> et cards/<fichier> pour les images
## de cartes. Les chemins relatifs sont résolus depuis source_dir (le dossier du
## manifeste). Un asset absent est ignoré avec un avertissement.
func export_mod(mod, path: String) -> bool:
	last_error = ""
	if mod == null or not mod.has_method("get_manifest"):
		last_error = "mod invalide"
		return false
	var packer := ZIPPacker.new()
	var status := packer.open(path)
	if status != OK:
		last_error = "ouverture du zip refusée (%s)" % error_string(status)
		return false
	var manifest: Dictionary = mod.get_manifest()
	_write_text(packer, "manifest.json", JSON.stringify(manifest, "  "))
	if mod.has_method("get_assets"):
		_export_assets(packer, mod.get_assets(), mod.source_dir)
	var cards = manifest.get("cards", [])
	if cards is Array:
		for entry in cards:
			if not entry is Dictionary:
				continue
			var image := str(entry.get("image", ""))
			if image.is_empty():
				continue
			_write_file(packer, "cards/%s" % image.get_file(), image, mod.source_dir)
	packer.close()
	return true

func _export_assets(packer: ZIPPacker, assets: Dictionary, source_dir: String) -> void:
	for name in assets:
		_write_file(packer, "assets/%s" % str(name), str(assets[name]), source_dir)

func _write_text(packer: ZIPPacker, archive_path: String, text: String) -> void:
	if packer.start_file(archive_path) != OK:
		push_warning("zip : entrée refusée %s" % archive_path)
		return
	packer.write_file(text.to_utf8_buffer())
	packer.close_file()

func _write_file(packer: ZIPPacker, archive_path: String, source_path: String, source_dir: String) -> void:
	var resolved := _resolve_source(source_path, source_dir)
	if resolved.is_empty() or not FileAccess.file_exists(resolved):
		push_warning("asset absent, ignoré : %s" % source_path)
		return
	var bytes := FileAccess.get_file_as_bytes(resolved)
	if packer.start_file(archive_path) != OK:
		push_warning("zip : entrée refusée %s" % archive_path)
		return
	packer.write_file(bytes)
	packer.close_file()

func _resolve_source(path_text: String, source_dir: String) -> String:
	if path_text.begins_with("res://") or path_text.begins_with("user://"):
		return path_text
	if path_text.is_absolute_path():
		return path_text
	if source_dir.is_empty():
		return path_text
	return source_dir.path_join(path_text)
