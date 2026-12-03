extends SceneTree

# Mission 0015 — accessibilité et localisation.
#
# La fiche décrivait des scènes qui n'existent pas (scenes/ui/hand.tscn,
# trick.tscn, menu.tscn, settings.tscn, button.tscn, card_animation.tscn) et une
# API Godot 3 (InputMap.get_action_list, has_property, fonctions imbriquées).
# L'interface de ce prototype est construite en code par
# scripts/ui/game_controller.gd à partir de scenes/main.tscn : la suite teste
# donc la scène réelle, ses contrôles focusables, sa palette et ses raccourcis.
#
# La fiche annonce 72 langues mais énumère 73 codes : ce sont les 73 qui sont
# générés par tools/generate_translations.py et vérifiés ici.
#
# `_ready()` n'est pas appelé pendant SceneTree._initialize() : la suite tourne
# donc au premier _process(), où la scène est entrée dans l'arbre.

const Fonts = preload("res://scripts/ui/fonts.gd")
const DrawAnimation = preload("res://scripts/ui/draw_animation.gd")
const GameController = preload("res://scripts/ui/game_controller.gd")

const MAIN_SCENE := "res://scenes/main.tscn"
const TRANSLATIONS_DIR := "res://translations/"
const UI_DIR := "res://scripts/ui/"
const MIN_COMPLETENESS := 0.9
const CONTRAST_NORMAL := 4.5
const CONTRAST_LARGE := 3.0

const EXPECTED_LANGUAGES := [
	"en", "fr", "es", "de", "it", "pt", "ru", "zh", "ja", "ko",
	"ar", "hi", "bn", "pa", "jv", "ms", "tl", "vi", "th", "id",
	"tr", "pl", "nl", "el", "he", "fa", "ur", "sw", "yo", "ig",
	"la", "grc", "non",
	"ca", "eu", "gl", "oc", "wa", "fy", "br", "co", "sc", "vec",
	"sr", "hr", "bs", "sl", "mk", "bg", "ro", "hu", "cs", "sk",
	"et", "lv", "lt", "fi", "sv", "da", "no", "nn", "is", "fo",
	"sq", "hy", "ka", "az", "kk", "ky", "uz", "tg", "tk", "mn",
]

const RTL_LANGUAGES := ["ar", "he", "fa", "ur"]

const PLURAL_FORMS := {"en": 2, "fr": 2, "ru": 4, "ar": 6, "pl": 4}

const CATALOG_KEYS := [
	"Nouvelle donne", "Rejouer cette graine", "Trier la main",
	"Journal des plis", "Aide règles", "Fermer",
]

const SCRIPT_SAMPLES := {
	"LATN": "é", "CYRL": "Ж", "GREK": "Ω",
	"ARAB": "ع", "HEBR": "א", "THAI": "ก",
	"DEVA": "अ", "BENG": "ব", "GURU": "ਅ",
	"ARM": "Ա", "GEOR": "ქ", "HAN": "漢", "HANG": "한",
}

const TRANSLATION_SAMPLES := {
	"en": "Close", "fr": "Fermer", "de": "Schließen",
	"ru": "Закрыть", "ar": "إغلاق", "ja": "閉じる",
}

var passed := 0
var failed := 0
var _started := false

func run_test(name: String, condition: bool, msg: String = "") -> void:
	if condition:
		print("[PASS] %s" % name)
		passed += 1
	else:
		printerr("[FAIL] %s%s" % [name, " - " + msg if msg else ""])
		failed += 1

func _initialize() -> void:
	print("=== Accessibility & Localization Tests ===")
	print("[INFO] Godot %s — locale %s — %d langues attendues" % [
		Engine.get_version_info()["string"], TranslationServer.get_locale(), EXPECTED_LANGUAGES.size()])

