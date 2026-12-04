extends Control

const Game = preload("res://scripts/core/tarot_game.gd")
const Deck = preload("res://scripts/core/tarot_deck.gd")
const ReplayController = preload("res://scripts/ui/replay_controller.gd")
const LocalizationFonts = preload("res://scripts/ui/fonts.gd")
const AudioFeedback = preload("res://scripts/ui/audio_feedback.gd")

# Mission 0015 : la palette est la seule source de couleurs de l'interface
# (tests/a11y_i18n_test.gd vérifie les ratios WCAG et qu'aucune couleur
# littérale n'échappe à la palette).
const PALETTE_HEX := {
	"background": "100d18",
	"panel": "211a2c",
	"panel_border": "705542",
	"panel_border_gold": "bd9652",
	"text": "f2e8d5",
	"text_dim": "9f92aa",
	"text_soft": "b7aabc",
	"status": "d0c3d8",
	"accent": "e8c982",
	"card_face": "ded0b5",
	"card_text": "28202b",
	"card_disabled": "817b7b",
	"card_disabled_border": "5d5661",
	"card_disabled_text": "4d4650",
	"overlay": "09060d",
}

# Raccourcis enregistrés dans InputMap au démarrage ; la suite de tests relit
# les actions et simule les appuis.
const SHORTCUTS := {
	"sort_hand": [KEY_T],
	"toggle_help": [KEY_F1, KEY_H],
	"toggle_log": [KEY_J],
}

static func palette() -> Dictionary:
	var colors := {}
	for key in PALETTE_HEX:
		colors[key] = Color(PALETTE_HEX[key])
	return colors

func _color(key: String) -> Color:
	return Color(PALETTE_HEX[key])

func _overlay_color() -> Color:
	var color := _color("overlay")
	color.a = 0.92
	return color

var game = Game.new()
var status_label: Label
var trick_label: Label
var score_label: Label
var hand_row: HBoxContainer
var draw_label: Label
var mode_label: Label
var seed_input: LineEdit
var difficulty_selector: OptionButton
var page: VBoxContainer
var left_aligned_labels: Array[Label] = []
var summary_overlay: ColorRect
var summary_label: Label
var history_label: Label
var help_overlay: ColorRect
var help_label: Label
var history_overlay: ColorRect
var replay_overlay: ColorRect
	var replay_controller: ReplayController
	var replay_status_label: Label
	var replay_controls_container: VBoxContainer
	var busy := false
	var deal_generation := 0
	var seed_rng := RandomNumberGenerator.new()
	var current_seed := 0
	var player_hand: Array = []
	var ai_hand: Array = []
	var play_buttons: Array = []
	var audio_feedback: Node

func _ready() -> void:
	seed_rng.randomize()
	audio_feedback = AudioFeedback.new()
	audio_feedback.name = "AudioFeedback"
	add_child(audio_feedback)
	theme = _build_theme()
	_register_shortcuts()
	_build_interface()
	_start_mode("A1", true)
	_apply_layout_direction()

# --- accessibilité (mission 0015) ------------------------------------------

func _build_theme() -> Theme:
	# Indicateur de focus visible : contour de 3 px à l'accent, sans fond.
	var custom := Theme.new()
	custom.default_font = _font_for_locale()
	var focus := _focus_style()
	for type in ["Button", "OptionButton", "LineEdit"]:
		custom.set_stylebox("focus", type, focus)
	custom.set_color("font_color", "Label", _color("text"))
	return custom

func _focus_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.draw_center = false
	style.border_color = _color("accent")
	style.set_border_width_all(3)
	style.set_expand_margin_all(2)
	style.set_corner_radius_all(10)
	return style

func _register_shortcuts() -> void:
	for action in SHORTCUTS:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		if not InputMap.action_get_events(action).is_empty():
			continue
		for keycode in SHORTCUTS[action]:
			var event := InputEventKey.new()
			event.keycode = keycode
			InputMap.action_add_event(action, event)

# Police de l'écriture de la langue courante, avec ui_font (latin) en repli
# pour les chiffres et la ponctuation.
func _font_for_locale() -> Font:
	var primary: Font = LocalizationFonts.get_font_for_language(TranslationServer.get_locale())
	var fallback: Font = LocalizationFonts.get_font_for_script("LATN")
	if primary == null or primary == fallback:
		return primary
	var variation := FontVariation.new()
	variation.base_font = primary
	var fallbacks: Array[Font] = [fallback]
	variation.fallbacks = fallbacks
	return variation

# Nom lisible par un lecteur d'écran ; le tooltip sert de repli visuel.
func _a11y(control: Control, title: String, description: String = "") -> void:
	control.accessibility_name = title
	if not description.is_empty():
		control.accessibility_description = description
	if control.tooltip_text.is_empty():
		control.tooltip_text = description if not description.is_empty() else title

