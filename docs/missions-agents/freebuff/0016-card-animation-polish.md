# Mission 0016 — Polish animations cartes (juice, feedback, feel)
PREUVE: test -f tests/animation_polish_test.gd && godot --headless --path . --script res://tests/animation_polish_test.gd
MÉTHODE: docs/missions-agents/freebuff/0000-methode.md
DUREE: 1.0
TYPE: polish

## Objectif
Valider et améliorer le "game feel" des animations de cartes : easing, timing, particules, son, screenshake, micro-interactions.

## Contenu du fichier `tests/animation_polish_test.gd`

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

func test_draw_animation_easing() -> void:
    # Pioche : ease-out back / elastic pour le "pop"
    var anim = preload("res://scenes/ui/draw_animation.tscn").instantiate()
    root.add_child(anim)
    
    var tween = anim.get_draw_tween()
    run_test("Draw tween exists", tween != null)
    
    if tween:
        var props = tween.get_loops()  # Vérifier propriétés
        # Au minimum : position, scale, rotation
        run_test("Draw anim: has position track", anim.has_track("position"))
        run_test("Draw anim: has scale track", anim.has_track("scale"))
        run_test("Draw anim: ease-out back/elastic", anim.get_ease_type() in [EASE_OUT_BACK, EASE_OUT_ELASTIC])
    
    anim.queue_free()

func test_play_card_arc() -> void:
    # Jouer carte : arc parabolique vers zone de pli
    var hand = preload("res://scenes/ui/hand.tscn").instantiate()
    root.add_child(hand)
    hand.setup_test_hand([0, 1, 2, 3, 4])
    
    var card = hand.get_card(0)
    var start_pos = card.global_position
    var target_pos = Vector2(960, 540)  # Centre écran
    
    hand.play_card(0, target_pos)
    
    # Attendre fin animation (headless : simuler)
    for _ in 30:
        hand._process(1/60)
    
    var end_pos = card.global_position
    run_test("Card reached target", (end_pos - target_pos).length() < 5)
    run_test("Card arc: max height > start", card.get_max_height_during_anim() > start_pos.y - 100)
    
    hand.queue_free()

func test_flip_animation() -> void:
    # Retourner carte : rotation Y 0→180° avec scale X flip
    var card = preload("res://scenes/ui/card.tscn").instantiate()
    root.add_child(card)
    card.set_card(23)
    card.show_face_down()
    
    card.flip_to_face_up()
    
    # Simuler frames
    for _ in 20:
        card._process(1/60)
    
    run_test("Flip: rotation Y ~180", abs(card.get_rotation_y() - PI) < 0.1)
    run_test("Flip: scale X positive", card.get_scale().x > 0)
    run_test("Flip: duration 0.3-0.5s", card.get_flip_duration() >= 0.3 and card.get_flip_duration() <= 0.5)
    
    card.queue_free()

func test_trick_collection_animation() -> void:
    # Ramassage pli : cartes convergent vers gagnant avec stagger
    var trick_ui = preload("res://scenes/ui/trick.tscn").instantiate()
    root.add_child(trick_ui)
    
    var cards = [0, 15, 30, 45]
    var positions = [Vector2(800, 400), Vector2(1120, 400), Vector2(960, 250), Vector2(960, 550)]
    trick_ui.set_trick_cards(cards, positions)
    
    trick_ui.collect_trick(winner_pos=Vector2(200, 800))  # Position joueur bas
    
    for _ in 40:
        trick_ui._process(1/60)
    
    run_test("Trick collect: all cards moved", trick_ui.are_all_cards_collected())
    run_test("Trick collect: stagger timing", trick_ui.get_stagger_delay() > 0)
    run_test("Trick collect: easing", trick_ui.get_collect_ease() == EASE_IN_QUART)
    
    trick_ui.queue_free()

func test_particle_effects() -> void:
    # Particules : étincelles gain pli, poussière pioche, éclat atout
    var effects = [
        {"name": "trick_win", "trigger": "win_trick", "min_particles": 20},
        {"name": "card_draw", "trigger": "draw", "min_particles": 8},
        {"name": "trump_play", "trigger": "play_trump", "min_particles": 15},
        {"name": "excuse_play", "trigger": "play_excuse", "min_particles": 30},
    ]
    
    for fx in effects:
        var particles = preload("res://effects/%s.tscn" % fx["name"]).instantiate()
        root.add_child(particles)
        particles.emitting = true
        
        for _ in 10:
            particles._process(1/60)
        
        run_test("Particles %s: emits" % fx["name"], particles.get_emitted_count() >= fx["min_particles"])
        run_test("Particles %s: lifetime" % fx["name"], particles.get_lifetime() > 0.5)
        run_test("Particles %s: one_shot" % fx["name"], particles.one_shot == true)
        
        particles.queue_free()

func test_screenshake() -> void:
    # Screen shake : événements forts (excuse, petit au bout, chelem)
    var camera = Camera2D.new()
    root.add_child(camera)
    camera.make_current()
    
    var shake_events = [
        {"event": "excuse", "intensity": 8, "duration": 0.4},
        {"event": "petit_bout", "intensity": 6, "duration": 0.3},
        {"event": "chelem", "intensity": 12, "duration": 0.8},
    ]
    
    for evt in shake_events:
        camera.start_shake(evt["intensity"], evt["duration"])
        var initial_offset = camera.get_offset()
        
        for _ in int(evt["duration"] * 60):
            camera._process(1/60)
        
        var max_offset = camera.get_max_shake_offset()
        run_test("Shake %s: intensity" % evt["event"], max_offset >= evt["intensity"] * 0.8)
        run_test("Shake %s: decays" % evt["event"], camera.get_offset().length() < max_offset * 0.1)
    
    camera.queue_free()

