class_name TranslationManager
extends Node

## Gestionnaire de localisation - 72 langues supportées
## 69 vivantes + latin + grec ancien + vieux norrois

const LOCALES := {
	"en": "English",
	"fr": "Français",
	"de": "Deutsch",
	"es": "Español",
	"it": "Italiano",
	"pt": "Português",
	"ru": "Русский",
	"zh": "中文",
	"ja": "日本語",
	"ko": "한국어",
	"ar": "العربية",
	"hi": "हिन्दी",
	"tr": "Türkçe",
	"pl": "Polski",
	"nl": "Nederlands",
	"sv": "Svenska",
	"da": "Dansk",
	"no": "Norsk",
	"fi": "Suomi",
	"cs": "Čeština",
	"hu": "Magyar",
	"ro": "Română",
	"bg": "Български",
	"hr": "Hrvatski",
	"sk": "Slovenčina",
	"sl": "Slovenščina",
	"et": "Eesti",
	"lv": "Latviešu",
	"lt": "Lietuvių",
	"el": "Ελληνικά",
	"he": "עברית",
	"th": "ไทย",
	"vi": "Tiếng Việt",
	"id": "Bahasa Indonesia",
	"ms": "Bahasa Melayu",
	"tl": "Tagalog",
	"sw": "Kiswahili",
	"bn": "বাংলা",
	"ta": "தமிழ்",
	"te": "తెలుగు",
	"mr": "मराठी",
	"gu": "ગુજરાતી",
	"kn": "ಕನ್ನಡ",
	"ml": "മലയാളം",
	"pa": "ਪੰਜਾਬੀ",
	"ur": "اردو",
	"fa": "فارسی",
	"uk": "Українська",
	"be": "Беларуская",
	"ka": "ქართული",
	"hy": "Հայերեն",
	"az": "Azərbaycan dili",
	"kk": "Қазақ тілі",
	"uz": "Oʻzbekcha",
	"ky": "Кыргызча",
	"mn": "Монгол",
	"my": "မြန်မာဘာသာ",
	"km": "ភាសាខ្មែរ",
	"lo": "ພາສາລາວ",
	"am": "አማርኛ",
	"ti": "ትግርኛ",
	"om": "Afaan Oromoo",
	"so": "Soomaali",
	"yo": "Yorùbá",
	"ig": "Igbo",
	"ha": "Hausa",
	"zu": "isiZulu",
	"xh": "isiXhosa",
	"af": "Afrikaans",
	"st": "Sesotho",
	"tn": "Setswana",
	"ss": "siSwati",
	"ve": "Tshivenda",
	"ts": "Xitsonga",
	"la": "Latin",
	"grc": "Ἀρχαῖα Ἑλληνική",
	"non": "Dǫnsk tunga"
}

var current_locale := "en"
var translations := {}

func _ready() -> void:
	_load_all_translations()

func _load_all_translations() -> void:
	for code in LOCALES:
		var path := "res://translations/%s.csv" % code
		if ResourceLoader.exists(path):
			var translation := ResourceLoader.load(path)
			translations[code] = translation
		else:
			translations[code] = _create_fallback_translation(code)

func _create_fallback_translation(code: String) -> Translation:
	var t := Translation.new()
	# Clés de base
	t.add_message("", "PETITE", "PETITE")
	t.add_message("", "GARDE", "GARDE")
	t.add_message("", "GARDE_SANS", "GARDE SANS")
	t.add_message("", "GARDE_CONTRE", "GARDE CONTRE")
	t.add_message("", "PASS", "PASS")
	t.add_message("", "CHELEM", "CHELEM")
	t.add_message("", "POIGNEE", "POIGNÉE")
	t.add_message("", "SCORE", "SCORE")
	t.add_message("", "TRICK", "PLI")
	t.add_message("", "ANNOUNCE", "ANNONCE")
	translations[code] = t

func set_locale(locale_code: String) -> bool:
	if locale_code in LOCALES:
		current_locale = locale_code
		TranslationServer.set_locale(locale_code)
		return true
	return false

func tr(key: String) -> String:
	if current_locale in translations:
		return translations[current_locale].get_message("", key)
	return key

func get_available_locales() -> Dictionary:
	return LOCALES.duplicate()

func get_current_locale() -> String:
	return current_locale