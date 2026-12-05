# Mission 19b — Chelem, poignées et IA améliorée

## Objectif
Finaliser les mécaniques de chelem, poignées, et améliorer l'IA adversaire.

## Tâches

### 1. Chelem (4 bouts)
- [ ] Vérifier détection des bouts (Excuse, Petit=1, 21=Atout 21)
- [ ] Bonus 400 pts quand 4 bouts capturés ET annonce faite
- [ ] Pénalité -400 pts si annonce faite mais < 4 bouts
- [ ] Afficher "CHELEM" dans le résumé quand gagné

### 2. Poignées
- [ ] Détecter automatiquement les poignées (10/13/15 atouts)
- [ ] Bonus points : Simple=10, Poignée=20, Double=40
- [ ] Calculer les poignées dans le summary

### 3. IA Mode B difficile
- [ ] Créer `ai_player.gd` avec évaluation de main
- [ ] Prioriser les atouts selon l'annonce de l'adversaire
- [ ] Stratégie chelem : viser 4 bouts si annonce possible
- [ ] Gestion de la fin de donne : placer les cartes pour maximiser les points restants

### 4. Modes de jeu
- [ ] Mode tournoi : 3 donnes, score cumulé
- [ ] Mode rapide : 1 donne, pas d'annonces
- [ ] Mode apprentissage : aide visuelle, annulation dernier coup

## Fichiers à créer/modifier
- `scripts/ai/ai_player.gd` (nouveau)
- `scripts/core/tarot_game.gd` (modifications)
- `scripts/ui/game_controller.gd` (modifications)

## Critères de validation
- [ ] Chelem détecté et bonus appliqué
- [ ] Poignées comptabilisées
- [ ] IA bat débutant 60%+ du temps
- [ ] 3 modes de jeu fonctionnels