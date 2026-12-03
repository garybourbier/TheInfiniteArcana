# Mission F6 — Configuration export presets
PREUVE: test -f export_presets.cfg && grep -q 'preset' export_presets.cfg && echo OK
MÉTHODE: docs/missions-agents/freebuff/0000-methode.md
DUREE: 0.3
TYPE: config

## Objectif
`export_presets.cfg` prêt pour Linux/Windows/macOS/Web.

## Presets requis

### Linux (x86_64)
- Binaire : `infinite-arcana.linux.x86_64`
- Filtre d'export : PCK + ZIP

### Windows (x86_64)
- Binaire : `infinite-arcana.windows.exe`
- Filtre d'export : PCK + ZIP

### macOS (universal)
- Paquet : `infinite-arcana.macos.zip`
- Filtre d'export : DMG ou ZIP

### Web
- `index.html`, `index.js`, `index.pck`, `index.wasm`
- Filtre d'export : WebAssembly
- En-têtes CORS pour itch.io

## Icônes & métadonnées
- `icon.png` 256×256 (générique tarot)
- `icon.icns` macOS
- `icon.ico` Windows
- `product_name`: "The Infinite Arcana"
- `company_name`: "Gary Bourbier"
- `version`: "0.8.0-prototype"

## Fichier : `export_presets.cfg`
Format Godot 4.6, tous presets activés.

## Validation
```bash
godot --headless --export-release "Linux" build/linux/infinite-arcana
godot --headless --export-release "Web" build/web/index.html
# Binaires générés, lancables
```