# Mission 23 — Performance & Optimisation

## Objectif
60 FPS stable sur configurations modestes, temps de chargement < 3s.

## Tâches

### 1. Profiling & Bottlenecks
- `scripts/debug/profiler.gd` : wrapper Engine.get_frames_per_second()
- Marqueurs : _process, _physics_process, shaders, draw calls
- Export JSON pour analyse post-mortem
- Intégration CI : échec si FPS < 55 en moyenne

### 2. Optimisation rendu
- **Batching** : Material partagé pour toutes cartes (1 draw call)
- **Atlas texture** : toutes cartes dans 1 texture 4096x4096
- **Visibility culling** : ne dessiner que cartes visibles (Viewport frustum)
- **LOD** : cartes loin = version low-poly / sprite simple

### 3. Optimisation logique
- Pool d'objets : cartes, particules, plis (pré-instancier 80)
- Éviter allocations dans _process : réutiliser Array/Dictionary
- Signaux : disconnect quand nœud free, éviter fuites
- Threads : calcul scores IA en background (WorkerThreadPool)

### 4. Chargement & Mémoire
- `ResourceLoader.load_threaded_request()` pour assets lourds
- Écran chargement avec progression réelle
- Mémoire cible : < 300 MB RAM, < 1 GB VRAM
- Texture compression : BPTC/BC7 pour desktop, ASTC mobile

### 5. Build size
- Strip debug symbols (release build)
- Exclure assets non utilisés (export_preset filters)
- Compression PCK (zstd niveau 3)
- Cible : < 100 MB Linux, < 150 MB Windows/macOS

## Fichiers à créer/modifier
- `scripts/debug/profiler.gd` (nouveau)
- `scripts/core/object_pool.gd` (nouveau)
- `export_presets.cfg` (optimisation)
- `scripts/ui/game_controller.gd` (intégration pool)
- `.github/workflows/perf.yml` (CI check)

## Critères de validation
- [ ] 60 FPS stable sur Intel UHD 620 / Ryzen 5 3500U
- [ ] Chargement initial < 3s (SSD)
- [ ] RAM < 300 MB en jeu
- [ ] Build Linux < 100 MB
- [ ] 0 allocation/frame dans _process (vérifié profiler)