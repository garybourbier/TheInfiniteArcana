# Mission 21 — Son & Musique Adaptative

## Objectif
Bande-son immersive et réactive aux événements de jeu.

## Tâches

### 1. Système musical adaptatif
- `music_manager.gd` : couches crossfade (ambiance / tension / victoire / défaite)
- 4 couches : Base (calme), Build-up (enchères), Action (jeu), Climax (fin de donne)
- Transitions sans coupure (crossfade 2-3s)

### 2. SFX contextuels
- `sfx_library.gd` : mapping événement → son
- Pioche / pose carte / ramassage pli / annonce / fin donne
- Variations aléatoires (pitch ±10%, 3 variantes par son)
- Spatialisation stéréo selon position joueur

### 3. Voix-off (optionnel)
- Annonces : "Garde", "Garde Sans", "Prends", "Passe"
- Commentaires IA : "Je coupe", "Bel atout", etc.
- Système de fallback texte si pas de voix

### 4. Mixage & Accessibilité
- Sliders : Musique / SFX / Voix indépendants
- Mode "concentration" : musique minimale, SFX essentiels
- Ducking automatique musique sous voix/SFX importants

### 5. Intégration Godot
- `AudioStreamPlayer3D` pour spatialisation
- Bus audio : Master / Music / SFX / Voice
- Chargement asynchrone (preload en background)

## Fichiers à créer/modifier
- `scripts/audio/music_manager.gd` (nouveau)
- `scripts/audio/sfx_library.gd` (nouveau)
- `scripts/audio/audio_settings.gd` (nouveau)
- `scenes/audio/audio_bus_layout.tres` (nouveau)
- `scripts/ui/settings_menu.gd` (intégration sliders)

## Critères de validation
- [ ] Crossfade sans artefact audible
- [ ] Latence SFX < 50ms
- [ ] Mémoire audio < 100 MB
- [ ] Settings persistés entre sessions
- [ ] Fonctionne sans fichiers voix (fallback)