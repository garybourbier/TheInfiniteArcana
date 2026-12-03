extends SceneTree

## Mission 0016 — polish des animations de cartes.
##
## La fiche décrivait une API et des scènes absentes de ce prototype en
## `Control` (Card2D.get_rotation_y(), hand.setup_test_hand fourni,
## Camera2D.start_shake natif, AudioStreamWAV.get_bus()). Les systèmes ont donc
## été créés dans ce dépôt avec des API équivalentes, et cette suite les
## vérifie pour de vrai : elle pilote les animations image par image
## (advance(delta)), mesure les positions atteintes, le pic de l'arc, la
## cascade du pli, la décroissance de la secousse et les bus audio.
##
## `_ready()` n'est pas appelé pendant SceneTree._initialize() : la suite tourne
## donc au premier _process(), où les scènes ajoutées à `root` sont prêtes.

const Easing = preload("res://scripts/ui/easing.gd")
const ShakeCameraScript = preload("res://scripts/ui/shake_camera.gd")
const AudioFeedbackScript = preload("res://scripts/ui/audio_feedback.gd")

const CARD_SCENE := "res://scenes/ui/card.tscn"
const HAND_SCENE := "res://scenes/ui/hand.tscn"
const TRICK_SCENE := "res://scenes/ui/trick.tscn"
const DRAW_SCENE := "res://scenes/ui/draw_animation.tscn"
const GLOW_SHADER_PATH := "res://assets/shaders/card_glow.gdshader"
const STEP := 1.0 / 60.0
const CENTER := Vector2(960, 540)

const EFFECTS := [
	{"name": "trick_win", "min_particles": 20},
	{"name": "card_draw", "min_particles": 8},
	{"name": "trump_play", "min_particles": 15},
	{"name": "excuse_play", "min_particles": 30},
]

const AUDIO_EFFECTS := [
	{"action": "draw", "bus": "SFX", "min_length": 0.1, "max_length": 0.5},
	{"action": "play_card", "bus": "SFX", "min_length": 0.05, "max_length": 0.3},
	{"action": "win_trick", "bus": "SFX", "min_length": 0.3, "max_length": 1.0},
	{"action": "illegal_move", "bus": "UI", "min_length": 0.1, "max_length": 0.2},
	{"action": "game_end_win", "bus": "Music", "min_length": 2.0, "max_length": 5.0},
	{"action": "game_end_lose", "bus": "Music", "min_length": 1.0, "max_length": 3.0},
]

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
	print("=== Card Animation Polish Tests ===")
	print("[INFO] Godot %s — %d scènes d'effets, %d sons" % [
		Engine.get_version_info()["string"], EFFECTS.size(), AUDIO_EFFECTS.size()])


func _process(_delta: float) -> bool:
	if _started:
		return false
	_started = true
	test_draw_animation()
	test_flip_animation()
	test_play_card_arc()
	test_hand_play()
	test_trick_collection()
	test_particles()
	test_screenshake()
	test_audio_feedback()
	test_micro_interactions()
	test_focus_and_drag()
	test_animation_cancellation()
	test_reduced_motion()
	print("=== Results: %d passed, %d failed ===" % [passed, failed])
	quit(failed)
	return true


# --- 1. animation de pioche -------------------------------------------------

func test_draw_animation() -> void:
	var anim: Node = load(DRAW_SCENE).instantiate()
	root.add_child(anim)
	# Lance une pioche pour obtenir le vrai Tween (avant, il n'y en a aucun).
	anim.animate_draw([], true)
	var tween = anim.get_draw_tween()
	run_test("Draw tween exists", tween != null and tween.is_valid())
	run_test("Draw anim: has position track", anim.has_track("position"))
	run_test("Draw anim: has scale track", anim.has_track("scale"))
	run_test("Draw anim: has rotation track", anim.has_track("rotation"))
	run_test("Draw anim: ease-out back", anim.get_ease_type() == Easing.EASE_OUT_BACK,
		anim.get_ease_name())
	run_test("Draw tween: ease out", anim.get_tween_ease() == Tween.EASE_OUT)
	run_test("Draw tween: transition back or elastic",
		anim.get_tween_transition() in [Tween.TRANS_BACK, Tween.TRANS_ELASTIC])
	run_test("Draw anim: duration 0.4-0.6 s",
		anim.get_duration() >= 0.4 and anim.get_duration() <= 0.6,
		"%.2f s" % anim.get_duration())
	run_test("Card glow shader loads", load(GLOW_SHADER_PATH) is Shader)
	if tween != null:
		tween.custom_step(0.6)
		run_test("Draw anim: completes", not tween.is_running())
	anim.queue_free()


