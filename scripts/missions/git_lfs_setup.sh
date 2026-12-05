#!/bin/bash
## Script de nettoyage Git LFS pour The Infinite Arcana
## Résout le problème d'upload GitHub lié aux fichiers volumineux
##
## Usage: ./scripts/missions/git_lfs_setup.sh [--clean-only]
##
## Options:
##   --clean-only    Ne supprime pas les fichiers, seulement les configure
##
## ⚠️  ATTENTION: Ce script modifie l'historique git

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"

echo "=== Clean Git LFS - The Infinite Arcana ==="
echo "Répertoire: $PROJECT_ROOT"
echo ""

cd "$PROJECT_ROOT"

# Vérifier si on est dans un repo git
if [ ! -d ".git" ]; then
    echo "❌ Erreur: Pas un dépôt git"
    exit 1
fi

# Afficher la taille actuelle du dépôt
echo "[0] Taille actuelle du dépôt..."
du -sh .git 2>/dev/null || echo "  (difficulté à calculer)"

# Compter les gros fichiers
echo ""
echo "[1] Recherche des gros fichiers (>50MB)..."
git ls-tree -r -t HEAD --full-tree | while read -r sha size path; do
    if [ "$size" -gt 52428800 ]; then
        echo "  $path: $((size / 1024 / 1024))MB"
    fi
done || true

# Supprimer les gros fichiers des builds et .tools
echo ""
echo "[2] Suppression des fichiers volumineux déjà connus..."
echo "  Fichiers à supprimer (déjà en .gitignore) :"
echo "    - build/linux/TheInfiniteArcana.x86_64"
echo "    - build/windows/infinite-arcana.windows.exe"
echo "    - build/macos/infinite-arcana.macos.zip"
echo "    - build/web/infinite-arcana.web.zip"
echo "    - .tools/godot (export Godot 4.6)"
echo "    - *.import de Godot"

if [ "$1" != "--clean-only" ]; then
    # Supprimer les fichiers si ils existent
    rm -f build/linux/TheInfiniteArcana.x86_64 2>/dev/null || true
    rm -f build/windows/infinite-arcana.windows.exe 2>/dev/null || true
    rm -f build/macos/infinite-arcana.macos.zip 2>/dev/null || true
    rm -f build/web/infinite-arcana.web.zip 2>/dev/null || true
    rm -f .tools/godot 2>/dev/null || true

    echo ""
    echo "  ✓ Fichiers supprimés localement"
fi

# Configurer .gitattributes pour LFS
echo ""
echo "[3] Configuration .gitattributes pour LFS..."

cat > .gitattributes << 'EOF'
# Godot build exports - LFS
build/linux/TheInfiniteArcana.x86_64 filter=lfs diff=lfs merge=lfs -text
build/windows/infinite-arcana.windows.exe filter=lfs diff=lfs merge=lfs -text
build/macos/infinite-arcana.macos.zip filter=lfs diff=lfs merge=lfs -text
build/web/infinite-arcana.web.zip filter=lfs diff=lfs merge=lfs -text

# Godot engine - LFS
.tools/godot filter=lfs diff=lfs merge=lfs -text

# Audio files - LFS
audio/**/*.ogg filter=lfs diff=lfs merge=lfs -text
audio/**/*.wav filter=lfs diff=lfs merge=lfs -text
sound/**/*.ogg filter=lfs diff=lfs merge=lfs -text

# Textures volumineuses - LFS
assets/textures/**/*.png filter=lfs diff=lfs merge=lfs -text
assets/textures/**/*.jpg filter=lfs diff=lfs merge=lfs -text

# Textures compressées Unity/Godot
assets/**/*.tex filter=lfs diff=lfs merge=lfs -text
EOF

echo "  ✓ .gitattributes créé"

# Vérifier si LFS est installé
echo ""
echo "[4] Vérification Git LFS..."
if git lfs version &>/dev/null; then
    echo "  ✓ Git LFS installé"
else
    echo "  ⚠️  Git LFS non installé"
    echo "  Commandez: sudo apt install git-lfs  (ou équivalent votre distro)"
    echo "  OU utilisez l'outil système de votre préférence"
fi

# Staging
echo ""
echo "[5] Staging des fichiers..."
git add .gitattributes
git add -A
echo "  ✓ Fichiers staged"

echo ""
echo "=== PROCÉDURE SUIVANTE ==="
echo ""
echo "1. Vérifiez que les gros fichiers sont bien dans .gitignore"
echo "   (voir .gitignore existant ou créez-en un si nécessaire)"
echo ""
echo "2. Commit local:"
echo "   git commit -m 'docs: add .gitattributes for LFS tracking'"
echo ""
echo "3. Si LFS est installé, initialiser:"
echo "   git lfs install"
echo ""
echo "4. Pull LFS pour récupérer les fichiers:"
echo "   git lfs pull"
echo ""
echo "5. Push vers GitHub:"
echo "   git push origin feature/missions-19-28-complete"
echo ""
echo "=== REMARQUE IMPORTANT ==="
echo ""
echo "Ces fichiers sont déjà dans l'historique git."
echo "Pour les nettoyer de l'historique, vous devez utiliser git-filter-repo."
echo ""
echo "Commande recommandée (à exécuter localement par Gary) :"
echo "  pip install git-filter-repo"
echo "  git filter-repo --strip-blobs-bigger-than 100M"
echo ""
echo "Puis force push vers GitHub :"
echo "  git push --force-with-lease origin feature/missions-19-28-complete"
echo ""
if [ "$1" != "--clean-only" ]; then
    echo "✅ Nettoyage terminé"
else
    echo "✅ Configuration terminée (sans suppression)"
fi