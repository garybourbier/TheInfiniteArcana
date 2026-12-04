# Mission 0012 — Tests de régression visuelle (cartes)
PREUVE: test -f tests/visual_regression_test.gd && godot --headless --path . --script res://tests/visual_regression_test.gd
MÉTHODE: docs/missions-agents/freebuff/0000-methode.md
DUREE: 1.0
TYPE: test

## Objectif
Valider le rendu visuel des 78 cartes de tarot (sprites, tailles, positions) via comparaison d'images de référence headless.

## Contenu du fichier `tests/visual_regression_test.gd`

```gdscript
extends SceneTree

var passed = 0
var failed = 0
var reference_dir = "tests/references/cards/"
var output_dir = "tests/output/cards/"

func _init():
    pass

func run_test(name: String, condition: bool, msg: String = "") -> void:
    if condition:
        print("[PASS] %s" % name)
        passed += 1
    else:
        printerr("[FAIL] %s%s" % [name, " - " + msg if msg else ""])
        failed += 1

func compare_images(img1: Image, img2: Image, threshold: float = 0.01) -> bool:
    if img1.get_size() != img2.get_size():
        return false
    var diff_pixels = 0
    var total = img1.get_width() * img1.get_height()
    for x in range(img1.get_width()):
        for y in range(img1.get_height()):
            var c1 = img1.get_pixel(x, y)
            var c2 = img2.get_pixel(x, y)
            var diff = abs(c1.r - c2.r) + abs(c1.g - c2.g) + abs(c1.b - c2.b) + abs(c1.a - c2.a)
            if diff > 0.01:
                diff_pixels += 1
    return (diff_pixels / total) < threshold

func test_all_card_sprites_exist() -> void:
    var deck = TarotDeck.new()
    var missing = []
    for i in 78:
        var tex = deck.get_card_texture(i)
        if not tex:
            missing.append(i)
    run_test("All 78 card sprites loaded", missing.is_empty(), "Missing: %s" % missing)

func test_card_dimensions() -> void:
    var deck = TarotDeck.new()
    for i in 78:
        var tex = deck.get_card_texture(i)
        if tex:
            var img = tex.get_image()
            # Cartes standard : 200x300 ou ratio 2:3
            run_test("Card %d dimensions" % i, img.get_width() > 0 and img.get_height() > 0)
            var ratio = float(img.get_width()) / float(img.get_height())
            run_test("Card %d ratio 2:3" % i, abs(ratio - 0.666) < 0.05)

func test_card_back_consistency() -> void:
    var deck = TarotDeck.new()
    var back_tex = deck.get_card_back_texture()
    run_test("Card back texture exists", back_tex != null)
    if back_tex:
        var img = back_tex.get_image()
        run_test("Card back non-empty", img.get_width() > 0 and img.get_height() > 0)

func test_sprite_atlas_layout() -> void:
    # Si atlas utilisé, vérifier les régions
    var deck = TarotDeck.new()
    if deck.uses_atlas():
        var atlas = deck.get_atlas_texture()
        run_test("Atlas texture loaded", atlas != null)
        if atlas:
            var regions = deck.get_atlas_regions()
            run_test("Atlas has 78 regions", regions.size() == 78)
            for i in 78:
                var r = regions[i]
                run_test("Region %d valid" % i, r.size.x > 0 and r.size.y > 0)

func test_render_card_scene() -> void:
    # Rendre une scène de carte et comparer à référence
    var card_scene = preload("res://scenes/ui/card.tscn")
    var instance = card_scene.instantiate()
    root.add_child(instance)
    
    var deck = TarotDeck.new()
    for i in 0..5:  # Test échantillon : 6 cartes (0-5)
        instance.set_card(i)
        # Forcer le rendu
        instance.get_viewport().render_target_update_mode = Viewport.RENDER_TARGET_UPDATE_MODE_ONCE
        instance.get_viewport().render_target_v_flip = true
        
        # Capturer
        var img = instance.get_viewport().get_texture().get_image()
        var ref_path = "%s/card_%02d.png" % [reference_dir, i]
        var ref_img = Image.load_from_file(ref_path) if FileAccess.file_exists(ref_path) else null
        
        if ref_img:
            var match = compare_images(img, ref_img)
            run_test("Visual match card %02d" % i, match)
        else:
            # Première exécution : sauvegarder comme référence
            DirAccess.make_dir_recursive_absolute(reference_dir)
            img.save_png("%s/card_%02d.png" % [reference_dir, i])
            print("Reference saved: card_%02d.png" % i)
            run_test("Reference created card %02d" % i, true)
    
    instance.queue_free()

func test_card_animation_frames() -> void:
    # Vérifier les frames d'animation (pioche, retour, etc.)
    var anim_player = preload("res://scenes/ui/card_animation.tscn").instantiate()
    root.add_child(anim_player)
    
    var anims = ["draw", "flip", "discard", "play"]
    for anim in anims:
        if anim_player.has_animation(anim):
            var frames = anim_player.get_animation(anim).get_length()
            run_test("Animation %s has frames" % anim, frames > 0)
        else:
            run_test("Animation %s exists" % anim, false, "missing")
    
    anim_player.queue_free()

func test_ui_scaling() -> void:
    # Test à différentes résolutions
    for res in [Vector2(1920, 1080), Vector2(1280, 720), Vector2(800, 600)]:
        OS.window_size = Vector2i(res.x, res.y)
        var card_scene = preload("res://scenes/ui/card.tscn").instantiate()
        root.add_child(card_scene)
        card_scene.set_card(0)
        
        var scale = card_scene.get_scale()
        run_test("UI scales at %dx%d" % [res.x, res.y], scale.x > 0 and scale.y > 0)
        card_scene.queue_free()

func _initialize() -> void:
    print("=== Visual Regression Tests ===")
    test_all_card_sprites_exist()
    test_card_dimensions()
    test_card_back_consistency()
    test_sprite_atlas_layout()
    test_render_card_scene()
    test_card_animation_frames()
    test_ui_scaling()
    print("=== Results: %d passed, %d failed ===" % [passed, failed])
    quit(failed)

func _main() -> void:
    _initialize()
```

## Fichiers de référence
Créer le dossier `tests/references/cards/` avec 78 PNG de référence (générés à la première exécution).

## Validation
- Script headless sans erreur
- 78 sprites chargés + dimensions cohérentes
- Rendu carte.tscn compare aux références (tolérance 1%)
- Animations UI présentes
- Test multi-résolution