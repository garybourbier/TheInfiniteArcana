# Mission 16 — Tests régression + validation finale
DUREE: 0.6
PREUVE: scripts/ia-modal.sh test

## Objectif
Tous tests passent, nouvelles règles Mode B couvertes, validation manuelle.

## Nouveaux tests à ajouter

### `tests/proofs/test_mode_b_rules.gd`
```gdscript
@tool
extends SceneTree

func _init():
    # Test 1: Excuse dispense fourniture/coupe
    var game = TarotGame.new()
    game.setup_mode_b(12345, "normal", "normal")
    # Forcer situation : IA mène couleur, joueur a Excuse + couleur
    # Vérifier : Excuse dans legal_indices
    
    # Test 2: Gagnant pioche en premier
    var trick = game.play_trick(player_card, ai_card)
    assert game.talon_draw_order[0] == trick.winner
    
    # Test 3: Alternance premier joueur
    game2 = TarotGame.new()
    game2.setup_mode_b(12345, "normal", "normal")
    assert game2.current_player == "player"
    
    game3 = TarotGame.new()
    game3.setup_mode_b(12346, "normal", "normal")
    assert game3.current_player == "ai"
    
    # Test 4: Déterminisme seed
    game_a = TarotGame.new()
    game_a.setup_mode_b(99999, "hard", "hard")
    game_a.play_full_game()
    var score_a = game_a.player_score
    
    game_b = TarotGame.new()
    game_b.setup_mode_b(99999, "hard", "hard")
    game_b.play_full_game()
    var score_b = game_b.player_score
    
    assert score_a == score_b
    
    print("Tous tests Mode B passent")
    quit()
```

### Tests existants à vérifier
- `test_seeded_deals.gd` : graines reproductibles
- `test_ai_difficulty.gd` : 3 niveaux fonctionnels
- `test_hand_sort.gd` : tri main
- `test_trick_log.gd` : journal plis
- `test_benchmark.gd` : simulateur
- `test_rules_help.gd` : aide règles

## Validation manuelle (OBLIGATOIRE)
Jouer **10 parties Mode B** et noter :
- [ ] Excuse jouable n'importe quand, dispense bien
- [ ] Gagnant pioche en premier (visible dans animation)
- [ ] Alternance premier joueur (donne 1=joueur, 2=IA...)
- [ ] Talon se vide à 39 plis
- [ ] Score final = points plis + bouts + Excuse
- [ ] IA difficile > IA normale (ressenti)
- [ ] Pas de bug UI, animations fluides
- [ ] Export JSON + Replay fonctionnels

## Fichiers à modifier
- `tests/proofs/test_mode_b_rules.gd` (nouveau)
- `tests/` : vérifier tous tests existants passent

## Commande finale
```bash
scripts/ia-modal.sh test
# Tous tests doivent passer (exit code 0)
```