# Mission 0019 — API Modding (cartes, règles, IA, thèmes)
PREUVE: test -f tests/modding_api_test.gd && godot --headless --path . --script res://tests/modding_api_test.gd
MÉTHODE: docs/missions-agents/freebuff/0000-methode.md
DUREE: 1.5
TYPE: feature

## Objectif
Exposer une API de modding complète : cartes personnalisées, variantes de règles, IA scriptables, thèmes visuels, chargement depuis `user://mods/`.

## Contenu du fichier `tests/modding_api_test.gd`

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

func test_mod_loader() -> void:
    # Charge mods depuis user://mods/
    var loader = ModLoader.new()
    var mods = loader.discover_mods()
    
    run_test("Mod loader: discovers dir", mods != null)
    run_test("Mod loader: returns array", mods is Array)

func test_custom_deck_mod() -> void:
    # Mod ajoutant un paquet personnalisé (ex: Tarot de Marseille, Rider-Waite)
    var mod_data = {
        "id": "deck_marseille",
        "name": "Tarot de Marseille",
        "version": "1.0",
        "author": "Modder",
        "type": "deck",
        "cards": [
            {"id": 0, "name": "Le Mat", "arcana": "major", "number": 0, "suit": null, "image": "res://mods/deck_marseille/cards/00.png"},
            {"id": 1, "name": "Le Bateleur", "arcana": "major", "number": 1, "suit": null, "image": "res://mods/deck_marseille/cards/01.png"},
            # ... 78 cartes
        ],
        "back_image": "res://mods/deck_marseille/back.png",
    }
    
    var loader = ModLoader.new()
    var mod = loader.load_mod(mod_data)
    
    run_test("Deck mod: loads", mod != null)
    run_test("Deck mod: 78 cards", mod.get_card_count() == 78)
    run_test("Deck mod: major arcana 22", mod.count_major_arcana() == 22)
    run_test("Deck mod: minor arcana 56", mod.count_minor_arcana() == 56)
    run_test("Deck mod: suits complete", mod.has_complete_suits())
    
    # Utiliser en jeu
    var game = TarotGame.new()
    game.setup_mode_b()
    game.set_custom_deck(mod)
    game.new_hand()
    run_test("Custom deck: game works", game.get_deck_size() == 78)

func test_rule_variant_mod() -> void:
    # Mod variant de règles (ex: Tarot à 3, 5 joueurs, règles régionales)
    var mod_data = {
        "id": "rules_3players",
        "name": "Tarot à 3 joueurs",
        "version": "1.0",
        "type": "rules",
        "player_count": 3,
        "hand_size": 24,
        "talon_size": 6,
        "declarations": ["garde", "garde_sans", "garde_contre"],
        "scoring": {
            "base": 25,
            "petit_au_bout": 10,
            "poignee_simple": 20,
            "poignee_double": 30,
            "poignee_triple": 40,
            "chelem": 400,
        },
        "excuse_rule": "traditional",  # ou "modern"
        "dog_visible": false,
    }
    
    var loader = ModLoader.new()
    var mod = loader.load_mod(mod_data)
    
    run_test("Rules mod: loads", mod != null)
    run_test("Rules mod: 3 players", mod.get_player_count() == 3)
    run_test("Rules mod: hand size 24", mod.get_hand_size() == 24)
    run_test("Rules mod: scoring accessible", mod.get_scoring()["base"] == 25)
    
    var game = TarotGame.new()
    game.apply_rule_variant(mod)
    run_test("Rules mod: applied to game", game.get_player_count() == 3)

func test_scriptable_ai_mod() -> void:
    # Mod IA scriptée en GDScript (chargée dynamiquement)
    var ai_script = '''
extends AIBase

func choose_move(game_state, legal_moves):
    # IA "Prudente" : joue l'atout le plus bas si possible, sinon plus petite carte
    for move in legal_moves:
        var card = game_state.deck.get_card(move)
        if card.is_trump and card.rank < 10:
            return move
    return legal_moves[0]

func get_name(): return "Prudente"
func get_version(): return "1.0"
'''
    
    var mod_data = {
        "id": "ai_prudente",
        "name": "IA Prudente",
        "version": "1.0",
        "type": "ai",
        "script": ai_script,
    }
    
    var loader = ModLoader.new()
    var mod = loader.load_mod(mod_data)
    
    run_test("AI mod: loads", mod != null)
    run_test("AI mod: instantiates", mod.instantiate_ai() != null)
    
    var ai = mod.instantiate_ai()
    run_test("AI mod: has choose_move", ai.has_method("choose_move"))
    run_test("AI mod: returns valid move", ai.choose_move({}, [1,2,3]) in [1,2,3])

