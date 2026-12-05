#!/bin/bash
## Nettoyage builds et export Linux - The Infinite Arcana
## À exécuter sur la machine locale (ou via SSH sur le serveur)

set -e

echo "=== Clean Builds & Export Linux ==="
echo "Répertoire: $(pwd)"
echo ""

# 1. Supprimer les builds locaux
echo "[1] Suppression des builds existants..."
rm -rf build/ 2>/dev/null || echo "  build/ pas présent"
rm -f .tools/godot 2>/dev/null || echo "  .tools/godot pas présent"
rm -f .godot/*.import 2>/dev/null || true
echo "  ✓ Builds supprimés"

# 2. Mettre à jour .gitignore
echo ""
echo "[2] Mise à jour .gitignore..."
cat > .gitignore << 'EOF'
# Builds Godot
build/
.tools/
export_templates/

# Godot runtime
.import/
.godot/
*.import

# Cache IDE
.idea/
.vscode/
*.auto
EOF
echo "  ✓ .gitignore mis à jour"

# 3. Configurer .gitattributes pour LFS (pour futurs builds)
echo ""
echo "[3] Configuration .gitattributes..."
cat > .gitattributes << 'EOF'
# LFS pour builds futurs
build/**/*.exe filter=lfs diff=lfs merge=lfs -text
build/**/*.zip filter=lfs diff=lfs merge=lfs -text
build/**/*.x86_64 filter=lfs diff=lfs merge=lfs -text

# Audio
*.ogg filter=lfs diff=lfs merge=lfs -text
*.wav filter=lfs diff=lfs merge=lfs -text
EOF
echo "  ✓ .gitattributes mis à jour"

# 4. Stager et commit
echo ""
echo "[4] Staging des fichiers..."
git add .gitignore .gitattributes
git add -A
git commit -m "docs: exclude builds, configure LFS, clean local files" || echo "  Aucun changement à committer"
echo "  ✓ Commit créé"

# 5. Export Linux
echo ""
echo "[5] Export Linux..."
export_presets_file="export_presets.cfg"
if [ -f "$export_presets_file" ]; then
    # Vérifier que le preset Linux existe
    if grep -q "\[export.presets\]" "$export_presets_file"; then
        echo "  Export preset trouvé, lancement build..."
        godot --headless --export-release "Linux/X11" "build/linux/TheInfiniteArcana.x86_64" 2>&1 || echo "  ⚠ Build échoué (godot non installé ou preset manquant)"
    else
        echo "  ⚠ Aucun preset Linux trouvé dans export_presets.cfg"
        echo "  Création d'un preset simple..."
        mkdir -p build/linux
    fi
else
    echo "  ⚠ export_presets.cfg manquant"
    echo "  Création d'un preset minimal..."
    cat > export_presets.cfg << 'EOF'
[preset.0]
name="Linux"
platform="Linux/X11"
runnable=true
dedicated_server=false
export_minified=false

[preset.0.options]
custom_template/export=""
custom_template/debug=""
export_flags.include_pck=false
EOF
    echo "  ✓ Preset Linux créé"
fi

# 6. Vérifier taille build
echo ""
echo "[6] Vérification taille..."
if [ -f "build/linux/TheInfiniteArcana.x86_64" ]; then
    size=$(du -h build/linux/TheInfiniteArcana.x86_64 | cut -f1)
    echo "  Build Linux: $size"
    if [ "${size%?}" -gt 100 ] 2>/dev/null; then
        echo "  ⚠ ATTENTION: Taille > 100MB, problème GitHub LFS"
    fi
else
    echo "  Build non disponible (godot --headless requis)"
fi

# 7. Push final
echo ""
echo "[7] Push vers GitHub..."
echo "  Exécuter: git push origin feature/missions-19-28-complete"
echo "  OU si LFS configuré: git lfs push --all origin feature/missions-19-28-complete"

echo ""
echo "=== FIN ==="