func _process(_delta: float) -> bool:
	if _started:
		return false
	_started = true
	test_shortcuts()
	test_keyboard_navigation()
	test_accessible_names()
	test_color_contrast()
	test_palette_only()
	test_focus_indicators()
	test_reduced_motion()
	test_language_list()
	test_translation_files()
	test_plural_forms()
	test_font_fallbacks()
	test_rtl_layout()
	test_no_hardcoded_strings()
	TranslationServer.set_locale("fr")
	print("=== Results: %d passed, %d failed ===" % [passed, failed])
	quit(failed)
	return true

# --- outillage --------------------------------------------------------------

func _open_main(locale: String = "fr"):
	TranslationServer.set_locale(locale)
	var scene: Control = load(MAIN_SCENE).instantiate()
	root.add_child(scene)
	return scene

func _close(scene: Node) -> void:
	root.remove_child(scene)
	scene.free()

func _interactive(scene: Node) -> Array[Control]:
	var controls: Array[Control] = []
	for node in scene.find_children("*", "Control", true, false):
		var control := node as Control
		if control is BaseButton or control is LineEdit:
			controls.append(control)
	return controls

func _visible_interactive(scene: Node) -> Array[Control]:
	var controls: Array[Control] = []
	for control in _interactive(scene):
		if control.is_visible_in_tree() and control.focus_mode != Control.FOCUS_NONE:
			controls.append(control)
	return controls

func _find_label(scene: Node, accessibility_name: String) -> Label:
	for node in scene.find_children("*", "Label", true, false):
		var label := node as Label
		if label == null:
			continue
		if label.accessibility_name == accessibility_name or label.accessibility_description == accessibility_name:
			return label
	return null

func _key(keycode: Key) -> InputEventKey:
	var event := InputEventKey.new()
	event.keycode = keycode
	event.pressed = true
	return event

func _luminance(color: Color) -> float:
	var linear := func(v: float) -> float:
		return v / 12.92 if v <= 0.03928 else pow((v + 0.055) / 1.055, 2.4)
	return 0.2126 * linear.call(color.r) + 0.7152 * linear.call(color.g) + 0.0722 * linear.call(color.b)

func _contrast(first: Color, second: Color) -> float:
	var a := _luminance(first)
	var b := _luminance(second)
	return (max(a, b) + 0.05) / (min(a, b) + 0.05)

func _distinct(values: Array) -> int:
	var seen := {}
	for value in values:
		seen[value] = true
	return seen.size()

func _quoted(line: String) -> String:
	var start := line.find('"')
	var end := line.rfind('"')
	if start < 0 or end <= start:
		return ""
	return line.substr(start + 1, end - start - 1)

# Lecture minimale d'un .po : entrées singulières, formes plurielles, en-tête.
func _parse_po(path: String) -> Dictionary:
	var result := {"entries": {}, "plurals": {}, "plural_forms": "", "header": ""}
	if not FileAccess.file_exists(path):
		return result
	var entries: Dictionary = result["entries"]
	var plurals: Dictionary = result["plurals"]
	for block in FileAccess.get_file_as_string(path).split("\n\n"):
		var msgid := ""
		var msgstr := ""
		var forms := {}
		var is_header := false
		for raw_line in block.split("\n"):
			var line := raw_line.strip_edges()
			if line.begins_with("msgid \""):
				msgid = _quoted(line)
				is_header = msgid.is_empty()
			elif line.begins_with("msgstr["):
				var close := line.find("]")
				if close > 7:
					forms[int(line.substr(7, close - 7))] = _quoted(line.substr(close + 1))
			elif line.begins_with("msgstr \""):
				msgstr = _quoted(line)
			elif is_header and line.begins_with("\""):
				result["header"] = str(result["header"]) + _quoted(line) + "\n"
				if line.contains("Plural-Forms:"):
					result["plural_forms"] = _quoted(line).strip_edges()
		if is_header or msgid.is_empty():
			continue
		# Une entrée plurielle n'a pas de msgstr simple : ses formes en tiennent
		# lieu, sinon la complétude la compterait comme vide.
		if not forms.is_empty():
			plurals[msgid] = forms
			if msgstr.is_empty():
				var rendered: Array[String] = []
				for index in forms:
					rendered.append(str(forms[index]))
				msgstr = " ".join(rendered)
		entries[msgid] = msgstr
	return result