func _apply_layout_direction() -> void:
	var rtl := LocalizationFonts.is_rtl(TranslationServer.get_locale())
	var direction := Control.LAYOUT_DIRECTION_RTL if rtl else Control.LAYOUT_DIRECTION_LTR
	layout_direction = direction
	if theme != null:
		theme.default_font = _font_for_locale()
	if page != null:
		page.layout_direction = direction
	for label in left_aligned_labels:
		if is_instance_valid(label):
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if rtl else HORIZONTAL_ALIGNMENT_LEFT

func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED:
		_apply_layout_direction()

func _build_interface() -> void:
	var background := ColorRect.new()
	background.color = _color("background")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)

	page = VBoxContainer.new()
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	page.add_theme_constant_override("separation", 14)
	page.add_theme_constant_override("margin_left", 30)
	page.add_theme_constant_override("margin_right", 30)
	page.add_theme_constant_override("margin_top", 22)
	page.add_theme_constant_override("margin_bottom", 22)
	add_child(page)

	var title := Label.new()
	title.text = tr("THE INFINITE ARCANA   /   DUEL DE TAROT")
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", _color("accent"))
	_a11y(title, title.text, "Titre du jeu")
	left_aligned_labels.append(title)
	page.add_child(title)

	var mode_row := HBoxContainer.new()
	mode_row.add_theme_constant_override("separation", 10)
	page.add_child(mode_row)
	mode_label = Label.new()
	mode_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mode_row.add_child(mode_label)
	for mode in ["A1", "A2", "B"]:
		var button := Button.new()
		button.text = tr("Mode %s") % mode
		button.custom_minimum_size = Vector2(118, 42)
		button.pressed.connect(_start_mode.bind(mode))
		_a11y(button, button.text, "Choisir le mode %s" % mode)
		mode_row.add_child(button)
	difficulty_selector = OptionButton.new()
	for label in ["IA facile", "IA normale", "IA difficile"]:
		difficulty_selector.add_item(tr(label))
	difficulty_selector.select(1)
	_a11y(difficulty_selector, tr("Niveau de l'IA"), "Choisir la difficulté de l'adversaire")
	difficulty_selector.item_selected.connect(_on_difficulty_selected)
	mode_row.add_child(difficulty_selector)
	game.set_difficulty("normal")

	var seed_row := HBoxContainer.new()
	seed_row.add_theme_constant_override("separation", 10)
	page.add_child(seed_row)
	var seed_caption := Label.new()
	seed_caption.text = tr("Graine de donne")
	_a11y(seed_caption, seed_caption.text)
	left_aligned_labels.append(seed_caption)
	seed_row.add_child(seed_caption)
	seed_input = LineEdit.new()
	seed_input.custom_minimum_size.x = 220
	seed_input.placeholder_text = tr("nombre entier")
	seed_input.tooltip_text = tr("Une même graine et un même mode recréent la même donne.")
	_a11y(seed_input, tr("Graine de donne"), seed_input.tooltip_text)
	seed_row.add_child(seed_input)
	var new_deal_button := Button.new()
	new_deal_button.text = tr("Nouvelle donne")
	new_deal_button.pressed.connect(_on_new_deal_pressed)
	_a11y(new_deal_button, new_deal_button.text, "Tirer une nouvelle graine au hasard")
	seed_row.add_child(new_deal_button)
	var replay_button := Button.new()
	replay_button.text = tr("Rejouer cette graine")
	replay_button.pressed.connect(_on_replay_export_pressed)
	_a11y(replay_button, replay_button.text, "Relancer la donne avec la graine affichée")
	seed_row.add_child(replay_button)

	score_label = Label.new()
	score_label.add_theme_font_size_override("font_size", 21)
	score_label.add_theme_color_override("font_color", _color("text"))
	_a11y(score_label, "Scores")
	left_aligned_labels.append(score_label)
	page.add_child(score_label)
	draw_label = Label.new()
	draw_label.add_theme_color_override("font_color", _color("text_soft"))
	_a11y(draw_label, "Cartes restantes")
	left_aligned_labels.append(draw_label)
	page.add_child(draw_label)

	var table := PanelContainer.new()
	table.size_flags_vertical = Control.SIZE_EXPAND_FILL
	table.custom_minimum_size.y = 230
	var table_style := StyleBoxFlat.new()
	table_style.bg_color = _color("panel")
	table_style.border_color = _color("panel_border")
	table_style.set_border_width_all(2)
	table_style.set_corner_radius_all(14)
	table.add_theme_stylebox_override("panel", table_style)
	page.add_child(table)
	var table_content := VBoxContainer.new()
	table_content.alignment = BoxContainer.ALIGNMENT_CENTER
	table_content.add_theme_constant_override("separation", 14)
	table.add_child(table_content)
	trick_label = Label.new()
	trick_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	trick_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	trick_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	trick_label.add_theme_font_size_override("font_size", 24)
	table_content.add_child(trick_label)
	status_label = Label.new()
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status_label.add_theme_font_size_override("font_size", 16)
	status_label.add_theme_color_override("font_color", _color("status"))
	table_content.add_child(status_label)

	var hand_header := HBoxContainer.new()
	page.add_child(hand_header)
	var hand_title := Label.new()
	hand_title.text = tr("TA MAIN — clique une carte légale")
	hand_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hand_title.add_theme_color_override("font_color", _color("accent"))
	_a11y(hand_title, hand_title.text)
	left_aligned_labels.append(hand_title)
	hand_header.add_child(hand_title)
	var sort_button := Button.new()
	sort_button.text = tr("Trier la main")
	sort_button.pressed.connect(_on_sort_hand_pressed)
	_a11y(sort_button, sort_button.text, "Trier la main par famille et par rang (T)")
	hand_header.add_child(sort_button)
	var history_button := Button.new()
	history_button.text = tr("Journal des plis")
	history_button.pressed.connect(_on_history_pressed)
	_a11y(history_button, history_button.text, "Voir les plis déjà joués (J)")
	hand_header.add_child(history_button)
	var help_button := Button.new()
	help_button.text = tr("Aide règles")
	help_button.pressed.connect(open_rules_help)
	_a11y(help_button, help_button.text, "Ouvrir l'aide des règles (F1 ou H)")
	hand_header.add_child(help_button)
	
	# Bouton d'exportation du replay
	var export_button := Button.new()
	export_button.text = tr("Exporter cette donne")
	export_button.pressed.connect(_on_export_pressed)
	_a11y(export_button, export_button.text, "Exporter le journal de la donne actuelle")
	hand_header.add_child(export_button)

	var replay_button := Button.new()
	replay_button.text = tr("Rejouer cette graine")
	replay_button.pressed.connect(_on_replay_export_pressed)
	_a11y(replay_button, replay_button.text, "Relancer la donne avec la graine affichée")
	hand_header.add_child(replay_button)

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size.y = 178
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	page.add_child(scroll)
	hand_row = HBoxContainer.new()
	hand_row.add_theme_constant_override("separation", 8)
	scroll.add_child(hand_row)

	var footer := Label.new()
	footer.text = tr("Règles de prototype : suivre la couleur, couper si l'on n'a pas la couleur, surcouper à l'atout si possible. L'Excuse ne gagne pas le pli.")
	footer.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	footer.add_theme_color_override("font_color", _color("text_dim"))
	_a11y(footer, footer.text)
	page.add_child(footer)
	
	# Création de l'overlay de replay
	replay_overlay = ColorRect.new()
	replay_overlay.color = _overlay_color()
	replay_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	replay_overlay.visible = false
	replay_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(replay_overlay)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	replay_overlay.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(600, 400)
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = _color("panel")
	panel_style.border_color = _color("panel_border_gold")
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(14)
	panel.add_theme_stylebox_override("panel", panel_style)
	center.add_child(panel)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 14)
	panel.add_child(content)
	
	replay_status_label = Label.new()
	replay_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	replay_status_label.add_theme_font_size_override("font_size", 20)
	replay_status_label.add_theme_color_override("font_color", _color("accent"))
	content.add_child(replay_status_label)
	
	var controls := HBoxContainer.new()
	controls.alignment = BoxContainer.ALIGNMENT_CENTER
	controls.add_theme_constant_override("separation", 10)
	content.add_child(controls)
	
	var prev_button := Button.new()
	prev_button.text = tr("Précédent")
	prev_button.pressed.connect(func(): replay_controller.prev_step())
	_a11y(prev_button, prev_button.text, "Revenir à l'étape précédente")
	controls.add_child(prev_button)
	
	var play_pause_button := Button.new()
	play_pause_button.text = tr("Lecture")
	play_pause_button.pressed.connect(func(): 
		if replay_controller.is_replaying:
			replay_controller.pause()
			play_pause_button.text = tr("Lecture")
		else:
			replay_controller.play()
			play_pause_button.text = tr("Pause")
	)
	_a11y(play_pause_button, play_pause_button.text, "Démarrer ou mettre en pause le replay")
	controls.add_child(play_pause_button)
	
	var next_button := Button.new()
	next_button.text = tr("Suivant")
	next_button.pressed.connect(func(): replay_controller.next_step())
	_a11y(next_button, next_button.text, "Passer à l'étape suivante")
	controls.add_child(next_button)
	
	var close_button := Button.new()
	close_button.text = tr("Fermer")
	close_button.pressed.connect(func(): 
		replay_overlay.visible = false
		replay_controller.stop_replay()
	)
	_a11y(close_button, close_button.text, "Fermer le replay")
	controls.add_child(close_button)
	
	replay_controls_container = VBoxContainer.new()
	content.add_child(replay_controls_container)
	
	_build_summary_overlay()
	_build_history_overlay()
	_build_help_overlay()

