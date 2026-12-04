# Export — The Infinite Arcana

Presets définis dans `export_presets.cfg` (Godot 4.6.3). Les binaires sont générés dans `build/`, un dossier ignoré par Git.

## Presets

| Preset  | Cible        | Sortie                                          | PCK                          |
| ------- | ------------ | ----------------------------------------------- | ---------------------------- |
| Linux   | x86_64       | `build/linux/infinite-arcana.linux.x86_64`       | séparé (`.pck`), distribué en ZIP |
| Windows | x86_64       | `build/windows/infinite-arcana.windows.exe`      | séparé (`.pck`), distribué en ZIP |
| macOS   | universal    | `build/macos/infinite-arcana.macos.zip`         | intégré dans le `.app`       |
| Web     | WebAssembly  | `build/web/index.html`, `.js`, `.pck`, `.wasm`   | `index.pck`                  |

Métadonnées : `product_name` = « The Infinite Arcana », `company_name` = « Gary Bourbier »,
version = `0.8.0-prototype`, icônes `icon.png` (256×256), `icon.ico` (Windows), `icon.icns` (macOS).

## Commandes

```bash
GODOT="${GODOT_BIN:-.tools/godot}"
export XDG_DATA_HOME="$PWD/.godot-user-data" XDG_CONFIG_HOME="$PWD/.godot-config"

$GODOT --headless --path . --export-release "Linux"   build/linux/infinite-arcana.linux.x86_64
$GODOT --headless --path . --export-release "Windows" build/windows/infinite-arcana.windows.exe
$GODOT --headless --path . --export-release "macOS"   build/macos/infinite-arcana.macos.zip
$GODOT --headless --path . --export-release "Web"     build/web/index.html
```

Conditionnement ZIP (Linux et Windows, PCK non intégré) :

```bash
cd build/linux   && zip -r ../infinite-arcana-linux.zip   .   && cd ../..
cd build/windows && zip -r ../infinite-arcana-windows.zip .   && cd ../..
```

## Web et itch.io

`variant/thread_support=false` : le build est mono-thread, donc aucun en-tête
`Cross-Origin-Opener-Policy` / `Cross-Origin-Embedder-Policy` n'est requis pour que
`index.wasm` s'initialise. Aucun `SharedArrayBuffer` n'est utilisé.

Sur itch.io : téléverser `index.html`, `index.js`, `index.pck` et `index.wasm` dans un même
projet, puce « This file will be played in the browser » cochée.

Pour un hébergement autonome, servir ces en-têtes (compatibilité CORS + isolation si
`thread_support` est réactivé plus tard) :

```nginx
location / {
  add_header Access-Control-Allow-Origin "*";
  add_header Cross-Origin-Opener-Policy "same-origin";
  add_header Cross-Origin-Embedder-Policy "require-corp";
  add_header Cross-Origin-Resource-Policy "cross-origin";
  types { application/wasm wasm; }
}
```

Équivalent Netlify/Vercel (`_headers` à la racine du site) :

```
/*
  Access-Control-Allow-Origin: *
  Cross-Origin-Opener-Policy: same-origin
  Cross-Origin-Embedder-Policy: require-corp
  Cross-Origin-Resource-Policy: cross-origin
```

`MIME` correct obligatoire : `index.wasm` → `application/wasm`.
