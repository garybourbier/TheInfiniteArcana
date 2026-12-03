extends Control

const Game = preload("res://scripts/core/tarot_game.gd")
const Deck = preload("res://scripts/core/tarot_deck.gd")
const ReplayController = preload("res://scripts/ui/replay_controller.gd")

var game = Game.new()
var status_label: Label
var trick_label: Label
var score_label: Label
var hand_row: HBoxContainer
var draw_label: Label
var mode_label: Label
var seed_input: LineEdit
var difficulty_selector: OptionButton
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

func _ready() -> void:
	seed_rng.randomize()
	_build_interface()
	_start_mode("A1", true)

func _build_interface() -> void:
	var background := ColorRect.new()
	background.color = Color("100d18")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)

	var page := VBoxContainer.new()
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	page.add_theme_constant_override("separation", 14)
	page.add_theme_constant_override("margin_left", 30)
	page.add_theme_constant_override("margin_right", 30)
	page.add_theme_constant_override("margin_top", 22)
	page.add_theme_constant_override("margin_bottom", 22)
	add_child(page)

	var title := Label.new()
	title.text = "THE INFINITE ARCANA   /   DUEL DE TAROT"
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", Color("e8c982"))
	page.add_child(title)

	var mode_row := HBoxContainer.new()
	mode_row.add_theme_constant_override("separation", 10)
	page.add_child(mode_row)
	mode_label = Label.new()
	mode_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mode_row.add_child(mode_label)
	for mode in ["A1", "A2", "B"]:
		var button := Button.new()
		button.text = "Mode %s" % mode
		button.custom_minimum_size = Vector2(118, 42)
		button.pressed.connect(_start_mode.bind(mode))
		mode_row.add_child(button)
	difficulty_selector = OptionButton.new()
	for label in ["IA facile", "IA normale", "IA difficile"]:
		difficulty_selector.add_item(label)
	difficulty_selector.select(1)
	difficulty_selector.item_selected.connect(_on_difficulty_selected)
	mode_row.add_child(difficulty_selector)
	game.set_difficulty("normal")

	var seed_row := HBoxContainer.new()
	seed_row.add_theme_constant_override("separation", 10)
	page.add_child(seed_row)
	var seed_caption := Label.new()
	seed_caption.text = "Graine de donne"
	seed_row.add_child(seed_caption)
	seed_input = LineEdit.new()
	seed_input.custom_minimum_size.x = 220
	seed_input.placeholder_text = "nombre entier"
	seed_input.tooltip_text = "Une même graine et un même mode recréent la même donne."
	seed_row.add_child(seed_input)
	var new_deal_button := Button.new()
	new_deal_button.text = "Nouvelle donne"
	new_deal_button.pressed.connect(_on_new_deal_pressed)
	seed_row.add_child(new_deal_button)
	var replay_button := Button.new()
	replay_button.text = "Rejouer cette graine"
	replay_button.pressed.connect(_on_replay_pressed)
	seed_row.add_child(replay_button)

	score_label = Label.new()
	score_label.add_theme_font_size_override("font_size", 21)
	score_label.add_theme_color_override("font_color", Color("f2e8d5"))
	page.add_child(score_label)
	draw_label = Label.new()
	draw_label.add_theme_color_override("font_color", Color("b7aabc"))
	page.add_child(draw_label)

	var table := PanelContainer.new()
	table.size_flags_vertical = Control.SIZE_EXPAND_FILL
	table.custom_minimum_size.y = 230
	var table_style := StyleBoxFlat.new()
	table_style.bg_color = Color("211a2c")
	table_style.border_color = Color("705542")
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
	status_label.add_theme_color_override("font_color", Color("d0c3d8"))
	table_content.add_child(status_label)

	var hand_header := HBoxContainer.new()
	page.add_child(hand_header)
	var hand_title := Label.new()
	hand_title.text = "TA MAIN — clique une carte légale"
	hand_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hand_title.add_theme_color_override("font_color", Color("e8c982"))
	hand_header.add_child(hand_title)
	var sort_button := Button.new()
	sort_button.text = "Trier la main"
	sort_button.pressed.connect(_on_sort_hand_pressed)
	hand_header.add_child(sort_button)
	var history_button := Button.new()
	history_button.text = "Journal des plis"
	history_button.pressed.connect(_on_history_pressed)
	hand_header.add_child(history_button)
	var help_button := Button.new()
	help_button.text = "Aide règles"
	help_button.pressed.connect(open_rules_help)
	hand_header.add_child(help_button)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size.y = 178
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	page.add_child(scroll)
	hand_row = HBoxContainer.new()
	hand_row.add_theme_constant_override("separation", 8)
	scroll.add_child(hand_row)

	var footer := Label.new()
	footer.text = "Règles de prototype : suivre la couleur, couper si l'on n'a pas la couleur, surcouper à l'atout si possible. L'Excuse ne gagne pas le pli."
	footer.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	footer.add_theme_color_override("font_color", Color("9f92aa"))
	page.add_child(footer)
	_build_summary_overlay()
	_build_history_overlay()
	_build_help_overlay()