func _build_help_overlay() -> void:
	help_overlay = ColorRect.new()
	help_overlay.color = _overlay_color()
	help_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	help_overlay.visible = false
	help_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(help_overlay)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	help_overlay.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(780, 620)
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = _color("panel")
	panel_style.border_color = _color("panel_border_gold")
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(14)
	panel.add_theme_stylebox_override("panel", panel_style)
	center.add_child(panel)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 12)
	panel.add_child(content)
	var title := Label.new()
	title.text = tr("AIDE AUX RÈGLES — PROTOTYPE DUEL (RÈGLES MAISON)")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", _color("accent"))
	_a11y(title, title.text)
	content.add_child(title)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(scroll)
	help_label = Label.new()
	help_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	help_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	help_label.add_theme_font_size_override("font_size", 15)
	help_label.add_theme_color_override("font_color", _color("text"))
	help_label.text = rules_help_text()
	scroll.add_child(help_label)
	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	content.add_child(actions)
	var close_button := Button.new()
	close_button.text = tr("Fermer et reprendre la donne")
	close_button.custom_minimum_size = Vector2(220, 40)
	close_button.pressed.connect(_on_help_close_pressed)
	_a11y(close_button, close_button.text, "Fermer l'aide (Échap)")
	actions.add_child(close_button)

