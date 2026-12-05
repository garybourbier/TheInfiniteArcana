# Nettoyage Git - Documentation pour Arch Linux

## Problème
GitHub a rejeté l'upload car ces fichiers dépassent 100MB:
- `.tools/godot` (132.54 MB)
- `build/windows/infinite-arcana.windows.exe` (99.80 MB)
- `build/linux/TheInfiniteArcana.x86_64` (75.46 MB)

## Solution pour Arch Linux (avec pip bloqué)

### Méthode 1 : Utiliser pacman (recommandé)

```bash
# Installer git-filter-repo via pacman AUR
yay -S git-filter-repo

# Nettoyer l'historique
git filter-repo --strip-blobs-bigger-than 100M --refs feature/missions-19-28-complete

# Force push
git push --force-with-lease origin feature/missions-19-28-complete
```

### Méthode 2 : Utiliser pipx

```bash
# Installer pipx si pas présent
sudo pacman -S pipx

# Installer git-filter-repo via pipx
pipx install git-filter-repo

# Nettoyer l'historique
git filter-repo --strip-blobs-bigger-than 100M --refs feature/missions-19-28-complete

# Force push
git push --force-with-lease origin feature/missions-19-28-complete
```

### Méthode 3 : Virtual Environment (sans installation système)

```bash
# Créer un venv dans le projet
python -m venv ~/venv-git-filter

# Activer
source ~/venv-git-filter/bin/activate

# Installer
pip install git-filter-repo

# Nettoyer
git filter-repo --strip-blobs-bigger-than 100M --refs feature/missions-19-28-complete

# Désactiver et nettoyer
deactivate
rm -rf ~/venv-git-filter
```

### Méthode 4 : Alternative BFG (si Java disponible)

```bash
# Télécharger BFG
wget https://repo1.maven.org/maven2/org/mvnforum/bfg/1.14.0/bfg-1.14.0.jar

# Nettoyer
java -jar bfg-1.14.0.jar --strip-blobs-bigger-than 100M

# Nettoyer l'historique git
git reflog expire --expire=now --all && git gc --prune=now --aggressive
```

### Méthode 5 : Forcer le push en ignorant les gros fichiers

```bash
# Configurer LFS
git lfs install

# Vérifier ce qui reste à pousser
git ls-tree -r -t HEAD --full-tree | while read -r sha size path; do
    if [ "$size" -gt 52428800 ]; then
        echo "$path: $((size / 1024 / 1024))MB"
    fi
done

# Si des fichiers restent, les exclure temporairement
echo "build/" >> .gitignore.local
echo ".tools/" >> .gitignore.local

# Commit de nettoyage
git add .gitignore.local
git commit -m "docs: exclude build outputs from history"

# Force push
git push --force-with-lease origin feature/missions-19-28-complete
```

## Étapes Suivantes

1. Choisir une méthode ci-dessus
2. Exécuter les commandes dans un terminal
3. Vérifier avec `git ls-tree` que les gros fichiers sont supprimés
4. Faire un push de test vers une branche temporaire avant le force push principal

## Vérification Après Nettoyage

```bash
# Vérifier la taille du dépôt
git count-objects -vH

# Vérifier les objets volumineux restants
git rev-list --objects --all | \
  git cat-file --batch-check='%(objecttype) %(objectname) %(objectsize) %(rest)' | \
  sed -n 's/^blob //p' | \
  sort --numeric-sort --key=2 | \
  cut -c 1-12,41- | \
  tail -n 20
```