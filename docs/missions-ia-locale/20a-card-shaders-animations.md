# Mission 20a — Shaders et animations de cartes

## Objectif
Implémenter les animations fluides et shaders pour une expérience visuelle premium.

## Tâches

### 1. Animations de distribution
- [ ] Stagger + easing EASE_OUT_BACK lors de la distribution
- [ ] Carte ramassée : scale down + rotation + translate vers joueur
- [ ] Retour main : spring-back animation
- [ ] Hover : lift + glow subtil avec shader

### 2. Fichier card_animations.gd
- [ ] Implémenter fonctions get_*_animation()
- [ ] Appliquer dans game_controller.gd
- [ ] Intégrer tweens pour les transitions

### 3. Shaders
- [ ] `shaders/card_shader.gdshader` — foil/holographique
- [ ] `shaders/table_shader.gdshader` — bruit de Perlin
- [ ] `shaders/card_particles_shader.gdshader` — scintillement

### 4. Performance
- [ ] Vérifier 60 FPS avec animations
- [ ] Textures optimisées pour GL Compatibility

## Fichiers à créer/modifier
- `scripts/ui/card_animations.gd` (nouveau - déjà fait)
- `shaders/card_shader.gdshader` (nouveau - déjà fait)
- `shaders/table_shader.gdshader` (nouveau - déjà fait)
- `shaders/card_particles_shader.gdshader` (nouveau - déjà fait)
- `scenes/effects/card_particles.tscn` (nouveau - déjà fait)
- `scripts/ui/game_controller.gd` (intégration)

## Critères de validation
- [ ] 60 FPS stable avec 78 cartes animées
- [ ] Shaders compilent sur GL Compatibility
- [ ] Animations < 16ms/frame