func _build_summary_overlay() -> void:
	summary_overlay = ColorRect.new()
	summary_overlay.color = _overlay_color()
	summary_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	summary_overlay.visible = false
	summary_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(summary_overlay)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	summary_overlay.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(620, 480)
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = _color("panel")
	panel_style.border_color = _color("panel_border_gold")
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(14)
	panel.add_theme_stylebox_override("panel", panel_style)
	center.add_child(panel)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 14)
	panel.add_child(content)
	var title := Label.new()
	title.text = tr("RÉSULTAT DE LA DONNE")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", _color("accent"))
	_a11y(title, title.text)
	content.add_child(title)
	summary_label = Label.new()
	summary_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	summary_label.add_theme_font_size_override("font_size", 17)
	summary_label.add_theme_color_override("font_color", _color("text"))
	content.add_child(summary_label)
	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	actions.add_theme_constant_override("separation", 12)
	content.add_child(actions)
	var replay := Button.new()
	replay.text = tr("Rejouer cette graine")
	replay.pressed.connect(_on_replay_pressed)
	_a11y(replay, replay.text, "Relancer la donne avec la graine affichée")
	actions.add_child(replay)
	var new_deal := Button.new()
	new_deal.text = tr("Nouvelle donne")
	new_deal.pressed.connect(_on_new_deal_pressed)
	_a11y(new_deal, new_deal.text, "Tirer une nouvelle graine au hasard")
	actions.add_child(new_deal)
	var history_button := Button.new()
	history_button.text = tr("Voir le journal")
	history_button.pressed.connect(_on_history_pressed)
	_a11y(history_button, history_button.text, "Voir les plis déjà joués")
	actions.add_child(history_button)

func _build_history_overlay() -> void:
	history_overlay = ColorRect.new()
	history_overlay.color = _overlay_color()
	history_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	history_overlay.visible = false
	history_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(history_overlay)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	history_overlay.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(760, 620)
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = _color("panel")
	panel_style.border_color = _color("panel_border_gold")
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(14)
	panel.add_theme_stylebox_override("panel", panel_style)
	center.add_child(panel)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 12)
	panel.add_child(content)
	var title := Label.new()
	title.text = tr("JOURNAL DES PLIS — CARTES DÉJÀ JOUÉES")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", _color("accent"))
	_a11y(title, title.text)
	content.add_child(title)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(scroll)
	history_label = Label.new()
	history_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	history_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	history_label.add_theme_color_override("font_color", _color("text"))
	scroll.add_child(history_label)
	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	actions.add_theme_constant_override("separation", 12)
	content.add_child(actions)
	var export_button := Button.new()
	export_button.text = tr("Exporter en JSON local")
	export_button.pressed.connect(_on_export_history_pressed)
	_a11y(export_button, export_button.text, "Écrire l'historique des plis dans user://")
	actions.add_child(export_button)
	var close_button := Button.new()
	close_button.text = tr("Fermer")
	close_button.pressed.connect(_on_history_close_pressed)
	_a11y(close_button, close_button.text, "Fermer le journal (Échap)")
	actions.add_child(close_button)

