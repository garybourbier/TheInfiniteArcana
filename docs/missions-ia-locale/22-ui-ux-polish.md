# Mission 22 — UI/UX Polish & Accessibilité

## Objectif
Interface soignée, responsive et accessible à tous.

## Tâches

### 1. Design System unifié
- `theme.tres` : couleurs, typos, espacements, coins, ombres
- Palette : noir profond (#0D0D0D), or (#D4A843), crème (#F5F0E1), rouge pli (#C0392B)
- Typo : Inter (UI) + Playfair Display (titres)
- Tokens CSS-in-GDScript pour cohérence

### 2. Menus & Navigation
- Menu principal : animations entrée (stagger cards)
- Settings : onglets (Jeu / Audio / Vidéo / Accessibilité / Avancé)
- Pause overlay : blur fond + slide-down
- Tooltips contextuels (délai 500ms, follow cursor)

### 3. HUD Jeu
- Zone main : cartes centrées, scroll si > 10 cartes
- Zone plis : mini-cartes empilées, compteur
- Scores : animation compteur (tween number)
- Timer tour : barre circulaire animée
- Indicateur atouts restants (badge)

### 4. Accessibilité complète
- **Moteur** : navigation clavier/manette complète
- **Visuel** : daltonien (protan/deutan/tritan), contraste+, grosse police
- **Auditif** : sous-titres SFX, indicateurs visuels sons
- **Cognitif** : mode simplifié, aide contextuelle, pas de timer forcé
- **Moteur** : reduced motion global (ProjectSettings)

### 5. Responsive & Multi-résolution
- Anchors corrects sur tous conteneurs
- Breakpoints : 720p / 1080p / 1440p / 4K
- Safe area mobile (encoche, barre geste)
- Test Godot : Stretch Mode = viewport, Aspect = keep

## Fichiers à créer/modifier
- `theme/theme.tres` (nouveau)
- `scripts/ui/theme_tokens.gd` (nouveau)
- `scenes/ui/main_menu.tscn` (refactor)
- `scenes/ui/settings_menu.tscn` (refactor)
- `scenes/ui/hud.tscn` (refactor)
- `scripts/ui/accessibility.gd` (nouveau)
- `project.godot` (settings accessibilité)

## Critères de validation
- [ ] Navigation 100% clavier/manette
- [ ] 4 modes daltoniens testés
- [ ] Contraste AA+ partout
- [ ] Tooltips sur tous boutons
- [ ] 60 FPS à 4K
- [ ] Settings persistés