func _hex_literals(source: String) -> Array[String]:
	var found: Array[String] = []
	var index := source.find('Color("')
	while index >= 0:
		var start := index + 7
		var end := source.find('"', start)
		if end > start:
			found.append(source.substr(start, end - start).to_lower())
		index = source.find('Color("', index + 1)
	return found

# --- 1. raccourcis clavier --------------------------------------------------

func test_shortcuts() -> void:
	for action in ["ui_accept", "ui_cancel", "ui_up", "ui_down", "ui_left", "ui_right"]:
		run_test("Action %s mappée" % action,
			InputMap.has_action(action) and InputMap.action_get_events(action).size() > 0)

	var scene = _open_main("fr")
	var expected := {
		"sort_hand": [KEY_T],
		"toggle_help": [KEY_F1, KEY_H],
		"toggle_log": [KEY_J],
	}
	for action in expected:
		var codes: Array[int] = []
		for event in InputMap.action_get_events(action):
			if event is InputEventKey:
				codes.append((event as InputEventKey).keycode)
		var complete := true
		for code in expected[action]:
			if not codes.has(code):
				complete = false
		run_test("Raccourci %s (%d touche(s))" % [action, expected[action].size()], complete, str(codes))

	scene._unhandled_input(_key(KEY_F1))
	run_test("F1 ouvre l'aide", scene.help_overlay.visible)
	scene._unhandled_input(_key(KEY_ESCAPE))
	run_test("Échap ferme l'aide", not scene.help_overlay.visible)
	scene._unhandled_input(_key(KEY_J))
	run_test("J ouvre le journal des plis", scene.history_overlay.visible)
	scene._unhandled_input(_key(KEY_ESCAPE))
	run_test("Échap ferme le journal", not scene.history_overlay.visible)
	_close(scene)

# --- 2. navigation clavier et focus -----------------------------------------

func test_keyboard_navigation() -> void:
	var scene = _open_main("fr")
	var interactive := _interactive(scene)
	run_test("Des contrôles focusables existent", interactive.size() > 0, "%d" % interactive.size())

	var without_focus: Array[String] = []
	for control in interactive:
		if control.focus_mode == Control.FOCUS_NONE:
			without_focus.append("%s (%s)" % [control.name, control.get_class()])
	run_test("Tous les contrôles interactifs sont focusables", without_focus.is_empty(),
		", ".join(without_focus))

	# Ordre de tabulation : le chaînage automatique de Godot doit couvrir tous
	# les contrôles visibles et focusables, sans boucle avant la fin.
	var focusables := _visible_interactive(scene)
	run_test("Contrôles visibles focusables", focusables.size() > 0, "%d" % focusables.size())
	if focusables.size() > 0:
		var start: Control = focusables[0]
		start.grab_focus()
		var seen := {}
		var current = start.find_next_valid_focus()
		var guard := 0
		while current != null and guard < 200:
			guard += 1
			if seen.has(current):
				break
			seen[current] = true
			current = current.find_next_valid_focus()
		seen[start] = true
		run_test("Ordre de tabulation complet", seen.size() == focusables.size(),
			"%d atteints / %d focusables" % [seen.size(), focusables.size()])

	_close(scene)

# --- 3. libellés pour lecteurs d'écran --------------------------------------

func test_accessible_names() -> void:
	var scene = _open_main("fr")
	var unnamed: Array[String] = []
	for control in _interactive(scene):
		var named := not control.accessibility_name.strip_edges().is_empty()
		if not named:
			unnamed.append("%s (%s)" % [control.name, control.get_class()])
	run_test("Chaque contrôle focusable a un accessibility_name", unnamed.is_empty(),
		", ".join(unnamed))

	var described := 0
	for control in _interactive(scene):
		if not control.accessibility_description.strip_edges().is_empty():
			described += 1
	run_test("Des descriptions complètent les libellés", described > 0, "%d" % described)

	run_test("La main est construite (%d cartes)" % scene.play_buttons.size(),
		scene.play_buttons.size() == scene.game.player_hand.size() and scene.play_buttons.size() > 0)
	var card_issues: Array[String] = []
	for button in scene.play_buttons:
		if button.accessibility_name.strip_edges().is_empty():
			card_issues.append("carte sans nom")
		elif button.tooltip_text.strip_edges().is_empty():
			card_issues.append("carte sans tooltip")
	run_test("Chaque carte a un nom et un tooltip", card_issues.is_empty(),
		"%d problèmes" % card_issues.size())
	_close(scene)