func _start_mode(selected_mode: String, randomize_seed: bool = false) -> void:
	deal_generation += 1
	if randomize_seed or not seed_input.text.strip_edges().is_valid_int():
		current_seed = seed_rng.randi_range(1, 2147483647)
	else:
		current_seed = int(seed_input.text.strip_edges())
		if current_seed == 0:
			current_seed = seed_rng.randi_range(1, 2147483647)
	seed_input.text = str(current_seed)
	game.start_game_with_seed(selected_mode, current_seed)
	history_overlay.visible = false
	help_overlay.visible = false
	mode_label.text = tr("%s  ·  Graine : %d  ·  %s") % [_mode_description(), current_seed, _difficulty_label()]
	busy = false
	_refresh()

func _on_difficulty_selected(index: int) -> void:
	var levels := ["easy", "normal", "hard"]
	game.set_difficulty(levels[index])
	mode_label.text = tr("%s  ·  Graine : %d  ·  %s") % [_mode_description(), current_seed, _difficulty_label()]

func _difficulty_label() -> String:
	match game.difficulty:
		"easy": return tr("IA facile")
		"hard": return tr("IA difficile")
	return tr("IA normale")

func _on_new_deal_pressed() -> void:
	_start_mode(game.mode, true)

func _on_replay_pressed() -> void:
	_start_mode(game.mode)

func _on_sort_hand_pressed() -> void:
	if busy:
		return
	game.sort_player_hand()
	_refresh()

func _on_history_pressed() -> void:
	summary_overlay.visible = false
	help_overlay.visible = false
	history_overlay.visible = true
	history_label.text = _history_text()

func _on_history_close_pressed() -> void:
	history_overlay.visible = false
	summary_overlay.visible = game.finished

func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	if seed_input != null and seed_input.has_focus():
		return
	# Mission 0015 : les raccourcis passent par InputMap (_register_shortcuts),
	# ce qui les rend lisibles et testables au lieu de coder les touches en dur.
	if event.is_action_pressed("toggle_help"):
		if help_overlay.visible:
			close_rules_help()
		else:
			open_rules_help()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_cancel"):
		if help_overlay.visible:
			close_rules_help()
			get_viewport().set_input_as_handled()
		elif history_overlay.visible:
			_on_history_close_pressed()
			get_viewport().set_input_as_handled()
	elif event.is_action_pressed("sort_hand"):
		if not help_overlay.visible and not history_overlay.visible and not summary_overlay.visible:
			_on_sort_hand_pressed()
			get_viewport().set_input_as_handled()
	elif event.is_action_pressed("toggle_log"):
		if help_overlay.visible:
			return
		if history_overlay.visible:
			_on_history_close_pressed()
		else:
			_on_history_pressed()
		get_viewport().set_input_as_handled()

func rules_help_text() -> String:
	return """STATUT — RÈGLES MAISON DU PROTOTYPE (1 CONTRE 1)
Ce duel reprend le paquet français de 78 cartes (91 points au total), mais applique des règles maison conçues pour tester le 1 contre 1.
Le tarot officiel (FFT, 3 à 5 joueurs) n'est pas reproduit ici : pas d'enchères, pas de chien, pas de contrat, pas de seuils officiels liés au nombre de bouts, pas d'appel au Roi ni de primes. Le joueur qui cumule le plus de points à la fin de la donne gagne (égalité possible).

OBLIGATIONS DE JEU (PLIS À 2 CARTES)
• Entame : tu entames le premier pli, puis le gagnant de chaque pli entame le suivant.
• Suivre la couleur : si une couleur (Pique, Cœur, Carreau, Trèfle) est demandée, tu dois la fournir si tu en as.
• Couper : si tu n'as pas la couleur demandée, tu dois jouer un atout si tu en possèdes ; sinon tu défausses librement.
• Surcouper : si un atout est demandé, tu dois jouer un atout supérieur si possible ; à défaut, tu dois jouer un atout inférieur.
• Rang des cartes : les atouts sont classés de 1 (Petit) à 21 (le plus fort) et battent toute carte de couleur. Dans une même couleur, le rang le plus élevé gagne (As = 1, 2 à 10, Valet = 11, Cavalier = 12, Dame = 13, Roi = 14).

VALEUR DES CARTES (PAQUET COMPLET = 91 POINTS)
• 4,5 pts : Roi, Petit (Atout 1), 21 d'atout et Excuse (les 3 bouts).
• 3,5 pts : Dame.
• 2,5 pts : Cavalier.
• 1,5 pts : Valet.
• 0,5 pt : As à 10 de couleur et atouts ordinaires (2 à 20).

L'EXCUSE (RÈGLE MAISON DU DUEL)
• L'Excuse ne remporte jamais le pli.
• Le joueur qui la pose garde ses 4,5 points dans son propre score (sans échange d'une petite carte comme au tarot officiel).
• Si l'Excuse entame le pli, l'adversaire peut répondre librement.

DIFFÉRENCES ENTRE LES VARIANTES A1, A2 ET B
• A1 (duel court) : 36 cartes tirées au hasard (18 chacun), 18 plis ; les 42 autres cartes restent hors de la donne.
• A2 (duel complet) : les 78 cartes sont distribuées d'emblée (39 chacun), 39 plis, 91 points en jeu.
• B (pioche) : 18 cartes chacun au départ + talon de 42 cartes ; chaque joueur pioche 1 carte après chaque pli jusqu'à épuisement du talon (39 plis, 91 points en jeu).

TOUCHES ET CONTRÔLES DISPONIBLES
• Clic sur une carte non grisée : jouer la carte (les cartes illégales sont grisées).
• Molette / barre de défilement : parcourir la main.
• F1 ou H : ouvrir ou fermer cette fenêtre d'aide.
• Échap : fermer l'aide (ou le journal des plis) et reprendre la donne sans modifier son état.
• T : trier la main par famille et par rang.
• J : ouvrir ou fermer le journal des plis déjà joués."""

