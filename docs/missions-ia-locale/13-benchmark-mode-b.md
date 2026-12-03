# Mission 13 — Simulateur équilibrage Mode B (seeds fixes)
DUREE: 0.9
PREUVE: scripts/ia-modal.sh proof benchmark

## Objectif
Benchmark reproductible Mode B pour comparer IA et valider l'équilibrage.

## Spécifications

### Script `scripts/tools/run_benchmark.gd`
```gdscript
@tool
extends SceneTree

# Usage: godot --headless --script res://scripts/tools/run_benchmark.gd -- 200 20261203
func _init(argv: Array[String] = []):
    var count = argv[0].to_int() if argv.size() > 0 else 100
    var base_seed = argv[1].to_int() if argv.size() > 1 else 20261203
    
    var modes = ["B"]  # Focus Mode B
    var difficulties = ["easy", "normal", "hard"]
    
    var results: Array[Dictionary] = []
    
    for mode in modes:
        for diff in difficulties:
            for i in range(count):
                var seed = base_seed + i
                var game = TarotGame.new()
                game.setup_mode_b(seed, diff, diff)  # IA vs IA
                game.play_full_game()
                
                results.append({
                    "mode": mode,
                    "seed": seed,
                    "difficulty_p1": diff,
                    "difficulty_p2": diff,
                    "player_points": game.player_score,
                    "ai_points": game.ai_score,
                    "tricks": game.trick_count,
                    "player_bouts": game.player_bouts.size(),
                    "ai_bouts": game.ai_bouts.size(),
                    "duration_ms": game.duration_ms,
                    "winner": "player" if game.player_score > game.ai_score else ("ai" if game.ai_score > game.player_score else "tie")
                })
    
    # Export CSV
    var csv = "mode,seed,diff_p1,diff_p2,player_points,ai_points,tricks,player_bouts,ai_bouts,duration_ms,winner\n"
    for r in results:
        csv += "%s,%d,%s,%s,%.1f,%.1f,%d,%d,%d,%d,%s\n" % [
            r.mode, r.seed, r.difficulty_p1, r.difficulty_p2,
            r.player_points, r.ai_points, r.tricks,
            r.player_bouts, r.ai_bouts, r.duration_ms, r.winner
        ]
    
    var file = FileAccess.open("user://benchmark_modeB_%d_%d.csv" % [base_seed, count], FileAccess.WRITE)
    file.store_string(csv)
    file.close()
    
    print("Benchmark terminé: %d parties" % results.size())
    quit()
```

### Comparaisons clés
- **IA difficile vs normale** (Mode B) : winrate, écart points, bouts
- **IA normale vs facile** : progression attendue
- **Déterminisme** : même seed = même résultat (test régression)

### Sortie
- CSV : `benchmark_modeB_<seed>_<count>.csv`
- Résumé console : winrates, moyennes, écarts-types

## Fichiers à modifier
- `scripts/tools/run_benchmark.gd` : refonte complète pour Mode B
- `scripts/core/tarot_game.gd` : méthode `play_full_game()` sans UI
- `scripts/core/tarot_rules.gd` : exposer IA difficile Mode B

## Validation
```bash
scripts/ia-modal.sh benchmark 200 20261203
```
- CSV généré avec 600 lignes (3 diff × 200)
- Winrate IA difficile > 60% vs normale
- Même seed = même résultat (vérifier 2 runs)