# Mission 15 — Récapitulatif fin de donne amélioré
DUREE: 0.6
PREUVE: scripts/ia-modal.sh proof summary

## Objectif
Écran de fin de donne clair, détaillé, avec export et replay.

## Contenu affiché

### Score détaillé
| Catégorie | Joueur | IA |
|-----------|--------|-----|
| Points plis | XX.X | XX.X |
| Bouts capturés | X × 4.5 | X × 4.5 |
| Excuse conservée | 4.5 / 0 | 4.5 / 0 |
| **TOTAL** | **XX.X** | **XX.X** |

### Graphique mini évolution
- Courbe points cumulés par pli (joueur vs IA)
- 39 points X (plis), 2 courbes couleur
- Tooltip survol : pli #, points tour, leader

### Bouts
- Icônes Petit / 21 / Excuse avec owner (J/IA)
- Capturés vs restés chez adversaire

### Boutons d'action
1. **Exporter JSON** → `user://replays/seed_mode_timestamp.json`
2. **Rejouer cette graine** → recharge + replay
3. **Nouvelle donne** → seed aléatoire, même mode
4. **Changer mode** → retour sélection A1/A2/B

## Fichiers à modifier
- `scripts/ui/game_summary.gd` (nouveau ou refonte)
- `scenes/main.tscn` : instancier summary en fin de donne
- `game_controller.gd` : appeler `show_summary()` avec données complètes

## Validation
- Fin donne Mode B → summary s'affiche
- Scores corrects (points + bouts + Excuse distincts)
- Graphique visible, tooltips fonctionnent
- 4 boutons opérationnels
- Export JSON rechargeable pour replay