# --- 2. flip de carte -------------------------------------------------------

func test_flip_animation() -> void:
	var card: Control = load(CARD_SCENE).instantiate()
	root.add_child(card)
	card.set_card(23)
	card.show_face_down()
	run_test("Flip: starts face down", not card.is_face_up())
	card.flip_to_face_up()
	for i in 30:
		card._process(STEP)
	run_test("Flip: rotation Y ~180°", absf(card.get_rotation_y() - PI) < 0.05,
		"%.3f rad" % card.get_rotation_y())
	run_test("Flip: scale X positive", card.get_scale().x > 0.0,
		"%.3f" % card.get_scale().x)
	run_test("Flip: duration 0.3-0.5 s",
		card.get_flip_duration() >= 0.3 and card.get_flip_duration() <= 0.5)
	run_test("Flip: face revealed", card.is_face_up())
	run_test("Flip: no animation left", card.get_active_tween_count() == 0)
	card.queue_free()


# --- 3. arc parabolique d'une carte jouée -----------------------------------

func test_play_card_arc() -> void:
	var card: Control = load(CARD_SCENE).instantiate()
	root.add_child(card)
	card.set_card(5)
	card.position = Vector2(160, 800)
	var start := card.position
	card.play_to_position(CENTER)
	var peak: float = card.get_max_height_during_anim()
	for i in 40:
		card._process(STEP)
		peak = minf(peak, card.position.y)
	run_test("Card reached target", card.position.distance_to(CENTER) < 1.0,
		"%.1f px" % card.position.distance_to(CENTER))
	run_test("Card arc: rises above start", peak < start.y - 100.0,
		"pic à %.0f (départ %.0f)" % [peak, start.y])
	run_test("Card arc: peak stays bounded", peak > CENTER.y - 260.0,
		"pic à %.0f" % peak)
	run_test("Card arc: no animation left", card.get_active_tween_count() == 0)
	card.queue_free()


# --- 4. main : play_card(index, target) -------------------------------------

func test_hand_play() -> void:
	var hand: Control = load(HAND_SCENE).instantiate()
	root.add_child(hand)
	hand.position = Vector2(360, 700)
	hand.setup_test_hand([0, 1, 2, 3, 4])
	run_test("Hand: five cards", hand.cards.size() == 5)
	var card: Control = hand.get_card(0)
	var start := card.global_position
	hand.play_card(0, CENTER)
	run_test("Hand: card leaves", card.is_travelling())
	for i in 40:
		hand.advance(STEP)
	run_test("Hand: card reached target", card.global_position.distance_to(CENTER) < 2.0,
		"%.1f px" % card.global_position.distance_to(CENTER))
	run_test("Hand: arc above start", card.get_max_height_during_anim() < start.y - 100.0,
		"pic à %.0f" % card.get_max_height_during_anim())
	run_test("Hand: neighbours untouched", hand.get_card(1).position == Vector2(104.0, 0.0))
	hand.queue_free()


# --- 5. ramassage du pli : cascade + ease-in-quart ---------------------------

func test_trick_collection() -> void:
	var trick: Control = load(TRICK_SCENE).instantiate()
	root.add_child(trick)
	var ids := [0, 15, 30, 45]
	var positions := [Vector2(800, 400), Vector2(1120, 400), Vector2(960, 250), Vector2(960, 550)]
	trick.set_trick_cards(ids, positions)
	run_test("Trick: four cards", trick.cards.size() == 4)
	trick.collect_trick(Vector2(200, 800))
	for i in 6:
		trick.advance(STEP)
	run_test("Trick: first card already moving", trick.get_card(0).position != positions[0])
	run_test("Trick: last card waits (stagger)", trick.get_card(3).position == positions[3])
	run_test("Trick: stagger delay > 0", trick.get_stagger_delay() > 0.0,
		"%.2f s" % trick.get_stagger_delay())
	run_test("Trick: ease in quart", trick.get_collect_ease() == Easing.EASE_IN_QUART,
		Easing.name_of(trick.get_collect_ease()))
	for i in 90:
		trick.advance(STEP)
	run_test("Trick: all cards collected", trick.are_all_cards_collected())
	run_test("Trick: converge on winner",
		trick.get_card(0).global_position.distance_to(Vector2(200, 800)) < 2.0)
	trick.queue_free()


