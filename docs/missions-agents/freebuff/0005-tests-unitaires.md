# Mission F5 — Tests unitaires manquants
PREUVE: ./scripts/ia-modal.sh test 2>&1 | grep -q PASS && echo OK
MÉTHODE: docs/missions-agents/freebuff/0000-methode.md
DUREE: 0.6
TYPE: tests

## Objectif
Couvrir les fonctions core non testées : legal_indices, winner_index, create_deck, points.

## Fichiers à créer/modifier
- `tests/test_tarot_deck.gd`
- `tests/test_tarot_rules.gd`
- `tests/test_tarot_game.gd`

## Cas de test requis

### TarotDeck
- `create_deck()` → 78 cartes, ids uniques, suits valides, points cohérents
- As = 9 demi-points (4.5), Roi = 9, Dame = 7, Cavalier = 5, Valet = 3, autres = 1
- Atouts 1 et 21 = 9, autres atouts = 1, Excuse = 9
- Total paquet = 182 demi-points (91 pts)

### TarotRules.legal_indices
- Entame : toutes cartes légales
- Fourniture obligatoire : uniquement les cartes de la même couleur
- Coupe à l'atout si pas la couleur
- Surcoupe obligatoire si atout supérieur détenu
- Excuse : toujours légale, dispense fourniture/coupe
- Atout mené : fournir atout, surcouper si possible

### TarotRules.winner_index
- Atout bat couleur
- Atout supérieur bat atout inférieur
- Même couleur : rang supérieur gagne
- Excuse ne gagne jamais (sauf double Excuse → premier)

### TarotGame
- Distribution A1/A2/B : bonnes tailles mains, talon
- Graine reproductible : même seed = même distribution
- Play full game sans crash

## Validation
```bash
./scripts/ia-modal.sh test
# Tous tests passent (exit 0)
# Couverture > 80% fonctions core
```