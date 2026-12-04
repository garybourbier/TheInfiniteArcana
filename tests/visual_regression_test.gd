extends SceneTree

# Mission 0012 — régression visuelle des 78 cartes.
#
# La PREUVE tourne en headless, sans rendu GPU : les cartes sont composées sur le
# CPU depuis l'atlas (mêmes régions que scenes/cards/card_placeholder.tscn), puis
# comparées pixel à pixel aux images de référence de tests/references/cards/.
# Un premier passage écrit les références manquantes ; les passages suivants les
# comparent avec une tolérance de 1 % de pixels différents.

const Deck = preload("res://scripts/core/tarot_deck.gd")

const DEFINITIONS_PATH := "res://assets/cards/card_definitions.json"
const ATLAS_PATH := "res://assets/cards/atlas_cards.png"
const BACK_PATH := "res://assets/cards/card_back.png"
const CARD_SCENE_PATH := "res://scenes/cards/card_placeholder.tscn"
const DRAW_SHADER_PATH := "res://assets/shaders/card_draw.gdshader"
const HOVER_SHADER_PATH := "res://assets/shaders/card_hover.gdshader"
const REFERENCE_DIR := "res://tests/references/cards/"

const SUITS_EXPECTED := {"major": 22, "hearts": 14, "diamonds": 14, "spades": 14, "clubs": 14}
const TYPES_EXPECTED := {"major_arcana": 22, "court": 16, "number": 40}
const CARDS_EXPECTED := 78
const HAND_ROW_CARDS := 18
const HAND_ROW_GAP := 8
const PIXEL_TOLERANCE := 0.01
const RATIO_TOLERANCE := 0.01
const VIEWPORTS := [Vector2i(1440, 900), Vector2i(1280, 800), Vector2i(800, 600)]

var passed := 0
var failed := 0

var definitions: Dictionary = {}
var atlas_meta: Dictionary = {}
var atlas_image: Image
var atlas_texture: Texture2D
var back_image: Image
var reference_root := ""

func run_test(name: String, condition: bool, msg: String = "") -> void:
	if condition:
		print("[PASS] %s" % name)
		passed += 1
	else:
		printerr("[FAIL] %s%s" % [name, " - " + msg if msg else ""])
		failed += 1

func _initialize() -> void:
	print("=== Visual Regression Tests ===")
	if not _load_assets():
		quit(1)
		return
	reference_root = ProjectSettings.globalize_path(REFERENCE_DIR)
	DirAccess.make_dir_recursive_absolute(reference_root)
	test_atlas_metadata()
	test_all_card_sprites_loaded()
	test_card_dimensions()
	test_card_back_consistency()
	test_card_positions_grid()
	test_deck_asset_mapping()
	test_render_reference_match()
	test_hand_row_render()
	test_card_scene_layout()
	test_ui_scaling()
	test_animation_shaders()
	print("=== Results: %d passed, %d failed ===" % [passed, failed])
	quit(failed)

func _load_assets() -> bool:
	var text := FileAccess.get_file_as_string(DEFINITIONS_PATH)
	if text.is_empty():
		printerr("Définitions illisibles : %s" % DEFINITIONS_PATH)
		return false
	var data: Variant = JSON.parse_string(text)
	if typeof(data) != TYPE_DICTIONARY:
		printerr("card_definitions.json n'est pas un objet JSON.")
		return false
	definitions = data
	if typeof(definitions.get("atlas")) != TYPE_DICTIONARY or typeof(definitions.get("cards")) != TYPE_DICTIONARY:
		printerr("card_definitions.json sans bloc atlas ou cards.")
		return false
	atlas_meta = definitions["atlas"]
	atlas_image = Image.load_from_file(ProjectSettings.globalize_path(ATLAS_PATH))
	if atlas_image == null or atlas_image.is_empty():
		printerr("Atlas illisible : %s" % ATLAS_PATH)
		return false
	atlas_image.convert(Image.FORMAT_RGBA8)
	atlas_texture = ImageTexture.create_from_image(atlas_image)
	back_image = Image.load_from_file(ProjectSettings.globalize_path(BACK_PATH))
	if back_image == null or back_image.is_empty():
		printerr("Dos de carte illisible : %s" % BACK_PATH)
		return false
	back_image.convert(Image.FORMAT_RGBA8)
	return true

func _card_ids() -> Array:
	var ids := []
	for key in definitions["cards"]:
		ids.append(int(key))
	ids.sort()
	return ids

func _cell_size() -> Vector2i:
	return Vector2i(int(atlas_meta.get("cell_width", 0)), int(atlas_meta.get("cell_height", 0)))

func _columns() -> int:
	return int(atlas_meta.get("columns", 1))

