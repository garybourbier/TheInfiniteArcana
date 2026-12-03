# Mission 11 — UX Pioche visible & satisfaisante
DUREE: 0.8
PREUVE: scripts/ia-modal.sh test

## Objectif
Rendre la pioche Mode B visible, animée et satisfaisante (feedback visuel/sonore).

## Exigences

### Animation pioche (joueur)
1. Carte sort du talon (position talon à l'écran)
2. Trajectoire courbe vers zone main joueur
3. Rotation légère pendant le vol (effet "carte lancée")
4. Durée : ~600ms
5. À l'arrivée : scale 1.1 → 1.0 (pop), bordure highlight jaune 1s

### Animation pioche (IA)
1. Carte sort du talon → vole vers zone main IA (face cachée dos carte)
2. Même durée, pas de highlight (info cachée)
3. Son distinctif plus discret

### Talon visuel
- Sprite talon : pile de cartes (dos visible)
- Compteur numérique au-dessus : "42" → "0"
- Tooltip survol : "Prochaine pioche : [Joueur / IA]"
- Quand talon vide : fond grisé + "Talon épuisé"

### Sons
- `draw_player.ogg` : son papier/cartes + "pop" léger
- `draw_ai.ogg` : son plus feutré
- `talon_empty.ogg` : son final distinctif

### Intégration dans `game_controller.gd`
```gdscript
func _on_trick_ended(winner_is_player: bool):
    # Ordre : gagnant pioche en premier
    if winner_is_player:
        await animate_draw(player_hand, true)
        await animate_draw(ai_hand, false)
    else:
        await animate_draw(ai_hand, false)
        await animate_draw(player_hand, true)
```

## Fichiers à créer/modifier
- `scripts/ui/draw_animation.gd` (nouveau) : Tween animation + son
- `scenes/main.tscn` : ajouter nœuds talon, zones main, sons
- `scripts/ui/` : sons `.ogg` (générés ou placeholders)
- `game_controller.gd` : appeler animations après chaque pli

## Validation
- Lancer partie Mode B
- Vérifier : animation fluide 60fps, sons joués, compteur talon décrémente 2/pli
- Talon vide → message + son final
- Pas de freeze UI pendant animations