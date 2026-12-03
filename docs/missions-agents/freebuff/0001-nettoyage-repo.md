# Mission F1 — Nettoyage du dépôt pour distribution
PREUVE: git status --porcelain | grep -v '^.gitignore' | wc -l | xargs test 0 -eq
MÉTHODE: docs/missions-agents/freebuff/0000-methode.md
DUREE: 0.3
TYPE: cleanup

## Objectif
Nettoyer le dépôt pour qu'il soit distribuable (ZIP propre, pas de fichiers de travail).

## Actions

### Fichiers/dossiers à SUPPRIMER du repo (ajouter à .gitignore)
- `.godot/` (cache éditeur)
- `.godot-user-data/` (données utilisateur)
- `.godot-config/` (config locale)
- `.ai-orchestrator/` (orchestrateur local)
- `.tools/godot` (binaire Godot 4.6.3 ~100 MB)
- `build/` (compilations locales)
- `dist/` (exports locaux)
- `*.log`, `*.tmp`, `*.cache`

### .gitignore à mettre à jour
```gitignore
# Godot
.godot/
.godot-user-data/
.godot-config/
build/
dist/
*.log

# Orchestrateur local
.ai-orchestrator/
.tools/

# OS
.DS_Store
Thumbs.db

# IDE
.vscode/
.idea/
*.swp
*.swo
```

### Vérification
- `git status` ne montre que fichiers source utiles
- `git clean -nxd` ne liste que fichiers ignorés
- Taille repo < 5 MB (sans binaires)

## Validation
```bash
git status
git clean -nxd
du -sh .git
```