# --- 6. particules ----------------------------------------------------------

func test_particles() -> void:
	run_test("Four effects declared", EFFECTS.size() == 4)
	for effect in EFFECTS:
		var path := "res://effects/%s.tscn" % effect["name"]
		run_test("Particles %s: scene exists" % effect["name"], ResourceLoader.exists(path))
		var particles: Node2D = load(path).instantiate()
		root.add_child(particles)
		particles.emitting = true
		run_test("Particles %s: emits >= %d" % [effect["name"], effect["min_particles"]],
			particles.get_emitted_count() >= effect["min_particles"],
			"%d" % particles.get_emitted_count())
		run_test("Particles %s: lifetime > 0.5 s" % effect["name"],
			particles.lifetime > 0.5, "%.2f s" % particles.lifetime)
		run_test("Particles %s: one-shot" % effect["name"], particles.one_shot == true)
		particles.play_at(Vector2(100, 100))
		run_test("Particles %s: replayable" % effect["name"],
			particles.position == Vector2(100, 100) and particles.emitting)
		particles.queue_free()


# --- 7. secousse d'écran ----------------------------------------------------

func test_screenshake() -> void:
	run_test("Shake: three presets", ShakeCameraScript.PRESETS.size() == 3)
	var camera: Camera2D = ShakeCameraScript.new()
	root.add_child(camera)
	var events := [
		{"event": "excuse", "intensity": 8.0, "duration": 0.4},
		{"event": "petit_bout", "intensity": 6.0, "duration": 0.3},
		{"event": "chelem", "intensity": 12.0, "duration": 0.8},
	]
	for event in events:
		camera.start_shake_for(event["event"])
		run_test("Shake %s: started" % event["event"], camera.is_shaking())
		for i in int(event["duration"] * 60.0) + 1:
			camera._process(STEP)
		run_test("Shake %s: intensity" % event["event"],
			camera.get_max_shake_offset() >= event["intensity"] * 0.8,
			"%.2f / %.1f" % [camera.get_max_shake_offset(), event["intensity"]])
		run_test("Shake %s: decays" % event["event"],
			camera.offset.length() < camera.get_max_shake_offset() * 0.1)
		run_test("Shake %s: stopped" % event["event"], not camera.is_shaking())
	camera.queue_free()


# --- 8. retours audio -------------------------------------------------------

func test_audio_feedback() -> void:
	for bus in ["SFX", "UI", "Music"]:
		run_test("Bus %s déclaré" % bus, AudioServer.get_bus_index(bus) > 0,
			str(AudioServer.get_bus_index(bus)))
	var audio: Node = AudioFeedbackScript.new()
	root.add_child(audio)
	for effect in AUDIO_EFFECTS:
		var action: String = effect["action"]
		var stream: AudioStream = audio.get_stream(action)
		run_test("Audio %s: file exists" % action, stream != null)
		if stream == null:
			continue
		var length: float = audio.get_length(action)
		run_test("Audio %s: length %.2f in [%.2f, %.2f]" % [
			action, length, effect["min_length"], effect["max_length"]],
			length >= effect["min_length"] and length <= effect["max_length"])
		run_test("Audio %s: bus %s" % [action, effect["bus"]],
			audio.get_bus(action) == effect["bus"])
		var player: AudioStreamPlayer = audio.play(action)
		run_test("Audio %s: plays on %s" % [action, effect["bus"]],
			player != null and player.stream == stream and player.bus == effect["bus"])
	audio.queue_free()


# --- 9. micro-interactions survol / pression --------------------------------

