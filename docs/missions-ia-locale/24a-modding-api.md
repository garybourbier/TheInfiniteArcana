# Mission 24a — API Modding

## Objectif
Permettre aux joueurs de créer des mods (nouvelles cartes, règles, variantes).

## Tâches

### 1. DeckMod
- [ ] Interface `DeckMod` avec `get_cards()` et `get_player_count()`
- [ ] Chargement dynamique via `ResourceLoader.load_threaded_request()`
- [ ] Validation des cartes (points, IDs uniques)

### 2. RuleVariant
- [ ] Interface `RuleVariant` pour variantes de règles
- [ ] `get_hand_size()`, `fits_duel()`, `get_player_count()`
- [ ] Exemples : "3 joueurs", "Appel au Roi", "Petite au bout"

### 3. Mod Manager
- [ ] `scripts/mods/mod_manager.gd` pour lister/charger mods
- [ ] Dossier `user://mods/` pour mods utilisateur
- [ ] Menu UI pour activer/désactiver mods

### 4. Steam Workshop (futur)
- [ ] Structure prête pour integration Steam Workshop

## Fichiers à créer/modifier
- `scripts/mods/deck_mod.gd` (nouveau)
- `scripts/mods/rule_variant.gd` (nouveau)
- `scripts/mods/mod_manager.gd` (nouveau)
- `scripts/ui/mod_menu.gd` (nouveau)

## Critères de validation
- [ ] Mods chargeables sans redémarrer
- [ ] Validation empêche crash
- [ ] Exemple de mod fourni