func _region_of(card_id: int) -> Rect2i:
	var card: Dictionary = definitions["cards"][str(card_id)]
	var region: Dictionary = card["atlas"]
	return Rect2i(int(region["x"]), int(region["y"]), int(region["w"]), int(region["h"]))

func _sprite_for(card_id: int) -> AtlasTexture:
	var sprite := AtlasTexture.new()
	sprite.atlas = atlas_texture
	sprite.region = Rect2(_region_of(card_id))
	sprite.filter_clip = true
	return sprite

func _compose_card(card_id: int) -> Image:
	var region := _region_of(card_id)
	var image := Image.create(region.size.x, region.size.y, false, Image.FORMAT_RGBA8)
	image.fill(Color(0.025, 0.02, 0.035, 1.0))
	image.blit_rect(atlas_image, region, Vector2i.ZERO)
	return image

# Rend [identique, pixels différents, pixels comparés].
func _images_match(first: Image, second: Image) -> Array:
	if first.get_size() != second.get_size():
		return [false, -1, 0]
	var first_data := first.get_data()
	var second_data := second.get_data()
	var pixel_count := int(float(first_data.size()) / 4.0)
	if first_data == second_data:
		return [true, 0, pixel_count]
	var differing := 0
	for pixel in pixel_count:
		var base := pixel * 4
		for channel in 4:
			if absi(int(first_data[base + channel]) - int(second_data[base + channel])) > 2:
				differing += 1
				break
	return [float(differing) / float(pixel_count) <= PIXEL_TOLERANCE, differing, pixel_count]

func _find_texture_rect(node: Node) -> TextureRect:
	if node is TextureRect:
		return node
	for child in node.get_children():
		var found := _find_texture_rect(child)
		if found != null:
			return found
	return null

func test_atlas_metadata() -> void:
	var columns := _columns()
	var rows := int(atlas_meta.get("rows", 0))
	var cell := _cell_size()
	var declared := Vector2i(int(atlas_meta.get("image_width", 0)), int(atlas_meta.get("image_height", 0)))
	var actual := atlas_image.get_size()
	run_test("Atlas : grille de %d x %d cellules" % [columns, rows], columns * rows == CARDS_EXPECTED, "grille %d x %d ≠ %d" % [columns, rows, CARDS_EXPECTED])
	run_test("Atlas : image %d x %d conforme au JSON" % [actual.x, actual.y], actual == declared, "JSON %s, fichier %s" % [declared, actual])
	run_test("Atlas : cellules de %d x %d" % [cell.x, cell.y], Vector2i(columns * cell.x, rows * cell.y) == actual, "grille %d x %d ≠ %s" % [columns * cell.x, rows * cell.y, actual])
	run_test("Définitions : %d cartes" % CARDS_EXPECTED, definitions["cards"].size() == CARDS_EXPECTED, "reçu %d" % definitions["cards"].size())

func test_all_card_sprites_loaded() -> void:
	var missing: Array[int] = []
	var empty_region: Array[int] = []
	for card_id in CARDS_EXPECTED:
		if not definitions["cards"].has(str(card_id)):
			missing.append(card_id)
			continue
		var sprite := _sprite_for(card_id)
		if sprite.atlas == null or sprite.region.size.x <= 0.0 or sprite.region.size.y <= 0.0:
			empty_region.append(card_id)
	run_test("78 sprites chargés", missing.is_empty(), "cartes absentes : %s" % [missing])
	run_test("Régions de sprite non vides", empty_region.is_empty(), "régions vides : %s" % [empty_region])

func test_card_dimensions() -> void:
	var cell := _cell_size()
	var ratio := float(cell.x) / float(cell.y)
	var hashes := {}
	for card_id in _card_ids():
		var region := _region_of(card_id)
		var region_ratio := float(region.size.x) / float(region.size.y)
		var ok := region.size == cell and absf(region_ratio - ratio) <= RATIO_TOLERANCE
		run_test("Carte %02d : %d x %d" % [card_id, region.size.x, region.size.y], ok, "taille %s, ratio %.3f ≠ %.3f" % [region.size, region_ratio, ratio])
		hashes[hash(_compose_card(card_id).get_data())] = true
	run_test("78 cartes visuellement distinctes", hashes.size() == CARDS_EXPECTED, "seulement %d images différentes" % hashes.size())