func test_micro_interactions() -> void:
	var card: Control = load(CARD_SCENE).instantiate()
	root.add_child(card)
	card.set_card(10)
	card._on_mouse_entered()
	for i in 10:
		card._process(STEP)
	run_test("Hover: scale up", card.get_scale().x > 1.0, "%.3f" % card.get_scale().x)
	run_test("Hover: glow on", card.get_glow() > 0.5, "%.2f" % card.get_glow())
	run_test("Hover: glow shader wired",
		card.get_glow_material() != null and card.get_glow_material().shader != null)
	card._on_mouse_exited()
	for i in 10:
		card._process(STEP)
	run_test("Hover exit: back to normal", absf(card.get_scale().x - 1.0) < 0.05,
		"%.3f" % card.get_scale().x)
	run_test("Hover exit: glow off", card.get_glow() < 0.05, "%.2f" % card.get_glow())
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	card._on_gui_input(press)
	run_test("Press: scale down", card.get_scale().x < 1.0, "%.3f" % card.get_scale().x)
	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	release.pressed = false
	card._on_gui_input(release)
	for i in 10:
		card._process(STEP)
	run_test("Release: scale back up", card.get_scale().x > 0.99, "%.3f" % card.get_scale().x)
	card.queue_free()


# --- 10. focus et fantôme de glisser ---------------------------------------

func test_focus_and_drag() -> void:
	var card: Control = load(CARD_SCENE).instantiate()
	root.add_child(card)
	card.set_card(10)
	card.grab_focus()
	card._on_focus_entered()
	for i in 10:
		card._process(STEP)
	run_test("Focus: visible glow", card.get_glow() > 0.5, "%.2f" % card.get_glow())
	card._on_focus_exited()
	for i in 10:
		card._process(STEP)
	run_test("Focus exit: glow off", card.get_glow() < 0.05)
	card._on_drag_start(Vector2(100, 100))
	run_test("Drag: ghost created", card.has_ghost())
	run_test("Drag: ghost offset zero", card.get_ghost_offset() == Vector2.ZERO)
	var before: Vector2 = card.get_ghost_position()
	card.drag_to(Vector2(300, 200))
	run_test("Drag: ghost follows", card.get_ghost_position() != before)
	card._on_drag_end()
	run_test("Drag end: ghost removed", not card.has_ghost())
	card.queue_free()


# --- 11. annulation propre --------------------------------------------------

func test_animation_cancellation() -> void:
	var card: Control = load(CARD_SCENE).instantiate()
	root.add_child(card)
	card.set_card(5)
	card.position = Vector2(100, 100)
	card.flip_to_face_up()
	for i in 5:
		card._process(STEP)
	run_test("Cancel: flip running", card.get_active_tween_count() == 1)
	card.play_to_position(Vector2(500, 500))
	run_test("Cancel: only travel remains", card.get_active_tween_count() == 1)
	for i in 40:
		card._process(STEP)
	run_test("Cancel: new target reached",
		card.position.distance_to(Vector2(500, 500)) < 1.0)
	run_test("Cancel: no leaked animation", card.get_active_tween_count() == 0)
	run_test("Cancel: flip settled face up",
		card.is_face_up() and absf(card.get_rotation_y() - PI) < 0.001)
	run_test("Cancel: scale restored", absf(card.get_scale().x - 1.0) < 0.05,
		"%.3f" % card.get_scale().x)
	card.queue_free()


# --- 12. mouvement réduit (cohérence avec la mission 0015) ------------------

func test_reduced_motion() -> void:
	var card: Control = load(CARD_SCENE).instantiate()
	root.add_child(card)
	card.set_card(11)
	ProjectSettings.set_setting("accessibility/reduced_motion", true)
	card.flip_to_face_up()
	card._process(STEP)
	run_test("Reduced motion: flip instant",
		card.is_face_up() and absf(card.get_rotation_y() - PI) < 0.001)
	card.play_to_position(Vector2(400, 300))
	card._process(STEP)
	run_test("Reduced motion: travel instant",
		card.position.distance_to(Vector2(400, 300)) < 1.0)
	ProjectSettings.set_setting("accessibility/reduced_motion", false)
	card.queue_free()