func open_rules_help() -> void:
	help_label.text = rules_help_text()
	summary_overlay.visible = false
	history_overlay.visible = false
	help_overlay.visible = true

func close_rules_help() -> void:
	help_overlay.visible = false
	summary_overlay.visible = game.finished

func _on_help_close_pressed() -> void:
	close_rules_help()

func _on_export_history_pressed() -> void:
	var file_name := "user://infinite_arcana_%s_%d.json" % [game.mode.to_lower(), game.seed]
	var file := FileAccess.open(file_name, FileAccess.WRITE)
	if file == null:
		status_label.text = tr("Impossible d'écrire l'historique localement.")
		return
	file.store_string(JSON.stringify(game.export_trick_history(), "\t"))
	file.close()
	status_label.text = tr("Journal exporté localement : %s") % file_name

func _history_text() -> String:
	if game.trick_history.is_empty():
		return "Aucun pli terminé pour le moment. Les cartes de la main adverse restent cachées."
	var lines: Array[String] = ["Mode %s · graine %d" % [game.mode, game.seed], ""]
	for entry in game.trick_history:
		var opening := "Toi" if entry["leader"] == "player" else "IA"
		var winner := "Toi" if entry["winner"] == "player" else "IA"
		var plays: Array[String] = []
		for play in entry["plays"]:
			var player := "Toi" if play["player"] == "player" else "IA"
			plays.append("%s : %s" % [player, play["label"]])
		lines.append("Pli %d · entame %s · gagne %s · %s pts" % [entry["number"], opening, winner, Deck.points_text(entry["points"])])
		lines.append("   " + "  |  ".join(plays))
		lines.append("   Score : toi %s — IA %s" % [Deck.points_text(entry["score_after"]["player"]), Deck.points_text(entry["score_after"]["ai"])])
	return "\n".join(lines)

func _mode_description() -> String:
	match game.mode:
		"A1": return "A1 — duel court : 18 cartes chacun, 36 cartes actives tirées au hasard."
		"A2": return "A2 — duel complet : 39 cartes chacun, jeu entier de 78 cartes."
		"B": return "B — pioche : 18 cartes chacun, puis 1 carte piochée après chaque pli jusqu'à épuisement."
	return ""