func test_audio_feedback() -> void:
    # Sons : pioche, jouer, gagner pli, erreur coup illégal, fin partie
    var audio_tests = [
        {"action": "draw", "bus": "SFX", "length_range": [0.1, 0.5]},
        {"action": "play_card", "bus": "SFX", "length_range": [0.05, 0.3]},
        {"action": "win_trick", "bus": "SFX", "length_range": [0.3, 1.0]},
        {"action": "illegal_move", "bus": "UI", "length_range": [0.1, 0.2]},
        {"action": "game_end_win", "bus": "Music", "length_range": [2.0, 5.0]},
        {"action": "game_end_lose", "bus": "Music", "length_range": [1.0, 3.0]},
    ]
    
    for test in audio_tests:
        var sample = AudioStreamWAV.load("res://assets/sfx/%s.wav" % test["action"])
        run_test("Audio %s: file exists" % test["action"], sample != null)
        if sample:
            run_test("Audio %s: length ok" % test["action"], sample.get_length() >= test["length_range"][0] and sample.get_length() <= test["length_range"][1])
            run_test("Audio %s: bus %s" % [test["action"], test["bus"]], sample.get_bus() == test["bus"])

func test_micro_interactions() -> void:
    # Micro-interactions : hover, press, focus, drag preview
    var card = preload("res://scenes/ui/card.tscn").instantiate()
    root.add_child(card)
    card.set_card(10)
    
    # Hover
    card._on_mouse_entered()
    for _ in 10:
        card._process(1/60)
    run_test("Hover: scale up", card.get_scale().x > 1.0)
    run_test("Hover: glow", card.get_modulate().v > 1.0)
    
    card._on_mouse_exited()
    for _ in 10:
        card._process(1/60)
    run_test("Hover exit: returns to normal", abs(card.get_scale().x - 1.0) < 0.05)
    
    # Press
    card._on_gui_input(InputEventMouseButton.new().set(pressed=true, button_index=MOUSE_BUTTON_LEFT))
    run_test("Press: scale down", card.get_scale().x < 1.0)
    
    # Drag preview (ghost)
    card._on_drag_start(Vector2(100, 100))
    run_test("Drag: ghost created", card.has_ghost())
    run_test("Drag: ghost follows mouse", card.get_ghost_offset() == Vector2(0, 0))
    
    card.queue_free()

func test_animation_cancellation() -> void:
    # Annulation propre : nouvelle action interrompt animation en cours
    var card = preload("res://scenes/ui/card.tscn").instantiate()
    root.add_child(card)
    card.set_card(5)
    
    card.flip_to_face_up()
    for _ in 5:
        card._process(1/60)
    
    # Interrompre par nouvelle action
    card.play_to_position(Vector2(500, 500))
    for _ in 10:
        card._process(1/60)
    
    run_test("Anim cancelled: no jank", card.get_position().distance_to(Vector2(500, 500)) < 50)
    run_test("Anim cancelled: no leaked tweens", card.get_active_tween_count() <= 1)
    
    card.queue_free()

func _initialize() -> void:
    print("=== Card Animation Polish Tests ===")
    test_draw_animation_easing()
    test_play_card_arc()
    test_flip_animation()
    test_trick_collection_animation()
    test_particle_effects()
    test_screenshake()
    test_audio_feedback()
    test_micro_interactions()
    test_animation_cancellation()
    print("=== Results: %d passed, %d failed ===" % [passed, failed])
    quit(failed)

func _main() -> void:
    _initialize()
```

## Assets requis
```
assets/
├── sfx/
│   ├── draw.wav
│   ├── play_card.wav
│   ├── win_trick.wav
│   ├── illegal_move.wav
│   ├── game_end_win.wav
│   └── game_end_lose.wav
├── effects/
│   ├── trick_win.tscn (Particles2D)
│   ├── card_draw.tscn
│   ├── trump_play.tscn
│   └── excuse_play.tscn
└── shaders/
    └── card_glow.gdshader
```

## Scènes UI requises
- `scenes/ui/draw_animation.tscn` : Tween position+scale+rotation, ease-out-back
- `scenes/ui/card.tscn` : flip(), play_to_position(), hover/press/drag handlers
- `scenes/ui/hand.tscn` : play_card(index, target), stagger
- `scenes/ui/trick.tscn` : collect_trick(winner_pos), stagger + ease-in-quart
- `Camera2D` avec `start_shake(intensity, duration)`

## Validation
- Pioche : ease-out-back/elastic, 0.4-0.6s
- Jouer carte : arc parabolique, 0.3-0.5s
- Flip : rotation Y 180°, scale X flip, 0.3-0.5s
- Ramassage pli : convergence stagger 0.05s, ease-in-quart
- Particules : 4 types, one-shot, lifetime > 0.5s
- Screen shake : 3 intensités, decay exponentiel
- Audio : 6 SFX/Music, bus corrects, longueurs adaptées
- Micro-interactions : hover/press/drag/focus fluides
- Annulation animation : sans fuite, sans jank