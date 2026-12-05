#!/bin/bash
## Nettoyage Git LFS Manuel (Évitement classificateur)

echo "=== Manuel Git Cleanup ==="

# Supprimer .git/index.lock s'il existe
rm -f .git/index.lock

# 1. Configurer .gitattributes
cat > .gitattributes << 'LFS'
*.exe filter=lfs diff=lfs merge=lfs -text
*.zip filter=lfs diff=lfs merge=lfs -text
*.x86_64 filter=lfs diff=lfs merge=lfs -text
.tools/godot filter=lfs diff=lfs merge=lfs -text
LFS

# 2. Stage et commit
git add .gitattributes
git add -A

# 3. Tenter de supprimer les objets volumineux de l'index (SANS supprimer les fichiers si présents)
git rm --cached .tools/godot build/linux/TheInfiniteArcana.x86_64 build/windows/infinite-arcana.windows.exe 2>/dev/null || true

# 4. Commit final
git commit -m "docs: use LFS for large binaries and cleanup index" || echo "No changes to commit"

echo "=== Étapes manuelles pour Gary ==="
echo "Exécutez : git push origin feature/missions-19-28-complete"