func test_card_back_consistency() -> void:
	var cell := _cell_size()
	run_test("Dos de carte : %d x %d" % [back_image.get_width(), back_image.get_height()], Vector2i(back_image.get_size()) == cell, "taille %s ≠ %s" % [back_image.get_size(), cell])
	var colors := {}
	for y in back_image.get_height():
		for x in back_image.get_width():
			colors[back_image.get_pixel(x, y).to_rgba32()] = true
	run_test("Dos de carte : motif non vide", colors.size() > 2, "seulement %d couleur(s)" % colors.size())
	var identical := false
	for card_id in _card_ids():
		if back_image.get_data() == _compose_card(card_id).get_data():
			identical = true
			break
	run_test("Dos distinct des 78 faces", not identical)

func test_card_positions_grid() -> void:
	var columns := _columns()
	var cell := _cell_size()
	var origins := {}
	var misplaced: Array[int] = []
	var outside: Array[int] = []
	var bounds := Rect2i(Vector2i.ZERO, atlas_image.get_size())
	for card_id in _card_ids():
		var region := _region_of(card_id)
		var expected := Vector2i((card_id % columns) * cell.x, int(float(card_id) / float(columns)) * cell.y)
		if region.position != expected:
			misplaced.append(card_id)
		if not bounds.encloses(region):
			outside.append(card_id)
		origins["%d_%d" % [region.position.x, region.position.y]] = card_id
	run_test("Positions : chaque carte sur sa cellule de grille", misplaced.is_empty(), "cartes décalées : %s" % [misplaced])
	run_test("Positions : %d cellules sans chevauchement" % CARDS_EXPECTED, origins.size() == CARDS_EXPECTED, "%d cellules pour %d cartes" % [origins.size(), CARDS_EXPECTED])
	run_test("Positions : toutes les régions dans l'atlas", outside.is_empty(), "hors atlas : %s" % [outside])

func test_deck_asset_mapping() -> void:
	var suits := {}
	var types := {}
	var unnamed: Array[int] = []
	for card_id in _card_ids():
		var card: Dictionary = definitions["cards"][str(card_id)]
		var suit := str(card["suit"])
		suits[suit] = int(suits.get(suit, 0)) + 1
		var card_type := str(card["type"])
		types[card_type] = int(types.get(card_type, 0)) + 1
		if str(card["name"]).strip_edges().is_empty():
			unnamed.append(card_id)
	run_test("Familles : 22 atouts et 14 cartes par couleur", suits == SUITS_EXPECTED, "reçu %s" % [suits])
	run_test("Types : 22 majeurs, 16 honneurs, 40 nombres", types == TYPES_EXPECTED, "reçu %s" % [types])
	run_test("Noms : chaque carte est nommée", unnamed.is_empty(), "sans nom : %s" % [unnamed])
	var deck := Deck.create_deck()
	run_test("Correspondance avec TarotDeck", deck.size() == definitions["cards"].size(), "TarotDeck %d, atlas %d" % [deck.size(), definitions["cards"].size()])

func test_render_reference_match() -> void:
	var created := 0
	var compared := 0
	var mismatched: Array[String] = []
	for card_id in _card_ids():
		var image := _compose_card(card_id)
		var path := "%s/card_%02d.png" % [reference_root, card_id]
		if not FileAccess.file_exists(path):
			image.save_png(path)
			created += 1
			continue
		var reference := Image.load_from_file(path)
		if reference == null or reference.is_empty():
			mismatched.append("card_%02d illisible" % card_id)
			continue
		compared += 1
		var verdict := _images_match(image, reference)
		if not verdict[0]:
			mismatched.append("card_%02d : %d px sur %d" % [card_id, verdict[1], verdict[2]])
	var complete := mismatched.is_empty() and compared + created == CARDS_EXPECTED
	run_test("Rendus : %d cartes comparées aux références (1 %% de tolérance)" % CARDS_EXPECTED, complete, "écarts : %s, comparées %d, créées %d" % [mismatched, compared, created])
	if created > 0:
		print("  %d référence(s) créée(s) dans %s" % [created, REFERENCE_DIR])

func test_hand_row_render() -> void:
	var cell := _cell_size()
	var width := HAND_ROW_CARDS * cell.x + (HAND_ROW_CARDS - 1) * HAND_ROW_GAP
	var row := Image.create(width, cell.y, false, Image.FORMAT_RGBA8)
	row.fill(Color(0.025, 0.02, 0.035, 1.0))
	var ids := _card_ids()
	for index in HAND_ROW_CARDS:
		row.blit_rect(atlas_image, _region_of(ids[index]), Vector2i(index * (cell.x + HAND_ROW_GAP), 0))
	var path := "%s/hand_row.png" % reference_root
	if not FileAccess.file_exists(path):
		row.save_png(path)
		run_test("Main : référence de %d cartes créée" % HAND_ROW_CARDS, true)
		return
	var reference := Image.load_from_file(path)
	if reference == null or reference.is_empty():
		run_test("Main : %d cartes alignées comparées" % HAND_ROW_CARDS, false, "référence illisible")
		return
	var verdict := _images_match(row, reference)
	run_test("Main : %d cartes alignées comparées" % HAND_ROW_CARDS, verdict[0], "écarts : %d px sur %d" % [verdict[1], verdict[2]])

