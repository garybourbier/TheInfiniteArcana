# Mission 20 — Graphismes : Cartes & Effets Visuels

## Objectif
Polish visuel des cartes et effets pour une expérience premium.

## Tâches

### 1. Animations de cartes fluides
- Distribution : stagger + courbe d'easing (EASE_OUT_BACK)
- Ramassage pli : scale down + rotation + translate vers joueur
- Retour main : spring-back animation
- Hover : lift + glow subtil (shader)

### 2. Shaders cartes
- `card_shader.gd` : shader Material pour cartes
- Effet foil/holographique sur atouts
- Animation idle subtile (pulsation légère)
- Selecion : outline animé

### 3. Particules & Feedback visuel
- `card_particles.tscn` : éclats dorés sur atout joué
- Poussière magique sur pli gagné
- Étincelles sur annonce réussie
- Screen shake contextuel (déjà fait Mission 23)

### 4. Arrière-plans & Ambience
- Fond table feutrée animé (shader bruit de Perlin)
- Lumière dynamique selon tour (chaud/froid)
- Particules ambiantes légères (poussières dans lumière)

### 5. Accessibilité visuelle
- Mode daltonien : symboles + couleurs
- Contraste élevé optionnel
- Taille cartes configurable
- Reduced motion respecté

## Fichiers à créer/modifier
- `shaders/card_shader.gdshader` (nouveau)
- `shaders/table_shader.gdshader` (nouveau)
- `scripts/ui/card_animations.gd` (nouveau)
- `scenes/effects/card_particles.tscn` (nouveau)
- `scripts/ui/game_controller.gd` (intégration)

## Critères de validation
- [ ] 60 FPS stable avec 78 cartes animées
- [ ] Shaders compilent sur GL Compatibility
- [ ] Animations < 16ms/frame
- [ ] Mode accessibilité fonctionnel
- [ ] Tests visuels passent