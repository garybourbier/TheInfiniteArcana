extends Control

const Game = preload("res://scripts/core/tarot_game.gd")
const Deck = preload("res://scripts/core/tarot_deck.gd")

var game = Game.new()
var status_label: Label
var trick_label: Label
var score_label: Label
var hand_row: HBoxContainer
var draw_label: Label
var mode_label: Label
var seed_input: LineEdit
var difficulty_selector: OptionButton
var play_buttons: Array[Button] = []
var busy := false
var seed_rng := RandomNumberGenerator.new()
var current_seed := 0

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
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size.y = 178
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	page.add_child(scroll)
	hand_row = HBoxContainer.new()
	hand_row.add_theme_constant_override("separation", 8)
	scroll.add_child(hand_row)

	var footer := Label.new()
	footer.text = "Règles de prototype : suivre la couleur, couper si l'on est chicane, surcouper à l'atout si possible. L'Excuse ne gagne pas le pli."
	footer.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	footer.add_theme_color_override("font_color", Color("9f92aa"))
	page.add_child(footer)

func _start_mode(selected_mode: String, randomize_seed: bool = false) -> void:
	if randomize_seed or not seed_input.text.strip_edges().is_valid_int():
		current_seed = seed_rng.randi_range(1, 2147483647)
	else:
		current_seed = int(seed_input.text.strip_edges())
		if current_seed == 0:
			current_seed = seed_rng.randi_range(1, 2147483647)
	seed_input.text = str(current_seed)
	game.start_game_with_seed(selected_mode, current_seed)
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

func _on_card_pressed(index: int) -> void:
	if busy or not game.play_card("player", index):
		return
	busy = true
	_refresh()
	await get_tree().create_timer(0.35).timeout
	if game.finished:
		return
	if game.current_trick.size() == 1:
		game.play_ai_card()
		game.resolve_trick()
	else:
		game.resolve_trick()
	_refresh()
	if not game.finished and game.leader == "ai":
		await get_tree().create_timer(0.45).timeout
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