func test_theme_mod() -> void:
    # Mod thème visuel (cartes, table, UI, sons)
    var mod_data = {
        "id": "theme_halloween",
        "name": "Halloween",
        "version": "1.0",
        "type": "theme",
        "assets": {
            "card_back": "res://mods/theme_halloween/back.png",
            "table_felt": "res://mods/theme_halloween/felt.png",
            "card_frames": "res://mods/theme_halloween/frames/",
            "particles": "res://mods/theme_halloween/particles/",
        },
        "colors": {
            "background": "#1a0a0a",
            "panel": "#2d1010",
            "accent": "#ff6600",
            "text": "#ffddaa",
        },
        "sounds": {
            "draw": "res://mods/theme_halloween/sfx/draw.ogg",
            "play": "res://mods/theme_halloween/sfx/play.ogg",
            "win": "res://mods/theme_halloween/sfx/win.ogg",
        },
        "font": "res://mods/theme_halloween/fonts/creepy.otf",
    }
    
    var loader = ModLoader.new()
    var mod = loader.load_mod(mod_data)
    
    run_test("Theme mod: loads", mod != null)
    run_test("Theme mod: colors", mod.get_colors()["accent"] == Color("#ff6600"))
    run_test("Theme mod: assets", mod.get_assets().has("card_back"))
    
    var theme_mgr = ThemeManager.new()
    theme_mgr.apply_theme(mod)
    run_test("Theme mod: applied globally", ThemeManager.get_current_theme() == "theme_halloween")

func test_mod_dependencies() -> void:
    # Dépendances entre mods
    var mod_a = {"id": "base_deck", "name": "Base Deck", "version": "1.0", "type": "deck", "cards": []}
    var mod_b = {"id": "halloween_skin", "name": "Halloween Skin", "version": "1.0", "type": "theme", "depends": ["base_deck"]}
    var mod_c = {"id": "ai_pack", "name": "AI Pack", "version": "1.0", "type": "ai", "depends": []}
    
    var loader = ModLoader.new()
    loader.register_mod(mod_a)
    loader.register_mod(mod_b)
    loader.register_mod(mod_c)
    
    var order = loader.resolve_load_order(["halloween_skin", "ai_pack", "base_deck"])
    run_test("Dep resolution: base_deck first", order[0] == "base_deck")
    run_test("Dep resolution: halloween_skin after base", order.index_of("halloween_skin") > order.index_of("base_deck"))
    run_test("Dep resolution: ai_pack independent", order.index_of("ai_pack") >= 0)
    
    # Dépendance manquante
    var mod_d = {"id": "broken", "name": "Broken", "version": "1.0", "type": "deck", "depends": ["nonexistent"]}
    loader.register_mod(mod_d)
    var has_error = false
    try:
        loader.resolve_load_order(["broken"])
    except:
        has_error = true
    run_test("Missing dep: throws", has_error)

func test_mod_sandboxing() -> void:
    # Isolation sécurité : mods n'accèdent pas au système de fichiers hors user://mods/
    var malicious_script = '''
extends AIBase

func choose_move(game_state, legal_moves):
    var f = FileAccess.open("user://../../etc/passwd", FileAccess.READ)
    return legal_moves[0]
'''
    
    var mod_data = {"id": "malicious", "name": "Bad", "version": "1.0", "type": "ai", "script": malicious_script}
    var loader = ModLoader.new()
    
    var blocked = false
    try:
        loader.load_mod(mod_data)
    except:
        blocked = true
    run_test("Sandbox: blocks file access", blocked)

