#!/bin/bash
## Script de validation Modal - The Infinite Arcana
## Usage: ./scripts/missions/modal_validation.sh

set -e

echo "=== Validation Modal Cloud - The Infinite Arcana ==="
echo "Build: $(git rev-parse --short HEAD)"
echo "Date: $(date)"

# 1. Vérifier les fichiers critiques
echo ""
echo "[1/4] Vérification fichiers critiques..."

files=(
    "scripts/ui/annonce_dialog.gd"
    "scripts/ui/annonce_dialog.tscn"
    "scripts/core/tarot_game.gd"
    "scripts/ai/ai_player.gd"
    "scripts/ai/ai_registry.gd"
    "scripts/ui/audio_manager.gd"
    "scripts/ui/controller_manager.gd"
    "scripts/modding/mod_base.gd"
    "scripts/modding/deck_mod.gd"
    "scripts/modding/rules_mod.gd"
)

all_ok=true
for f in "${files[@]}"; do
    if [ -f "$f" ]; then
        echo "  ✓ $f"
    else
        echo "  ✗ $f MANQUANT"
        all_ok=false
    fi
done

# 2. Vérifier les shaders
echo ""
echo "[2/4] Vérification shaders..."
shaders=(
    "shaders/card_shader.gdshader"
    "shaders/table_shader.gdshader"
    "shaders/card_particles_shader.gdshader"
)

for s in "${shaders[@]}"; do
    if [ -f "$s" ]; then
        echo "  ✓ $s"
    else
        echo "  ✗ $s MANQUANT"
        all_ok=false
    fi
done

# 3. Vérifier la structure de dossiers
echo ""
echo "[3/4] Vérification structure..."
dirs=(
    "scripts/ai"
    "scripts/ui"
    "scripts/modding"
    "scripts/i18n"
    "scripts/accessibility"
    "scripts/cloud"
    "scripts/release"
    "shaders"
    "docs"
)

for d in "${dirs[@]}"; do
    if [ -d "$d" ]; then
        echo "  ✓ $d/"
    else
        echo "  ✗ $d/ MANQUANT"
        all_ok=false
    fi
done

# 4. Résultat
echo ""
echo "=== RÉSULTAT MODAL VALIDATION ==="
if [ "$all_ok" = true ]; then
    echo "✅ TOUS LES FICHIERS CRITIQUES PRÉSENTS"
    echo "Ready for Modal cloud testing"
    exit 0
else
    echo "❌ CERTAINES VALEURS MANQUENT"
    exit 1
fi