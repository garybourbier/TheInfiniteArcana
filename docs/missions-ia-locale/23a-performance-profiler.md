# Mission 23a — Profiler et optimisation

## Objectif
Mettre en place le système de profiling et les optimisations de performance.

## Tâches

### 1. Profiler
- [ ] Créer `scripts/debug/profiler.gd` (déjà fait)
- [ ] Wrapper Engine.get_frames_per_second()
- [ ] Marqueurs : _process, _physics_process, shaders, draw calls
- [ ] Export JSON pour analyse post-mortem

### 2. Pool d'objets
- [ ] Créer `scripts/core/object_pool.gd` (déjà fait)
- [ ] Pool pour cartes, particules, plis
- [ ] Pré-instancier 80 objets

### 3. chargement
- [ ] Utiliser ResourceLoader.load_threaded_request()
- [ ] Écran chargement avec progression réelle
- [ ] Mémoire cible : < 300 MB RAM

### 4. Build size
- [ ] Strip debug symbols
- [ ] Compression PCK (zstd niveau 3)
- [ ] Cible : < 100 MB Linux

## Fichiers à créer/modifier
- `scripts/debug/profiler.gd` (nouveau - déjà fait)
- `scripts/core/object_pool.gd` (nouveau - déjà fait)
- `export_presets.cfg` (optimisation)
- `scripts/ui/game_controller.gd` (intégration pool)

## Critères de validation
- [ ] 60 FPS stable sur configurations modestes
- [ ] Chargement initial < 3s (SSD)
- [ ] RAM < 300 MB en jeu
- [ ] Build Linux < 100 MB