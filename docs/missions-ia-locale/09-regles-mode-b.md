# Mission 09 — Figer les règles du Mode B
DUREE: 0.6
PREUVE: scripts/ia-modal.sh proof seed

## Objectif
Figer définitivement les règles du Mode B comme référence d'Infinite Arcana.

## Décisions à implémenter

1. **Excuse — règle tarot officiel**
   - Jouable à tout moment (entame, réponse, défausse)
   - Dispense de fournir la couleur demandée
   - Dispense de couper à l'atout
   - Garde ses 4,5 points chez son propriétaire
   - Ne remporte jamais le pli (même si les deux jouent l'Excuse, le premier gagne)

2. **Ordre de pioche après chaque pli**
   - Le **gagnant du pli pioche en premier**
   - Puis l'autre joueur
   - Talon : 42 cartes → 0 sur 21 plis de pioche (2 cartes/pli)

3. **Premier entameur (alternance)**
   - Donne 1 : Joueur entame
   - Donne 2 : IA entame
   - Donne 3 : Joueur, etc.
   - Afficher "À toi d'entamer" / "L'IA entame" au début

4. **Rythme de pioche**
   - Une pioche par joueur **après chaque pli** (pas après chaque carte)
   - 18 cartes initiales → 39 plis total (21 plis avec pioche + 18 plis fin de talon)

## Fichiers à modifier
- `docs/REGLES_DUEL.md` : Mettre à jour avec règles figées
- `scripts/core/tarot_rules.gd` : `legal_indices` — Excuse dispense fourniture/coupe
- `scripts/core/tarot_game.gd` : 
  - `deal_new_game` : alternance premier joueur
  - `play_trick` / `after_trick` : ordre pioche gagnant d'abord
  - Gestion talon : 2 cartes par pli jusqu'à épuisement

## Validation
- Lancer 5 parties Mode B manuelles
- Vérifier : Excuse jouable n'importe quand, pioche gagnant d'abord, alternance entameur
- Tous tests existants passent (`scripts/ia-modal.sh test`)