# --- 4. contraste WCAG ------------------------------------------------------

func test_color_contrast() -> void:
	var palette: Dictionary = GameController.palette()
	var pairs := [
		["text/background", "text", "background", CONTRAST_NORMAL],
		["text/panel", "text", "panel", CONTRAST_NORMAL],
		["text_dim/background", "text_dim", "background", CONTRAST_NORMAL],
		["text_dim/panel", "text_dim", "panel", CONTRAST_NORMAL],
		["status/panel", "status", "panel", CONTRAST_NORMAL],
		["accent/background", "accent", "background", CONTRAST_LARGE],
		["card_text/card_face", "card_text", "card_face", CONTRAST_NORMAL],
	]
	for pair in pairs:
		var ratio := _contrast(palette[pair[1]], palette[pair[2]])
		run_test("Contraste %s >= %.1f" % [pair[0], pair[3]], ratio >= pair[3], "%.2f:1" % ratio)

	# WCAG 1.4.3 exempte les composants inactifs : les couleurs de carte
	# désactivée ne sont donc pas soumises au 4.5:1.
	var overlay: Color = palette["overlay"]
	run_test("Le fond des surcouches est opaque", overlay.a == 1.0)

func test_palette_only() -> void:
	var palette: Dictionary = GameController.palette()
	var allowed := {}
	for key in GameController.PALETTE_HEX:
		allowed[GameController.PALETTE_HEX[key].to_lower()] = true
	var stray: Array[String] = []
	for hex in _hex_literals(FileAccess.get_file_as_string("res://scripts/ui/game_controller.gd")):
		if not allowed.has(hex):
			stray.append(hex)
	run_test("Aucune couleur littérale hors palette", stray.is_empty(), ", ".join(stray))
	run_test("La palette couvre fond, panneau, texte et accent",
		palette.has("background") and palette.has("panel") and palette.has("text")
		and palette.has("accent") and palette.has("card_face"))

# --- 5. indicateur de focus -------------------------------------------------

func test_focus_indicators() -> void:
	var scene = _open_main("fr")
	var missing: Array[String] = []
	for control in _interactive(scene):
		var style := control.get_theme_stylebox("focus")
		if style == null:
			missing.append("%s: pas de style" % control.get_class())
			continue
		if style is StyleBoxFlat:
			var flat := style as StyleBoxFlat
			if flat.border_width_left < 2 and flat.border_width_top < 2:
				missing.append("%s: contour trop fin" % control.get_class())
	run_test("Chaque contrôle a un indicateur de focus visible", missing.is_empty(),
		", ".join(missing))
	_close(scene)

# --- 6. mouvement réduit ----------------------------------------------------

func test_reduced_motion() -> void:
	run_test("Réglage accessibility/reduced_motion déclaré",
		ProjectSettings.has_setting("accessibility/reduced_motion"))
	ProjectSettings.set_setting("accessibility/reduced_motion", false)
	run_test("Animation de pioche normale (0,6 s)",
		is_equal_approx(DrawAnimation.effective_duration(0.6), 0.6))
	ProjectSettings.set_setting("accessibility/reduced_motion", true)
	run_test("Animation coupée quand reduced_motion",
		is_zero_approx(DrawAnimation.effective_duration(0.6)))
	ProjectSettings.set_setting("accessibility/reduced_motion", false)

# --- 7. liste des langues ---------------------------------------------------

