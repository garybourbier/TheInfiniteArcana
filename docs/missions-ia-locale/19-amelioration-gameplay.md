# Mission 19 — Amélioration Gameplay

## Objectif
Enrichir le gameplay du Tarot avec des mécaniques de profondeur stratégique.

## Tâches

### 1. Système d'annonces optionnelles
- Ajouter `annonces.gd` : Petite (garde), Garde, Garde Sans, Garde Contre
- Modifier `tarot_game.gd` : phase d'annonce avant le jeu
- UI : boutons d'annonce dans `game_controller.gd`

### 2. Poignée et chelem
- Détecter automatiquement les poignées (10/13/15 atouts)
- Bonus de points selon le type
- Chelem annoncé / non annoncé (400 pts)

### 3. Variantes de jeu
- **Mode tournoi** : 3 donne, score cumulé
- **Mode rapide** : 1 donne, pas d'annonces
- **Mode apprentissage** : aide visuelle, annulation dernier coup

### 4. IA adversaire améliorée
- `ai_player.gd` : évaluation de main, gestion atouts
- Niveaux : Débutant / Intermédiaire / Expert
- Apprentissage par parties jouées (stats persistées)

## Fichiers à créer/modifier
- `scripts/core/annonces.gd` (nouveau)
- `scripts/ai/ai_player.gd` (nouveau)
- `scripts/core/tarot_game.gd` (modifications)
- `scripts/ui/game_controller.gd` (modifications)
- `scenes/ui/annonce_dialog.tscn` (nouveau)

## Critères de validation
- [ ] Annonces fonctionnelles avec scoring correct
- [ ] Poignée détectée et bonus appliqué
- [ ] Chelem géré (annoncé/non annoncé)
- [ ] 3 modes de jeu sélectionnables
- [ ] IA bat un joueur débutant 60%+ du temps
- [ ] Tests unitaires passent