func _refresh() -> void:
	score_label.text = tr("TOI   %s pts     —     %s pts   IA     |     Pli %d / %d") % [Deck.points_text(game.points["player"]), Deck.points_text(game.points["ai"]), game.trick_number, game.tricks_total()]
	draw_label.text = tr("Cartes restantes — toi : %d   ·   IA : %d   ·   pioche : %d") % [game.player_hand.size(), game.ai_hand.size(), game.draw_pile.size()]
	status_label.text = _turn_status()
	trick_label.text = _trick_text()
	summary_overlay.visible = game.finished and not history_overlay.visible and not help_overlay.visible
	if game.finished:
		summary_label.text = _summary_text()
	if history_overlay.visible:
		history_label.text = _history_text()
	for child in hand_row.get_children():
		child.queue_free()
	play_buttons.clear()
	var legal := game.legal_player_indices()
	for i in game.player_hand.size():
		var card: Dictionary = game.player_hand[i]
		var button := Button.new()
		button.custom_minimum_size = Vector2(96, 142)
		button.text = card["label"] + "\n" + card["name"] + "\n" + Deck.points_text(int(card["points"])) + " pt"
		button.disabled = busy or not legal.has(i)
		button.tooltip_text = tr("%s — %s — %s points") % [card["name"], _suit_name(card["suit"]), Deck.points_text(int(card["points"]))]
		button.accessibility_name = button.tooltip_text
		if not legal.has(i):
			button.accessibility_description = tr("Carte illégale pour ce pli")
		button.add_theme_font_size_override("font_size", 14)
		var style := StyleBoxFlat.new()
		style.bg_color = _color("card_face") if legal.has(i) else _color("card_disabled")
		style.border_color = _color("panel_border_gold") if legal.has(i) else _color("card_disabled_border")
		style.set_border_width_all(2)
		style.set_corner_radius_all(8)
		button.add_theme_stylebox_override("normal", style)
		button.add_theme_color_override("font_color", _color("card_text"))
		button.add_theme_color_override("font_disabled_color", _color("card_disabled_text"))
		button.pressed.connect(_on_card_pressed.bind(i))
		_wire_button_feel(button)
		hand_row.add_child(button)
		play_buttons.append(button)

func _summary_text() -> String:
	var result: Dictionary = game.summary()
	var winner_label := "Tu remportes la donne." if result["winner"] == "player" else ("L'IA remporte la donne." if result["winner"] == "ai" else "Égalité.")
	var player_suits: Dictionary = result["points_by_suit"]["player"]
	var ai_suits: Dictionary = result["points_by_suit"]["ai"]
	var mode_desc := ""
	if result["mode"] == "B":
		mode_desc = "\n\nMode B : Excuse jouable à tout moment, pioche gagnant d'abord, alternance entameur."
	return "%s\nMode %s  ·  graine %d%s\n\nScore : toi %s — IA %s / %s points\nPlis gagnés : toi %d — IA %d\n\nTes points par famille : %s\nPoints par famille de l'IA : %s\nBouts remportés : toi %d/3 — IA %d/3\nExcuse : toi %s — IA %s\n\nTotal actif : %s points · contrôle : %s" % [
		winner_label, result["mode"], result["seed"], mode_desc,
		Deck.points_text(result["player_points"]), Deck.points_text(result["ai_points"]), Deck.points_text(result["total_points"]),
		result["player_tricks"], result["ai_tricks"], _format_suit_points(player_suits), _format_suit_points(ai_suits),
		result["player_bouts"], result["ai_bouts"], "oui" if result["player_excuse"] else "non", "oui" if result["ai_excuse"] else "non",
		Deck.points_text(result["total_points"]), "OK" if result["score_conserved"] else "ERREUR"
	]

func _format_suit_points(suit_points: Dictionary) -> String:
	var labels := []
	for suit in ["spades", "hearts", "diamonds", "clubs", "trump"]:
		labels.append("%s %s" % [_suit_name(suit), Deck.points_text(int(suit_points[suit]))])
	return " · ".join(labels)

func _on_card_pressed(index: int) -> void:
	if busy:
		return
	if not game.play_card("player", index):
		if audio_feedback != null:
			audio_feedback.play("illegal_move")
		return
	if audio_feedback != null:
		audio_feedback.play("play_card")
	var gen := deal_generation
	busy = true
	_refresh()
	await get_tree().create_timer(0.35).timeout
	if gen != deal_generation:
		return
	if game.finished:
		busy = false
		_refresh()
		return
	if game.current_trick.size() == 1:
		game.play_ai_card()
		game.resolve_trick()
	else:
		game.resolve_trick()
	_play_trick_feedback()
	_refresh()
	if game.finished:
		_play_end_feedback()
	
	# Gestion de la pioche après chaque pli
	if not game.finished and game.draw_pile.size() > 0:
		var winner_is_player: bool = game.leader == "player"
		await _on_trick_ended(winner_is_player)
	
	if not game.finished and game.leader == "ai":
		await get_tree().create_timer(0.45).timeout
		if gen != deal_generation:
			return
		if not game.finished:
			game.play_ai_card()
	busy = false
	_refresh()

func _trick_text() -> String:
	if game.current_trick.is_empty():
		return "La table t'attend."
	var lines: Array[String] = []
	for play in game.current_trick:
		var who := "Toi" if play["player"] == "player" else "L'IA"
		lines.append("%s joue  %s" % [who, play["card"]["label"]])
	return "\n".join(lines)