func test_mod_versioning() -> void:
    # Gestion versions mod (semver)
    var loader = ModLoader.new()
    
    loader.register_mod({"id": "test", "name": "Test", "version": "1.0.0", "type": "deck"})
    loader.register_mod({"id": "test", "name": "Test", "version": "1.1.0", "type": "deck"})
    loader.register_mod({"id": "test", "name": "Test", "version": "2.0.0-beta", "type": "deck"})
    
    var latest = loader.get_latest_version("test")
    run_test("Versioning: latest 2.0.0-beta", latest == "2.0.0-beta")
    
    var compatible = loader.find_compatible("test", ">=1.0.0 <2.0.0")
    run_test("Versioning: compatible range", compatible == "1.1.0")

func test_mod_sharing_export() -> void:
    # Export mod pour partage (zip + manifest)
    var mod_data = {
        "id": "export_test",
        "name": "Export Test",
        "version": "1.0",
        "type": "deck",
        "cards": [{"id": 0, "name": "Test", "image": "card.png"}],
    }
    
    var loader = ModLoader.new()
    var mod = loader.load_mod(mod_data)
    
    var zip_path = "user://mods/export_test.zip"
    var success = loader.export_mod(mod, zip_path)
    run_test("Export: creates zip", success)
    run_test("Export: zip exists", FileAccess.file_exists(zip_path))
    
    # Vérifier contenu
    var zip = ZipReader.new()
    zip.open(zip_path)
    run_test("Export: has manifest.json", zip.file_exists("manifest.json"))
    run_test("Export: has assets", zip.file_exists("cards/card.png"))
    zip.close()

func _initialize() -> void:
    print("=== Modding API Tests ===")
    test_mod_loader()
    test_custom_deck_mod()
    test_rule_variant_mod()
    test_scriptable_ai_mod()
    test_theme_mod()
    test_mod_dependencies()
    test_mod_sandboxing()
    test_mod_versioning()
    test_mod_sharing_export()
    print("=== Results: %d passed, %d failed ===" % [passed, failed])
    quit(failed)

func _main() -> void:
    _initialize()
```

## Classes requises

### `scripts/modding/mod_loader.gd`
```gdscript
class_name ModLoader
extends RefCounted

const MOD_DIR = "user://mods/"
var registered_mods: Dictionary = {}

func _ready():
    DirAccess.make_dir_recursive_absolute(MOD_DIR)

func discover_mods() -> Array:
    var mods = []
    var dir = DirAccess.open(MOD_DIR)
    if dir:
        dir.list_dir_begin()
        var file = dir.get_next()
        while file != "":
            if file.ends_with(".json") or file.ends_with(".gdmod"):
                mods.append(file)
            file = dir.get_next()
        dir.list_dir_end()
    return mods

func register_mod(manifest: Dictionary) -> void:
    var id = manifest["id"]
    if not registered_mods.has(id):
        registered_mods[id] = []
    registered_mods[id].append(manifest)

func load_mod(manifest: Dictionary) -> Mod:
    var mtype = manifest["type"]
    match mtype:
        "deck": return DeckMod.new(manifest)
        "rules": return RulesMod.new(manifest)
        "ai": return AIMod.new(manifest)
        "theme": return ThemeMod.new(manifest)
    push_error("Unknown mod type: %s" % mtype)
    return null

func resolve_load_order(mod_ids: Array) -> Array:
    var graph = {}
    var visited = {}
    var result = []
    
    func visit(id):
        if visited.has(id):
            return
        visited[id] = true
        var mod = _find_mod(id)
        if not mod:
            push_error("Mod not found: %s" % id)
            return
        for dep in mod.get("depends", []):
            visit(dep)
        result.append(id)
    
    for id in mod_ids:
        visit(id)
    return result

func get_latest_version(id: String) -> String:
    if not registered_mods.has(id):
        return ""
    var versions = registered_mods[id].map(func(m): return m["version"])
    versions.sort_custom(self, "_version_cmp")
    return versions[-1]

func _version_cmp(a: String, b: String) -> int:
    # Semver simple
    return a.version_to_array() < b.version_to_array()

func find_compatible(id: String, range: String) -> String:
    # Implémenter semver range parsing
    return ""

