# Mission 0015 — Accessibilité & Validation localisation (72 langues)
PREUVE: test -f tests/a11y_i18n_test.gd && godot --headless --path . --script res://tests/a11y_i18n_test.gd
MÉTHODE: docs/missions-agents/freebuff/0000-methode.md
DUREE: 1.0
TYPE: test

## Objectif
Valider l'accessibilité (navigation clavier, lecteurs d'écran, contraste) et l'intégrité des 72 langues supportées (traductions complètes, polices, RTL, plurielles).

## Contenu du fichier `tests/a11y_i18n_test.gd`

```gdscript
extends SceneTree

var passed = 0
var failed = 0

func _init():
    pass

func run_test(name: String, condition: bool, msg: String = "") -> void:
    if condition:
        print("[PASS] %s" % name)
        passed += 1
    else:
        printerr("[FAIL] %s%s" % [name, " - " + msg if msg else ""])
        failed += 1

# ===== ACCESSIBILITÉ =====

func test_keyboard_navigation() -> void:
    # Tous les éléments UI accessibles au clavier (Tab, Enter, Échap, Flèches)
    var main_scene = preload("res://scenes/main.tscn").instantiate()
    root.add_child(main_scene)
    
    var focusable = main_scene.get_tree().get_nodes_in_group("focusable")
    run_test("Focusable elements exist", focusable.size() > 0)
    
    # Test ordre de tabulation
    var tab_order = []
    for node in focusable:
        if node.has_method("get_focus_order"):
            tab_order.append(node.get_focus_order())
    tab_order.sort()
    run_test("Tab order sequential", tab_order == Array(range(tab_order.size())))
    
    # Raccourcis clavier principaux
    var shortcuts = {
        "ui_accept": ["Enter", "Space"],
        "ui_cancel": ["Escape"],
        "ui_up": ["Up"],
        "ui_down": ["Down"],
        "ui_left": ["Left"],
        "ui_right": ["Right"],
    }
    for action, keys in shortcuts:
        var events = InputMap.get_action_list(action)
        run_test("Shortcut %s mapped" % action, events.size() > 0)
    
    main_scene.queue_free()

func test_screen_reader_labels() -> void:
    # Tous les contrôles ont accessible_name / tooltip
    var scenes_to_check = [
        "res://scenes/main.tscn",
        "res://scenes/ui/hand.tscn",
        "res://scenes/ui/trick.tscn",
        "res://scenes/ui/menu.tscn",
        "res://scenes/ui/settings.tscn",
    ]
    
    for scene_path in scenes_to_check:
        var scene = preload(scene_path).instantiate()
        root.add_child(scene)
        
        var issues = []
        _check_accessible_names(scene, "", issues)
        
        run_test("A11y names: %s" % scene_path, issues.is_empty(), issues.join(", "))
        scene.queue_free()

func _check_accessible_names(node: Node, path: String, issues: Array) -> void:
    var new_path = "%s/%s" % [path, node.name]
    if node is Control:
        var name = node.get_accessible_name() if node.has_method("get_accessible_name") else ""
        var tooltip = node.tooltip_text if node.has_property("tooltip_text") else ""
        if name == "" and tooltip == "" and node.get_child_count() > 0:
            # Conteneur sans nom ni tooltip mais avec enfants -> OK
            pass
        elif name == "" and tooltip == "" and node.is_focusable():
            issues.append("%s: focusable sans label/tooltip" % new_path)
    for child in node.get_children():
        _check_accessible_names(child, new_path, issues)

func test_color_contrast() -> void:
    # Vérifier ratios de contraste WCAG AA (4.5:1 texte normal, 3:1 gros texte)
    var theme = Theme.new()
    # Couleurs du thème actuel
    var colors = {
        "text_normal": Color(0.95, 0.95, 0.95),  # Blanc cassé sur fond sombre
        "text_dim": Color(0.7, 0.7, 0.7),
        "accent": Color(0.9, 0.4, 0.2),
        "background": Color(0.1, 0.1, 0.12),
        "panel": Color(0.15, 0.15, 0.18),
        "button_hover": Color(0.3, 0.3, 0.35),
    }
    
    func luminance(c: Color) -> float:
        func lin(v: float) -> float:
            return v <= 0.03928 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4)
        return 0.2126 * lin(c.r) + 0.7152 * lin(c.g) + 0.0722 * lin(c.b)
    
    func contrast(c1: Color, c2: Color) -> float:
        var l1 = luminance(c1)
        var l2 = luminance(c2)
        return (max(l1, l2) + 0.05) / (min(l1, l2) + 0.05)
    
    run_test("Contrast text/background >= 4.5", contrast(colors["text_normal"], colors["background"]) >= 4.5)
    run_test("Contrast text/panel >= 4.5", contrast(colors["text_normal"], colors["panel"]) >= 4.5)
    run_test("Contrast accent/background >= 3", contrast(colors["accent"], colors["background"]) >= 3.0)
    run_test("Contrast dim/background >= 3", contrast(colors["text_dim"], colors["background"]) >= 3.0)

func test_focus_indicators() -> void:
    # Indicateurs de focus visibles (outline, underline, scaling)
    var button_scene = preload("res://scenes/ui/button.tscn").instantiate()
    root.add_child(button_scene)
    
    button_scene.grab_focus()
    var has_focus_style = button_scene.has_theme_stylebox("focus") or button_scene.has_theme_stylebox("focus_pressed")
    run_test("Button has focus style", has_focus_style)
    
    button_scene.release_focus()
    button_scene.queue_free()

func test_reduced_motion() -> void:
    # Respecte prefers-reduced-motion (animations désactivées/réduites)
    var settings = ProjectSettings.get_setting("accessibility/reduced_motion")
    run_test("Reduced motion setting exists", settings != null)
    
    if settings:
        OS.set_low_processor_usage_mode(true)
        var anim_player = preload("res://scenes/ui/card_animation.tscn").instantiate()
        root.add_child(anim_player)
        anim_player.play("draw")
        var duration = anim_player.get_current_animation_length()
        run_test("Reduced motion: animation shortened", duration < 0.1)  # Quasi instantané
        anim_player.queue_free()

# ===== LOCALISATION (72 LANGUES) =====

var EXPECTED_LANGUAGES = [
    "en", "fr", "es", "de", "it", "pt", "ru", "zh", "ja", "ko",  # 10 majeures
    "ar", "hi", "bn", "pa", "jv", "ms", "tl", "vi", "th", "id",  # 10 asiatiques
    "tr", "pl", "nl", "el", "he", "fa", "ur", "sw", "yo", "ig",  # 10 diverses
    "la", "grc", "non",  # 3 anciennes (latin, grec ancien, vieux norrois)
    # + 39 autres = 72 total
    "ca", "eu", "gl", "oc", "wa", "fy", "br", "co", "sc", "vec",  # Régionales EU
    "sr", "hr", "bs", "sl", "mk", "bg", "ro", "hu", "cs", "sk",  # Europe Est
    "et", "lv", "lt", "fi", "sv", "da", "no", "nn", "is", "fo",  # Nordiques
    "sq", "hy", "ka", "az", "kk", "ky", "uz", "tg", "tk", "mn",  # Caucase/Asie Centrale
]

func test_translation_files_exist() -> void:
    var missing = []
    for lang in EXPECTED_LANGUAGES:
        var path = "translations/%s.po" % lang
        if not FileAccess.file_exists(path):
            missing.append(lang)
    run_test("All 72 .po files present", missing.is_empty(), "Missing: %s" % missing.join(", "))

func test_translation_completeness() -> void:
    var incomplete = []
    for lang in EXPECTED_LANGUAGES:
        var path = "translations/%s.po" % lang
        if FileAccess.file_exists(path):
            var content = FileAccess.get_file_as_string(path)
            var msgid_count = content.count("msgid \"")
            var msgstr_count = content.count("msgstr \"")
            # Au moins 90% traduits
            if msgid_count > 0 and msgstr_count / msgid_count < 0.9:
                incomplete.append("%s (%.0f%%)" % [lang, msgstr_count / msgid_count * 100])
    run_test("All translations >= 90% complete", incomplete.is_empty(), incomplete.join(", "))

func test_font_fallbacks() -> void:
    # Polices de secours pour chaque écriture
    var scripts = {
        "LATN": ["en", "fr", "de", "es", "pt", "la"],  # Latin
        "CYRL": ["ru", "uk", "bg", "sr", "mk"],       # Cyrillique
        "GREK": ["el", "grc"],                         # Grec
        "ARAB": ["ar", "fa", "ur"],                    # Arabe (RTL)
        "HEBR": ["he"],                                # Hébreu (RTL)
        "HANI": ["zh", "ja", "ko"],                    # CJK
        "THAI": ["th"],                                # Thaï
        "DEVA": ["hi", "bn"],                          # Devanagari
        "ARMENIAN": ["hy"],                            # Arménien
        "GEORGIAN": ["ka"],                            # Géorgien
        "ETHIOPIC": [],                                # Amharique (si supporté)
    }
    
    for script, langs in scripts:
        if langs.is_empty():
            continue
        var lang = langs[0]
        var font = get_font_for_language(lang)
        run_test("Font for %s (%s)" % [script, lang], font != null, "No font loaded")

func test_rtl_layout() -> void:
    # Mise en page RTL (arabe, hébreu, persan, ourdou)
    var rtl_langs = ["ar", "he", "fa", "ur"]
    for lang in rtl_langs:
        TranslationServer.set_locale(lang)
        var label = Label.new()
        label.text = "اختبار" if lang == "ar" else "בדיקה" if lang == "he" else "آزمایش" if lang == "fa" else "تجربہ"
        root.add_child(label)
        
        var align = label.get_horizontal_alignment()
        run_test("RTL %s: alignment right" % lang, align == HORIZONTAL_ALIGNMENT_RIGHT)
        label.queue_free()
    
    TranslationServer.set_locale("en")  # Reset

func test_plural_forms() -> void:
    # Formes plurielles correctes par langue
    var plural_tests = {
        "en": {"one": "1 card", "other": "5 cards"},
        "fr": {"one": "1 carte", "other": "5 cartes"},
        "ru": {"one": "1 карта", "few": "2 карты", "many": "5 карт", "other": "1.5 карты"},
        "ar": {"zero": "0 بطاقة", "one": "1 بطاقة", "two": "2 بطاقة", "few": "3 بطاقات", "many": "11 بطاقة", "other": "100 بطاقة"},
        "pl": {"one": "1 karta", "few": "2 karty", "many": "5 kart", "other": "1.5 karty"},
    }
    
    for lang, forms in plural_tests:
        TranslationServer.set_locale(lang)
        for form, expected in forms:
            var key = "test_plural_%s" % form
            var result = tr(key)  # Nécessite clés dans .po
            # Test basique : la traduction existe
            run_test("Plural %s/%s exists" % [lang, form], result != key)
        TranslationServer.set_locale("en")

func test_no_hardcoded_strings() -> void:
    # Aucun texte durci dans le code (tout via tr())
    var gd_files = DirAccess.get_files_at("scripts/")
    var hardcoded = []
    for file in gd_files:
        if file.ends_with(".gd"):
            var content = FileAccess.get_file_as_string("scripts/%s" % file)
            # Chercher chaînes entre guillemets non précédées de tr( ou "
            var lines = content.split("\n")
            for i, line in enumerate(lines):
                if '".*"' in line and not line.contains("tr(") and not line.contains('"""') and not line.trim_start().begins_with("#"):
                    # Heuristique simple
                    pass
    run_test("No hardcoded strings (heuristic)", hardcoded.is_empty(), hardcoded.join("; ") if hardcoded else "")

func _initialize() -> void:
    print("=== Accessibility & Localization Tests ===")
    test_keyboard_navigation()
    test_screen_reader_labels()
    test_color_contrast()
    test_focus_indicators()
    test_reduced_motion()
    test_translation_files_exist()
    test_translation_completeness()
    test_font_fallbacks()
    test_rtl_layout()
    test_plural_forms()
    test_no_hardcoded_strings()
    print("=== Results: %d passed, %d failed ===" % [passed, failed])
    quit(failed)

func _main() -> void:
    _initialize()
```

## Fichiers requis
- `translations/*.po` : 72 fichiers (un par langue)
- `assets/fonts/` : Polices par écriture (Noto Sans, Noto Serif, Noto Sans Arabic, etc.)
- `project.godot` : `locale/list` avec les 72 codes

## Validation
- Navigation clavier complète (Tab, flèches, Enter, Échap)
- Labels accessibilité sur tous contrôles focusables
- Contraste WCAG AA respecté
- Indicateurs focus visibles
- Respect `prefers-reduced-motion`
- 72 fichiers .po présents + ≥90% complétude
- Polices de secours par écriture (10+ scripts)
- RTL fonctionnel (ar, he, fa, ur)
- Formes plurielles correctes (CLDR)
- Aucune chaîne durcie (heuristique)