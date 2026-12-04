class_name ModSandbox
extends RefCounted

## Contrôle statique des scripts de mods (mission 0019).
##
## GDScript ne permet pas d'exécuter un script dans une vraie prison : un mod
## qui appelle FileAccess lit ce que le processus peut lire. La seule barrière
## honnête est donc de refuser le script avant de le compiler, en cherchant les
## accès au disque, au réseau et aux réglages du moteur, ainsi que les chemins
## qui sortent de user://mods/. C'est un filtre textuel, contournable par un
## auteur déterminé (concaténation, appel indirect) : il arrête les maladresses
## et les scripts copiés tels quels, pas un attaquant.

const FORBIDDEN := [
	"FileAccess", "DirAccess", "ResourceLoader", "ResourceSaver",
	"ProjectSettings", "ClassDB", "Engine.", "OS.",
	"HTTPRequest", "HTTPClient", "StreamPeer", "PacketPeer", "TCPServer", "UDPServer",
	"WebSocketPeer", "JavaScriptBridge", "JavaClass", "DisplayServer",
	"EditorInterface", "FileDialog",
]
const PATH_ESCAPES := ["user://../", "../", "/etc/", "/home/", "/proc/", "/sys/", "C:\\"]

## Rend {"safe": bool, "reason": String}. Le motif est lisible tel quel dans
## ModLoader.last_error.
static func scan(source: String) -> Dictionary:
	if source.strip_edges().is_empty():
		return {"safe": false, "reason": "script vide"}
	for token in FORBIDDEN:
		if source.contains(token):
			return {"safe": false, "reason": "accès interdit « %s »" % token}
	for token in PATH_ESCAPES:
		if source.contains(token):
			return {"safe": false, "reason": "chemin hors user://mods « %s »" % token}
	if source.contains("preload(") or source.contains("load("):
		return {"safe": false, "reason": "chargement de ressource interdit"}
	return {"safe": true, "reason": ""}

## Remplace `extends AIBase` / `extends Mod` par le chemin du script de base :
## le cache des class_name n'est rempli que par l'éditeur, et la PREUVE lance
## le test avec --script. Un mod écrit à la main garde donc `extends AIBase`.
static func prepare(source: String) -> String:
	var regex := RegEx.new()
	if regex.compile("(?m)^extends\\s+(AIBase|Mod|RefCounted)\\s*(?:#.*)?$") != OK:
		return source
	var found := regex.search(source)
	if found == null:
		return source
	var base := found.get_string(1)
	var replacement := "extends " + base
	if base == "AIBase":
		replacement = "extends \"res://scripts/ai/ai_base.gd\""
	elif base == "Mod":
		replacement = "extends \"res://scripts/modding/mod_base.gd\""
	return source.substr(0, found.get_start()) + replacement + source.substr(found.get_end())