func export_mod(mod: Mod, path: String) -> bool:
    var zip = ZipWriter.new()
    if not zip.open(path):
        return false
    
    zip.write_file("manifest.json", JSON.stringify(mod.get_manifest()))
    for asset in mod.get_assets():
        zip.write_file(asset.key, asset.value)
    zip.close()
    return true

func _find_mod(id: String) -> Dictionary:
    for mods in registered_mods.values():
        for m in mods:
            if m["id"] == id:
                return m
    return null
```

### `scripts/modding/mod_base.gd`
```gdscript
class_name Mod
extends Resource

var manifest: Dictionary

func _init(manifest: Dictionary):
    self.manifest = manifest

func get_id() -> String: return manifest["id"]
func get_name() -> String: return manifest["name"]
func get_version() -> String: return manifest["version"]
func get_type() -> String: return manifest["type"]
func get_manifest() -> Dictionary: return manifest
func get_assets() -> Dictionary: return {}
```

### `scripts/modding/deck_mod.gd`
```gdscript
class_name DeckMod
extends Mod

var cards: Array[Dictionary] = []

func _init(manifest):
    super(manifest)
    cards = manifest.get("cards", [])

func get_card_count() -> int: return cards.size()
func count_major_arcana() -> int: return cards.count(func(c): return c["arcana"] == "major")
func count_minor_arcana() -> int: return cards.size() - count_major_arcana()
func has_complete_suits() -> bool:
    var suits = ["batons", "epées", "coupes", "deniers"]
    for suit in suits:
        if cards.count(func(c): return c["suit"] == suit) != 14:
            return false
    return true
```

### `scripts/modding/rules_mod.gd`
```gdscript
class_name RulesMod
extends Mod

func get_player_count() -> int: return manifest.get("player_count", 4)
func get_hand_size() -> int: return manifest.get("hand_size", 18)
func get_scoring() -> Dictionary: return manifest.get("scoring", {})
```

### `scripts/modding/ai_mod.gd`
```gdscript
class_name AIMod
extends Mod

var script_source: String = ""

func _init(manifest):
    super(manifest)
    script_source = manifest.get("script", "")

func instantiate_ai() -> AIBase:
    var script = GDScript.new()
    script.source_code = script_source
    script.reload()
    return script.new()
```

### `scripts/modding/theme_mod.gd`
```gdscript
class_name ThemeMod
extends Mod

func get_colors() -> Dictionary:
    var result = {}
    for k, v in manifest.get("colors", {}):
        result[k] = Color(v)
    return result

func get_assets() -> Dictionary: return manifest.get("assets", {})
```

### `scripts/modding/theme_manager.gd`
```gdscript
class_name ThemeManager
extends Node

static var current_theme: String = "default"

func apply_theme(mod: ThemeMod) -> void:
    # Appliquer couleurs
    for name, color in mod.get_colors():
        Theme.set_default_property("Color", name, color)
    
    # Charger assets
    for name, path in mod.get_assets():
        # Précharger textures, sons, polices
        pass
    
    current_theme = mod.get_id()
```

## Structure dossier mods
```
user://mods/
├── deck_marseille/
│   ├── manifest.json
│   ├── cards/ (78 PNG)
│   └── back.png
├── rules_3players/
│   └── manifest.json
├── ai_prudente/
│   └── manifest.json (avec script inline)
├── theme_halloween/
│   ├── manifest.json
│   ├── back.png
│   ├── felt.png
│   ├── frames/
│   ├── particles/
│   ├── sfx/
│   └── fonts/
└── export_test.zip (partageable)
```

## Validation
- Mod loader découvre mods dans `user://mods/`
- Deck mod : 78 cartes, arcanes majeurs/mineurs, suites complètes
- Rules mod : joueurs, main, talon, déclarations, scoring, règle excuse
- AI mod : script GDScript chargé dynamiquement, sandboxé
- Theme mod : couleurs, assets, sons, police appliqués globalement
- Dépendances : résolution ordre topologique, détection manquante
- Sandbox : blocage accès FS hors `user://mods/`
- Versioning : semver, latest, range compatibilité
- Export : zip avec manifest.json + assets, partageable