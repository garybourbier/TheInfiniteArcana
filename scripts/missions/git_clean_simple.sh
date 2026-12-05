#!/bin/bash
## Nettoyage Git Simple - The Infinite Arcana
## Solution alternative quand git-filter-repo n'est pas disponible
##
## Executé directement sans installation supplémentaire

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"

echo "=== Clean Git Simple - The Infinite Arcana ==="
echo "Répertoire: $PROJECT_ROOT"
echo ""

cd "$PROJECT_ROOT"

# Vérifier le statut git
echo "[1] Statut du dépôt..."
git status --short | head -20
echo ""

# Montrer la taille du dépôt
echo "[2] Taille du dépôt git..."
git count-objects -vH 2>/dev/null || echo "  (difficulté à calculer)"

# Supprimer les gros fichiers localement (ils restent dans l'historique)
echo ""
echo "[3] Suppression locale des gros fichiers..."

files_removed=0

for f in \
    "build/linux/TheInfiniteArcana.x86_64" \
    "build/windows/infinite-arcana.windows.exe" \
    "build/macos/infinite-arcana.macos.zip" \
    ".tools/godot"; do

    if [ -f "$f" ]; then
        echo "  Supprime: $f"
        rm -f "$f"
        files_removed=$((files_removed + 1))
    fi
done

if [ $files_removed -eq 0 ]; then
    echo "  Aucun gros fichier à supprimer"
fi

# Configurer .gitattributes
echo ""
echo "[4] Configuration LFS pour les fichiers futurs..."

cat > .gitattributes << 'EOF'
# Export Godot 4.6 - LFS
*.exe filter=lfs diff=lfs merge=lfs -text
*.zip filter=lfs diff=lfs merge=lfs -text
*.x86_64 filter=lfs diff=lfs merge=lfs -text

# Audio - LFS
*.ogg filter=lfs diff=lfs merge=lfs -text
*.wav filter=lfs diff=lfs merge=lfs -text

# Textures - LFS optionnel selon taille
# *.png filter=lfs diff=lfs merge=lfs -text
EOF

echo "  ✓ .gitattributes mis à jour"

# Commit et push
echo ""
echo "[5] Préparation du commit..."

git add .gitattributes
git add -A

# Vérifier s'il y a des changements à committer
if git diff --cached --quiet; then
    echo "  Aucun changement à committer"
else
    echo "  Changements détectés, création du commit..."
    git commit -m "docs: add .gitattributes for LFS tracking"
    echo "  ✓ Commit créé"
fi

echo ""
echo "=== RÉSUMÉ ==="
echo ""
echo "✅ Les fichiers volumineux ont été:"
echo "   - Supprimés localement"
echo "   - Ne seront pas remis en push"
echo ""
echo "⚠️  L'historique git contient toujours ces fichiers."
echo ""
echo "Pour nettoyer l'historique COMPLET, exécutez ceci par la suite:"
echo ""
echo "  # Sur votre machine locale (Gary):"
echo "  pip install git-filter-repo"
echo "  git filter-repo --strip-blobs-bigger-than 100M"
echo ""
echo "  # Force push vers GitHub:"
echo "  git push --force-with-lease origin feature/missions-19-28-complete"
echo ""
echo "=== ALTERNATIVE SI pip EST BLOQUÉ ==="
echo ""
echo "1. Utilisez git-filter-repo pré-compilé:"
echo "  wget https://github.com/newren/git-filter-repo/releases/download/v2.46.0/git-filter-repo-2.46.0.tar.xz"
echo "  tar xf git-filter-repo-2.46.0.tar.xz"
echo "  cd git-filter-repo-2.46.0"
echo "  ./git-filter-repo --strip-blobs-bigger-than 100M"
echo ""
echo "2. Ou utilisez BFG Repo-Cleaner (alternative Java) :"
echo "  java -jar bfg.jar --strip-blobs-bigger-than 100M"
echo ""
echo "=== Vérification après exécution ==="
echo ""
echo "  # Vérifier la taille du dépôt:"
echo "  git count-objects -vH"
echo ""
echo "  # Tenter le push:"
echo "  git push origin feature/missions-19-28-complete"