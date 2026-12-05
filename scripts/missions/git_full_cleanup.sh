#!/bin/bash
## Nettoyage complet Git - The Infinite Arcana
## À exécuter MANUELLEMENT par Gary
##
## Solution pour les gros fichiers dans l'historique git

set -e

echo "=== Clean Git History ==="
echo "This script will rewrite git history"
echo ""

# Demander confirmation
read -p "Continuer le nettoyage historique git ? (y/N): " -n 1 -r
echo
if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    echo "Annulé"
    exit 1
fi

# Nettoyer TOUTES les branches
git filter-repo --force --strip-blobs-bigger-than 100M

# Reconfigurer LFS
git lfs install

# Vérifier
echo ""
echo "=== Vérification ==="
git lfs ls-files || echo "LFS: aucun fichier"

# Push
echo ""
echo "=== Push vers GitHub ==="
git push --force --all origin
git push --force --tags origin

echo ""
echo "✅ Nettoyage terminé"
echo "Les builds devront être refaits après ce push"