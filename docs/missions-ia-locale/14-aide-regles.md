# Mission 14 — Aide règles contextuelle in-game
DUREE: 0.4
PREUVE: scripts/ia-modal.sh proof help

## Objectif
Overlay d'aide accessible pendant la partie (touche H / F1 / bouton "?").

## Contenu de l'aide
1. **Règles du pli** : fourniture, coupe, surcoupe, résolution
2. **Valeur des cartes** : tableau des points (Roi = 4,5 ; Dame = 3,5 ; Cavalier = 2,5 ; Valet = 1,5 ; As à 10 = 0,5)
3. **L'Excuse** : 4.5 pts, dispense fourniture/coupe, ne gagne jamais pli
4. **Bouts** : Petit (1), 21, Excuse = 4.5 pts chacun
5. **Mode B** : 18 cartes + pioche 1/pli (gagnant d'abord), 39 plis
6. **Raccourcis** : H/F1 = aide, Espace = jouer carte, Flèches = naviguer main

## UI
- Overlay semi-transparent (fond noir 80%)
- Panneau centré, scrollable
- Onglets : "Pli", "Cartes", "Excuse", "Mode B", "Raccourcis"
- Bouton "Règles complètes" → ouvre `docs/REGLES_DUEL.md` (navigateur)
- Fermeture : Échap, clic hors panneau, touche H

## Fichiers à créer/modifier
- `scripts/ui/help_overlay.gd` (nouveau)
- `scenes/main.tscn` : instancier overlay
- `game_controller.gd` : input `ui_help` → toggle overlay

## Validation
- Touche H pendant partie → overlay s'ouvre
- Onglets naviguables, scroll fonctionne
- "Règles complètes" ouvre navigateur sur REGLES_DUEL.md
- Échap ferme, ne bloque pas la partie