func _build_help_overlay() -> void:
	help_overlay = ColorRect.new()
	help_overlay.color = Color(0.035, 0.025, 0.05, 0.92)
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
	panel_style.bg_color = Color("211a2c")
	panel_style.border_color = Color("bd9652")
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(14)
	panel.add_theme_stylebox_override("panel", panel_style)
	center.add_child(panel)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 12)
	panel.add_child(content)
	var title := Label.new()
	title.text = "AIDE AUX RÈGLES — PROTOTYPE DUEL (RÈGLES MAISON)"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", Color("e8c982"))
	content.add_child(title)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(scroll)
	help_label = Label.new()
	help_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	help_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	help_label.add_theme_font_size_override("font_size", 15)
	help_label.add_theme_color_override("font_color", Color("f2e8d5"))
	help_label.text = rules_help_text()
	scroll.add_child(help_label)
	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	content.add_child(actions)
	var close_button := Button.new()
	close_button.text = "Fermer et reprendre la donne"
	close_button.custom_minimum_size = Vector2(220, 40)
	close_button.pressed.connect(_on_help_close_pressed)
	actions.add_child(close_button)

func _build_summary_overlay() -> void:
	summary_overlay = ColorRect.new()
	summary_overlay.color = Color(0.035, 0.025, 0.05, 0.92)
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
	panel_style.bg_color = Color("211a2c")
	panel_style.border_color = Color("bd9652")
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(14)
	panel.add_theme_stylebox_override("panel", panel_style)
	center.add_child(panel)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 14)
	panel.add_child(content)
	var title := Label.new()
	title.text = "RÉSULTAT DE LA DONNE"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", Color("e8c982"))
	content.add_child(title)
	summary_label = Label.new()
	summary_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	summary_label.add_theme_font_size_override("font_size", 17)
	summary_label.add_theme_color_override("font_color", Color("f2e8d5"))
	content.add_child(summary_label)
	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	actions.add_theme_constant_override("separation", 12)
	content.add_child(actions)
	var replay := Button.new()
	replay.text = "Rejouer cette graine"
	replay.pressed.connect(_on_replay_pressed)
	actions.add_child(replay)
	var new_deal := Button.new()
	new_deal.text = "Nouvelle donne"
	new_deal.pressed.connect(_on_new_deal_pressed)
	actions.add_child(new_deal)
	var history_button := Button.new()
	history_button.text = "Voir le journal"
	history_button.pressed.connect(_on_history_pressed)
	actions.add_child(history_button)

func _build_history_overlay() -> void:
	history_overlay = ColorRect.new()
	history_overlay.color = Color(0.035, 0.025, 0.05, 0.92)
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
	panel_style.bg_color = Color("211a2c")
	panel_style.border_color = Color("bd9652")
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(14)
	panel.add_theme_stylebox_override("panel", panel_style)
	center.add_child(panel)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 12)
	panel.add_child(content)
	var title := Label.new()
	title.text = "JOURNAL DES PLIS — CARTES DÉJÀ JOUÉES"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", Color("e8c982"))
	content.add_child(title)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(scroll)
	history_label = Label.new()
	history_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	history_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	history_label.add_theme_color_override("font_color", Color("f2e8d5"))
	scroll.add_child(history_label)
	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	actions.add_theme_constant_override("separation", 12)
	content.add_child(actions)
	var export_button := Button.new()
	export_button.text = "Exporter en JSON local"
	export_button.pressed.connect(_on_export_history_pressed)
	actions.add_child(export_button)
	var close_button := Button.new()
	close_button.text = "Fermer"
	close_button.pressed.connect(_on_history_close_pressed)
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
	mode_label.text = "%s  ·  Graine : %d  ·  %s" % [_mode_description(), current_seed, _difficulty_label()]
	busy = false
	_refresh()