func _turn_status() -> String:
	if game.finished:
		return game.last_result
	if busy:
		return tr("L'IA joue…\n") + game.last_result
	if game.can_player_play():
		return tr("À toi de jouer. Les cartes illégales sont grisées.\n") + game.last_result
	return tr("L'IA entame le prochain pli…\n") + game.last_result

func _suit_name(suit: String) -> String:
	match suit:
		"spades": return tr("Pique")
		"hearts": return tr("Cœur")
		"diamonds": return tr("Carreau")
		"clubs": return tr("Trèfle")
		"trump": return tr("Atout")
		"excuse": return tr("Excuse")
	return suit

func _on_export_pressed() -> void:
	if not game.finished:
		return
	
	var replay_data := game.export_replay()
	var json_string := JSON.stringify(replay_data)
	
	# Créer le dossier s'il n'existe pas
	var save_dir := "user://infinite_arcana/replays"
	if not DirAccess.dir_exists_absolute(save_dir):
		DirAccess.make_dir_recursive_absolute(save_dir)
	
	# Générer un nom de fichier basé sur la graine et le mode
	var timestamp := Time.get_unix_time_from_system()
	var filename := "seed_%d_%s_%d.json" % [game.seed, game.mode, timestamp]
	var filepath := save_dir + "/" + filename
	
	# Écrire le fichier
	var file := FileAccess.open(filepath, FileAccess.WRITE)
	if file != null:
		file.store_string(json_string)
		file.close()
		print("Replay exporté vers : ", filepath)
	else:
		print("Erreur lors de l'écriture du fichier de replay")

func _on_replay_export_pressed() -> void:
	if not game.finished:
		return
	
	var replay_data := game.export_replay()
	
	# Créer le contrôleur de replay
	replay_controller = ReplayController.new()
	add_child(replay_controller)
	replay_controller.setup_replay(replay_data)
	
	# Afficher l'overlay de replay
	replay_overlay.visible = true
	replay_controller.start_replay(replay_data)

func _on_trick_ended(winner_is_player: bool) -> void:
	# Ordre : gagnant pioche en premier
	if winner_is_player:
		await _animate_draw(player_hand, true)
		await _animate_draw(ai_hand, false)
	else:
		await _animate_draw(ai_hand, false)
		await _animate_draw(player_hand, true)

func _animate_draw(hand: Array, is_player: bool) -> void:
	# Mission 0016 : retour sonore et bouffée de poussière au moment de la pioche.
	if audio_feedback != null:
		audio_feedback.play("draw")
	var anchor: Vector2 = draw_label.get_global_rect().get_center() if draw_label != null else get_viewport_rect().size * 0.5
	_burst("card_draw", anchor)

# --- retours visuels et sonores (mission 0016) ------------------------------

func _play_trick_feedback() -> void:
	if game.trick_history.is_empty():
		return
	var last: Dictionary = game.trick_history[-1]
	if last["winner"] != "player":
		return
	if audio_feedback != null:
		audio_feedback.play("win_trick")
	_burst("trick_win", get_viewport_rect().size * 0.5)

func _play_end_feedback() -> void:
	if audio_feedback == null:
		return
	var result: Dictionary = game.summary()
	audio_feedback.play("game_end_win" if result["winner"] == "player" else "game_end_lose")

func _burst(effect_name: String, where: Vector2) -> void:
	var scene: PackedScene = load("res://effects/%s.tscn" % effect_name)
	if scene == null:
		return
	var burst: Node2D = scene.instantiate()
	add_child(burst)
	if burst.has_method("play_at"):
		burst.play_at(where - global_position)
	var timer := get_tree().create_timer(2.0)
	timer.timeout.connect(func() -> void:
		if is_instance_valid(burst):
			burst.queue_free()
	)

# Micro-interactions de la main : la carte se soulève au survol et s'enfonce
# à l'appui, sans déplacer la mise en page (le pitch est au centre).
func _wire_button_feel(button: Button) -> void:
	button.pivot_offset = button.custom_minimum_size * 0.5
	button.mouse_entered.connect(func() -> void: _pulse(button, Vector2(1.04, 1.04)))
	button.mouse_exited.connect(func() -> void: _pulse(button, Vector2.ONE))
	button.button_down.connect(func() -> void: _pulse(button, Vector2(0.97, 0.97), 0.05))
	button.button_up.connect(func() -> void: _pulse(button, Vector2.ONE, 0.08))

func _pulse(control: Control, target: Vector2, duration := 0.12) -> void:
	if not is_instance_valid(control):
		return
	if ProjectSettings.get_setting("accessibility/reduced_motion", false):
		control.scale = target
		return
	var tween := create_tween()
	tween.set_ease(Tween.EASE_OUT)
	tween.set_trans(Tween.TRANS_BACK)
	tween.tween_property(control, "scale", target, duration)
