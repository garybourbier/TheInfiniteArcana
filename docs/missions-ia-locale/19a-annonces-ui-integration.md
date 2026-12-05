# Mission 19a — Intégration UI des annonces

## Objectif
Relier les boutons d'annonce dans l'interface utilisateur pour permettre au joueur de faire ses annonces en mode B.

## Tâches

### 1. Intégration de la dialog d'annonce
- [ ] Ajouter `annonce_dialog.tscn` au `game_controller.gd`
- [ ] Créer méthode `_show_announcement_dialog()` dans `game_controller.gd`
- [ ] Brancher les boutons A1, A2, B au déclencheur de la dialog (Mode B seulement)
- [ ] Afficher la dialog après `start_game` si l'IA annonce en premier

### 2. Logique de l'IA
- [ ] Détecter automatiquement les annonces possibles pour l'IA
- [ ] L'IA fait son annonce avant de jouer si dans son droit de jouer
- [ ] Enregistrer l'annonce de l'IA dans `game.ai_announcement`

### 3. Scoring
- [ ] Appliquer les bonus d'annonce au scoring final
- [ ] Appliquer les pénalités si annonce non respectée
- [ ] Mettre à jour l'overlay de résumé pour afficher les annonces

## Fichiers à modifier
- `scripts/ui/game_controller.gd` — ajouter logique UI
- `scripts/core/tarot_game.gd` — améliorer logique IA annonce

## Critères de validation
- [ ] Dialog s'ouvre automatiquement en mode B pour le joueur
- [ ] Annonce du joueur enregistrée correctement
- [ ] Annonce de l'IA détectée et appliquée
- [ ] Bonus/chelem appliqué au score final