func _on_difficulty_selected(index: int) -> void:
	var levels := ["easy", "normal", "hard"]
	game.set_difficulty(levels[index])
	mode_label.text = "%s  ·  Graine : %d  ·  %s" % [_mode_description(), current_seed, _difficulty_label()]

func _difficulty_label() -> String:
	match game.difficulty:
		"easy": return "IA facile"
		"hard": return "IA difficile"
	return "IA normale"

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
	match event.keycode:
		KEY_F1, KEY_H:
			if help_overlay.visible:
				close_rules_help()
			else:
				open_rules_help()
			get_viewport().set_input_as_handled()
		KEY_ESCAPE:
			if help_overlay.visible:
				close_rules_help()
				get_viewport().set_input_as_handled()
			elif history_overlay.visible:
				_on_history_close_pressed()
				get_viewport().set_input_as_handled()
		KEY_T:
			if not help_overlay.visible and not history_overlay.visible and not summary_overlay.visible:
				_on_sort_hand_pressed()
				get_viewport().set_input_as_handled()
		KEY_J:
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
		status_label.text = "Impossible d'écrire l'historique localement."
		return
	file.store_string(JSON.stringify(game.export_trick_history(), "\t"))
	file.close()
	status_label.text = "Journal exporté localement : %s" % file_name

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
	score_label.text = "TOI   %s pts     —     %s pts   IA     |     Pli %d / %d" % [Deck.points_text(game.points["player"]), Deck.points_text(game.points["ai"]), game.trick_number, game.tricks_total()]
	draw_label.text = "Cartes restantes — toi : %d   ·   IA : %d   ·   pioche : %d" % [game.player_hand.size(), game.ai_hand.size(), game.draw_pile.size()]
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
		button.tooltip_text = "%s — %s — %s points" % [card["name"], _suit_name(card["suit"]), Deck.points_text(int(card["points"]))]
		button.add_theme_font_size_override("font_size", 14)
		var style := StyleBoxFlat.new()
		style.bg_color = Color("ded0b5") if legal.has(i) else Color("817b7b")
		style.border_color = Color("bd9652") if legal.has(i) else Color("5d5661")
		style.set_border_width_all(2)
		style.set_corner_radius_all(8)
		button.add_theme_stylebox_override("normal", style)
		button.add_theme_color_override("font_color", Color("28202b"))
		button.add_theme_color_override("font_disabled_color", Color("4d4650"))
		button.pressed.connect(_on_card_pressed.bind(i))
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
	if busy or not game.play_card("player", index):
		return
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
	_refresh()
	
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
		return "L'IA joue…\n" + game.last_result
	if game.can_player_play():
		return "À toi de jouer. Les cartes illégales sont grisées.\n" + game.last_result
	return "L'IA entame le prochain pli…\n" + game.last_result

func _suit_name(suit: String) -> String:
	match suit:
		"spades": return "Pique"
		"hearts": return "Cœur"
		"diamonds": return "Carreau"
		"clubs": return "Trèfle"
		"trump": return "Atout"
		"excuse": return "Excuse"
	return suit

func _on_trick_ended(winner_is_player: bool) -> void:
	# Ordre : gagnant pioche en premier
	if winner_is_player:
		await _animate_draw(player_hand, true)
		await _animate_draw(ai_hand, false)
	else:
		await _animate_draw(ai_hand, false)
		await _animate_draw(player_hand, true)

func _animate_draw(hand: Array, is_player: bool) -> void:
	# Placeholder pour l'animation
	pass