func test_language_list() -> void:
	var configured := Fonts.supported_languages()
	run_test("locale/list déclare %d langues" % EXPECTED_LANGUAGES.size(),
		configured.size() == EXPECTED_LANGUAGES.size(), "%d déclarées" % configured.size())
	run_test("locale/list correspond au catalogue attendu",
		Array(configured) == EXPECTED_LANGUAGES)
	var rtl_ok := true
	for lang in EXPECTED_LANGUAGES:
		if Fonts.is_rtl(lang) != RTL_LANGUAGES.has(lang):
			rtl_ok = false
	run_test("Direction d'écriture correcte pour chaque langue", rtl_ok)
	run_test("La langue de repli est le français",
		ProjectSettings.get_setting("internationalization/locale/fallback") == "fr")

# --- 8. fichiers de traduction ----------------------------------------------

func test_translation_files() -> void:
	var missing: Array[String] = []
	var incomplete: Array[String] = []
	var empty: Array[String] = []
	var key_issues: Array[String] = []
	for lang in EXPECTED_LANGUAGES:
		var path: String = TRANSLATIONS_DIR + str(lang) + ".po"
		if not FileAccess.file_exists(path):
			missing.append(lang)
			continue
		var po := _parse_po(path)
		var entries: Dictionary = po["entries"]
		var filled := 0
		for key in entries:
			if str(entries[key]).strip_edges().is_empty():
				empty.append("%s:%s" % [lang, key])
			else:
				filled += 1
		for key in CATALOG_KEYS:
			if not entries.has(key):
				key_issues.append("%s:%s" % [lang, key])
		var ratio := float(filled) / float(max(entries.size(), 1))
		if ratio < MIN_COMPLETENESS:
			incomplete.append("%s (%.0f%%)" % [lang, ratio * 100.0])

	run_test("Les %d fichiers .po existent" % EXPECTED_LANGUAGES.size(), missing.is_empty(),
		"manquants : %s" % ", ".join(missing))
	run_test("Complétude >= 90 %% pour chaque langue", incomplete.is_empty(),
		", ".join(incomplete))
	run_test("Aucune traduction vide", empty.is_empty(), ", ".join(empty.slice(0, 5)))
	run_test("Chaque catalogue porte les %d clés d'interface" % CATALOG_KEYS.size(),
		key_issues.is_empty(), ", ".join(key_issues.slice(0, 5)))

	for lang in TRANSLATION_SAMPLES:
		TranslationServer.set_locale(lang)
		var translated := tr("Fermer")
		run_test("tr(\"Fermer\") est traduit en %s" % lang,
			translated == TRANSLATION_SAMPLES[lang], "« %s »" % translated)
	TranslationServer.set_locale("fr")

# --- 9. formes plurielles (CLDR) -------------------------------------------

func test_plural_forms() -> void:
	for lang in PLURAL_FORMS:
		var po := _parse_po(TRANSLATIONS_DIR + str(lang) + ".po")
		var forms: Dictionary = po["plurals"].get("carte", {})
		run_test("Formes plurielles %s : %d" % [lang, PLURAL_FORMS[lang]],
			forms.size() == PLURAL_FORMS[lang], "%d formes" % forms.size())
		run_test("En-tête Plural-Forms %s (nplurals=%d)" % [lang, PLURAL_FORMS[lang]],
			str(po["plural_forms"]).contains("nplurals=%d" % PLURAL_FORMS[lang]))

	TranslationServer.set_locale("en")
	run_test("Anglais : 1 et 5 diffèrent",
		tr_n("carte", "cartes", 1) != tr_n("carte", "cartes", 5))
	TranslationServer.set_locale("fr")
	run_test("Français : 1 et 5 diffèrent",
		tr_n("carte", "cartes", 1) != tr_n("carte", "cartes", 5))
	TranslationServer.set_locale("ru")
	run_test("Russe : one/few/many distincts",
		_distinct([tr_n("carte", "cartes", 1), tr_n("carte", "cartes", 2), tr_n("carte", "cartes", 5)]) == 3)
	TranslationServer.set_locale("ar")
	run_test("Arabe : au moins 4 catégories distinctes",
		_distinct([tr_n("carte", "cartes", 0), tr_n("carte", "cartes", 1),
			tr_n("carte", "cartes", 2), tr_n("carte", "cartes", 3),
			tr_n("carte", "cartes", 11), tr_n("carte", "cartes", 100)]) >= 4)
	TranslationServer.set_locale("pl")
	run_test("Polonais : 1/2/5 distincts",
		_distinct([tr_n("carte", "cartes", 1), tr_n("carte", "cartes", 2), tr_n("carte", "cartes", 5)]) == 3)
	TranslationServer.set_locale("fr")

