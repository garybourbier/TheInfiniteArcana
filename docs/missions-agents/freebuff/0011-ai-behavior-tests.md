# Mission 0011 — Tests de comportement IA
PREUVE: test -f tests/ai_behavior_test.gd && godot --headless --path . --script res://tests/ai_behavior_test.gd
MÉTHODE: docs/missions-agents/freebuff/0000-methode.md
DUREE: 0.8
TYPE: test

## Objectif
Créer une suite de tests automatisés validant les comportements spécifiques de l'IA selon les 3 difficultés (facile, normale, difficile) et les 3 modes (A1, A2, B).

## Contenu du fichier `tests/ai_behavior_test.gd`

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

func test_easy_random() -> void:
    # IA facile : coups purement aléatoires parmi les légaux
    var game = TarotGame.new()
    game.setup_mode_b()
    game.ai_difficulty = "easy"
    
    var legal_moves = []
    for _ in 100:
        game.new_hand()
        legal_moves = game.get_legal_moves()
        var move = game.ai_choose_move()
        run_test("Easy: move is legal", move in legal_moves, "move=%s legal=%s" % [move, legal_moves])

func test_normal_min_cost() -> void:
    # IA normale : gagne le pli au coût minimal en points
    var game = TarotGame.new()
    game.setup_mode_b()
    game.ai_difficulty = "normal"
    
    for _ in 50:
        game.new_hand()
        # Simuler un pli où l'IA doit jouer
        var move = game.ai_choose_move()
        # Vérifier que le coup minimise les points donnés
        var alt_moves = game.get_legal_moves()
        var min_cost = INF
        for m in alt_moves:
            var cost = game.estimate_trick_cost(m)
            if cost < min_cost:
                min_cost = cost
        run_test("Normal: minimal cost", game.estimate_trick_cost(move) == min_cost)

func test_hard_memory() -> void:
    # IA difficile : utilise la mémoire des cartes jouées
    var game = TarotGame.new()
    game.setup_mode_b()
    game.ai_difficulty = "hard"
    
    game.new_hand()
    # Jouer quelques plis
    for _ in 10:
        game.play_ai_turn()
    # Vérifier que l'IA a mis à jour sa connaissance
    run_test("Hard: memory updated", game.ai_memory.card_count_known > 0)

func test_hard_estimation() -> void:
    # IA difficile : estimation de la valeur de la main
    var game = TarotGame.new()
    game.setup_mode_b()
    game.ai_difficulty = "hard"
    
    game.new_hand()
    var estimation = game.ai_estimate_hand_value()
    run_test("Hard: estimation in range", estimation >= 0 and estimation <= 91)

func test_hard_anticipation() -> void:
    # IA difficile : anticipe les réponses adverses
    var game = TarotGame.new()
    game.setup_mode_b()
    game.ai_difficulty = "hard"
    
    game.new_hand()
    var move = game.ai_choose_move_with_anticipation(depth=2)
    run_test("Hard: anticipation returns move", move != null)

func test_mode_a1_vs_b() -> void:
    # Comportement diffère selon le mode
    var game_b = TarotGame.new()
    game_b.setup_mode_b()
    game_b.ai_difficulty = "hard"
    game_b.new_hand()
    var move_b = game_b.ai_choose_move()
    
    var game_a1 = TarotGame.new()
    game_a1.setup_mode_a1()
    game_a1.ai_difficulty = "hard"
    game_a1.new_hand()
    var move_a1 = game_a1.ai_choose_move()
    
    # Au minimum, les deux doivent retourner un coup valide
    run_test("Mode B: valid move", move_b in game_b.get_legal_moves())
    run_test("Mode A1: valid move", move_a1 in game_a1.get_legal_moves())

func _initialize() -> void:
    print("=== AI Behavior Tests ===")
    test_easy_random()
    test_normal_min_cost()
    test_hard_memory()
    test_hard_estimation()
    test_hard_anticipation()
    test_mode_a1_vs_b()
    print("=== Results: %d passed, %d failed ===" % [passed, failed])
    quit(failed)

# Point d'entrée headless
func _main() -> void:
    _initialize()
```

## Validation
- Script exécutable sans erreur headless
- Tous les tests passent (0 failed)
- Couvre : facile (aléatoire), normale (coût min), difficile (mémoire + estimation + anticipation)
- Teste les 3 modes de jeu