extends RefCounted

# Mission 0015 — polices de secours par écriture et direction d'écriture.
#
# Une police par écriture (voir assets/fonts/README.md) : les langues latines,
# cyrilliques et grecques partagent ui_font.ttf (DejaVu Sans) ; les autres
# scripts ont leur Noto dédié. `NotoSansCJK-subset.ttf` est un sous-ensemble du
# Noto Sans CJK réduit aux glyphes du catalogue (24 Ko au lieu de 18 Mo).
#
# Les .ttf sont chargés par load_dynamic_font() : pas besoin de la passe
# d'import de l'éditeur, ce qui rend la suite de tests utilisable en headless.

const SCRIPT_FONTS := {
	"LATN": "res://assets/fonts/ui_font.ttf",
	"CYRL": "res://assets/fonts/ui_font.ttf",
	"GREK": "res://assets/fonts/ui_font.ttf",
	"ARAB": "res://assets/fonts/NotoSansArabic-Regular.ttf",
	"HEBR": "res://assets/fonts/NotoSansHebrew-Regular.ttf",
	"THAI": "res://assets/fonts/NotoSansThai-Regular.ttf",
	"DEVA": "res://assets/fonts/NotoSansDevanagari-Regular.ttf",
	"BENG": "res://assets/fonts/NotoSansBengali-Regular.ttf",
	"GURU": "res://assets/fonts/NotoSansGurmukhi-Regular.ttf",
	"ARM": "res://assets/fonts/NotoSansArmenian-Regular.ttf",
	"GEOR": "res://assets/fonts/NotoSansGeorgian-Regular.ttf",
	"HAN": "res://assets/fonts/NotoSansCJK-subset.ttf",
	"HANG": "res://assets/fonts/NotoSansCJK-subset.ttf",
}

const DEFAULT_SCRIPT := "LATN"

# Langues dont l'écriture n'est pas latine (tout le reste tombe sur LATN).
const NON_LATIN_LANGUAGES := {
	"ru": "CYRL", "sr": "CYRL", "mk": "CYRL", "bg": "CYRL",
	"kk": "CYRL", "ky": "CYRL", "tg": "CYRL", "mn": "CYRL",
	"el": "GREK", "grc": "GREK",
	"ar": "ARAB", "fa": "ARAB", "ur": "ARAB",
	"he": "HEBR",
	"th": "THAI",
	"hi": "DEVA",
	"bn": "BENG",
	"pa": "GURU",
	"hy": "ARM",
	"ka": "GEOR",
	"zh": "HAN", "ja": "HAN", "ko": "HANG",
}

const RTL_LANGUAGES := ["ar", "he", "fa", "ur"]

static var _fonts: Dictionary = {}

static func script_for_language(language: String) -> String:
	var base := language.split("_")[0].to_lower()
	return NON_LATIN_LANGUAGES.get(base, DEFAULT_SCRIPT)

static func get_font_for_script(script: String) -> Font:
	var key: String = script if SCRIPT_FONTS.has(script) else DEFAULT_SCRIPT
	if _fonts.has(key) and _fonts[key] != null:
		return _fonts[key]
	var path: String = SCRIPT_FONTS[key]
	var font := FontFile.new()
	var err := font.load_dynamic_font(path)
	if err != OK:
		push_error("Police illisible : %s (%s)" % [path, error_string(err)])
		return null
	_fonts[key] = font
	return font

static func get_font_for_language(language: String) -> Font:
	return get_font_for_script(script_for_language(language))

static func is_rtl(language: String) -> bool:
	return RTL_LANGUAGES.has(language.split("_")[0].to_lower())

static func supported_languages() -> PackedStringArray:
	var raw = ProjectSettings.get_setting("internationalization/locale/list", PackedStringArray())
	if raw is PackedStringArray:
		return raw
	if raw is Array:
		return PackedStringArray(raw)
	return PackedStringArray()
