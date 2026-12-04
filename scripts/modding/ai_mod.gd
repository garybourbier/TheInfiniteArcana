extends "res://scripts/modding/mod_base.gd"

## IA scriptable (mission 0019) : le manifeste porte le source GDScript d'un
## agent qui étend AIBase. Le script est vérifié (ModSandbox) puis compilé à la
## demande ; `instantiate_ai()` rend un agent prêt pour un tournoi ou une partie.

const Sandbox = preload("res://scripts/modding/mod_sandbox.gd")

var script_source := ""
var last_error := ""

func _init(source_manifest: Dictionary = {}, dir: String = "") -> void:
	super._init(source_manifest, dir)
	script_source = str(manifest.get("script", ""))

func is_safe() -> bool:
	return bool(Sandbox.scan(script_source)["safe"])

func instantiate_ai():
	last_error = ""
	var verdict := Sandbox.scan(script_source)
	if not verdict["safe"]:
		last_error = "sandbox : %s" % verdict["reason"]
		push_error(last_error)
		return null
	var script := GDScript.new()
	script.source_code = Sandbox.prepare(script_source)
	var status := script.reload()
	if status != OK:
		last_error = "compilation refusée (%s)" % error_string(status)
		push_error(last_error)
		return null
	var instance = script.new()
	if instance == null:
		last_error = "instanciation impossible"
		return null
	if not instance.has_method("choose_move"):
		last_error = "l'IA doit exposer choose_move()"
		return null
	return instance
