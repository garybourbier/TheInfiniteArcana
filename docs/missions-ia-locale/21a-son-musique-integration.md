# Mission 21a — Son et musique intégration

## Objectif
Intégrer la piste audio de Gary pour ambiance techno/hardcore pendant les parties.

## Tâches

### 1. Audio Background
- [ ] Ajouter musique de fond en boucle (techno/hardcore)
- [ ] Cross-fade entre sections (début, milieu, fin de donne)
- [ ] Volume dynamique selon le jeu (plus intense quand prix élevés)

### 2. Feedback Audio
- [ ] Sons de distribution cartes (stagger)
- [ ] Son pli gagné / perdu
- [ ] Son annonce réussie / échouée
- [ ] Son chelem

### 3. Contrôleurs
- [ ] Support APC Key 25 + APC40 MK2
- [ ] Mapping touches -> actions de jeu
- [ ] Feedback visuel synchronisé avec les touches

### 4. Mixxx Integration
- [ ] Interface pour contrôler la musique pendant le jeu
- [ ] Transition vers Mixxx en mode compétition

## Fichiers à créer/modifier
- `scripts/audio/audio_manager.gd` (nouveau)
- `scripts/ui/game_controller.gd` (intégration)
- `assets/audio/*.ogg` (fichiers audio)

## Critères de validation
- [ ] Musique 24/7 sans coupures
- [ ] Sons synchronisés avec actions
- [ ] Contrôleurs fonctionnels