# --- 10. polices par écriture ----------------------------------------------

func test_font_fallbacks() -> void:
	for script in SCRIPT_SAMPLES:
		var font: Font = Fonts.get_font_for_script(script)
		run_test("Police chargée pour %s" % script, font != null)
		var character: String = SCRIPT_SAMPLES[script]
		run_test("Glyphe %s rendu en %s" % [character, script],
			font != null and font.has_char(character.unicode_at(0)))

	var unrendered: Array[String] = []
	for lang in EXPECTED_LANGUAGES:
		var font: Font = Fonts.get_font_for_language(lang)
		if font == null:
			unrendered.append("%s: aucune police" % lang)
			continue
		var po := _parse_po(TRANSLATIONS_DIR + str(lang) + ".po")
		for key in po["entries"]:
			for character in str(po["entries"][key]):
				if not font.has_char(character.unicode_at(0)):
					unrendered.append("%s: « %s »" % [lang, character])
					break
	run_test("Tous les glyphes du catalogue sont couverts", unrendered.is_empty(),
		", ".join(unrendered.slice(0, 5)))

# --- 11. mise en page RTL ---------------------------------------------------

func test_rtl_layout() -> void:
	for lang in RTL_LANGUAGES:
		run_test("Langue %s reconnue RTL" % lang, Fonts.is_rtl(lang))
		var scene = _open_main(lang)
		run_test("Mise en page RTL en %s" % lang,
			scene.layout_direction == Control.LAYOUT_DIRECTION_RTL,
			"direction=%d" % scene.layout_direction)
		var title := _find_label(scene, "Titre du jeu")
		run_test("Titre aligné à droite en %s" % lang,
			title != null and title.horizontal_alignment == HORIZONTAL_ALIGNMENT_RIGHT)
		var font: Font = scene.theme.default_font if scene.theme != null else null
		var sample_script := "HEBR" if lang == "he" else "ARAB"
		run_test("Police de l'écriture appliquée en %s" % lang,
			font != null and font.has_char(SCRIPT_SAMPLES[sample_script].unicode_at(0)))
		_close(scene)

	var ltr = _open_main("fr")
	run_test("Mise en page LTR en français",
		ltr.layout_direction == Control.LAYOUT_DIRECTION_LTR,
		"direction=%d" % ltr.layout_direction)
	var fr_title := _find_label(ltr, "Titre du jeu")
	run_test("Titre aligné à gauche en français",
		fr_title != null and fr_title.horizontal_alignment == HORIZONTAL_ALIGNMENT_LEFT)
	_close(ltr)
	TranslationServer.set_locale("fr")

# --- 12. aucune chaîne d'interface hors tr() -------------------------------

func test_no_hardcoded_strings() -> void:
	var issues: Array[String] = []
	var fields := [".text = \"", ".placeholder_text = \"", ".tooltip_text = \"",
		".accessibility_name = \""]
	for file in DirAccess.get_files_at(UI_DIR):
		if not file.ends_with(".gd"):
			continue
		var line_number := 0
		for line in FileAccess.get_file_as_string(UI_DIR + file).split("\n"):
			line_number += 1
			if line.strip_edges().begins_with("#") or line.contains("tr("):
				continue
			for field in fields:
				if line.contains(field):
					issues.append("%s:%d" % [file, line_number])
					break
	run_test("Aucun texte d'interface écrit hors tr()", issues.is_empty(),
		", ".join(issues))