func test_card_scene_layout() -> void:
	run_test("Scène carte : card_placeholder.tscn présente", ResourceLoader.exists(CARD_SCENE_PATH), CARD_SCENE_PATH)
	var packed := load(CARD_SCENE_PATH) as PackedScene
	run_test("Scène carte : scène chargeable", packed != null, "chargement impossible")
	if packed == null:
		return
	var card := packed.instantiate()
	var texture_rect := _find_texture_rect(card)
	run_test("Scène carte : TextureRect trouvé", texture_rect != null, "aucun TextureRect")
	if texture_rect != null:
		run_test("Scène carte : texture plein cadre", is_equal_approx(texture_rect.anchor_right, 1.0) and is_equal_approx(texture_rect.anchor_bottom, 1.0), "ancres %.2f / %.2f" % [texture_rect.anchor_right, texture_rect.anchor_bottom])
		run_test("Scène carte : étirement complet", texture_rect.stretch_mode == TextureRect.STRETCH_SCALE, "mode %d" % texture_rect.stretch_mode)
		var sprite := _sprite_for(0)
		texture_rect.texture = sprite
		run_test("Scène carte : région de la carte 00 appliquée", texture_rect.texture == sprite and sprite.region == Rect2(_region_of(0)), "région %s" % [sprite.region])
	card.free()

func test_ui_scaling() -> void:
	var cell := _cell_size()
	var row_width := HAND_ROW_CARDS * cell.x + (HAND_ROW_CARDS - 1) * HAND_ROW_GAP
	var row := Image.create(row_width, cell.y, false, Image.FORMAT_RGBA8)
	row.fill(Color(0.025, 0.02, 0.035, 1.0))
	var ids := _card_ids()
	for index in HAND_ROW_CARDS:
		row.blit_rect(atlas_image, _region_of(ids[index]), Vector2i(index * (cell.x + HAND_ROW_GAP), 0))
	var card_ratio := float(cell.x) / float(cell.y)
	for viewport in VIEWPORTS:
		var scale := float(viewport.x) / float(row_width)
		var card_width := float(cell.x) * scale
		var card_height := float(cell.y) * scale
		var fits := card_height <= float(viewport.y) and absf(card_width / card_height - card_ratio) <= RATIO_TOLERANCE
		run_test("Écran %d x %d : %d cartes de %.1f x %.1f px" % [viewport.x, viewport.y, HAND_ROW_CARDS, card_width, card_height], fits, "ratio %.3f ≠ %.3f ou hauteur %d > %d" % [card_width / maxf(card_height, 1.0), card_ratio, int(card_height), viewport.y])
		var scaled := row.duplicate() as Image
		var height := maxi(1, int(round(float(cell.y) * scale)))
		scaled.resize(viewport.x, height, Image.INTERPOLATE_NEAREST)
		var path := "%s/hand_row_%dx%d.png" % [reference_root, viewport.x, viewport.y]
		if not FileAccess.file_exists(path):
			scaled.save_png(path)
			continue
		var reference := Image.load_from_file(path)
		var verdict := _images_match(scaled, reference) if reference != null else [false, -1, 0]
		run_test("Écran %d x %d : rendu de la main comparé" % [viewport.x, viewport.y], verdict[0], "écarts : %d px sur %d" % [verdict[1], verdict[2]])

func test_animation_shaders() -> void:
	for path in [DRAW_SHADER_PATH, HOVER_SHADER_PATH]:
		var shader := load(path) as Shader
		run_test("Shader %s chargé" % path.get_file(), shader != null, "chargement impossible")
		if shader == null:
			continue
		run_test("Shader %s cible les cartes 2D" % path.get_file(), shader.code.contains("shader_type canvas_item"), "pas un shader canvas_item")
	var draw_shader := load(DRAW_SHADER_PATH) as Shader
	if draw_shader != null:
		run_test("Animation de pioche : uniforme progress", draw_shader.code.contains("uniform float progress"), "uniforme progress absent")
		run_test("Animation de pioche : liseré doré", draw_shader.code.contains("glow_color"), "glow_color absent")
	var hover_shader := load(HOVER_SHADER_PATH) as Shader
	if hover_shader != null:
		run_test("Survol : uniforme hover_amount", hover_shader.code.contains("uniform float hover_amount"), "uniforme hover_amount absent")
