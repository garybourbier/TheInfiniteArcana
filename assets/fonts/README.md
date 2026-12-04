# Assets — polices

Polices système copiées localement pour garantir un rendu identique sur toutes
les plateformes d'export.

## Fichiers

| Fichier | Police | Usage |
|---------|--------|-------|
| `card_font.ttf` | DejaVu Sans **Bold** | Numéros d'atouts, rangs des cartes |
| `ui_font.ttf` | DejaVu Sans **Regular** | Interface (menus, journal, boutons) |

## Origine et régénération

Copiées depuis le système (Debian/Ubuntu : `/usr/share/fonts/TTF/`) :

```bash
cp /usr/share/fonts/TTF/DejaVuSans-Bold.ttf assets/fonts/card_font.ttf
cp /usr/share/fonts/TTF/DejaVuSans.ttf      assets/fonts/ui_font.ttf
```

Sur macOS ou Windows, utiliser un fichier DejaVu Sans équivalent ou la police
livrée avec Godot (`ThemeDB.fallback_font`), puis mettre à jour ce tableau.

## Utilisation (Godot)

```gdscript
var card_font := FontFile.new()
card_font.load_dynamic_font("res://assets/fonts/card_font.ttf")
var ui_font := FontFile.new()
ui_font.load_dynamic_font("res://assets/fonts/ui_font.ttf")
```

## Licences

- **DejaVu Sans** — dérivée de Bitstream Vera Fonts et Arev Fonts :
  Bitstream Vera Fonts Copyright © 2003 Bitstream, Inc. ; Arev Fonts
  Copyright © 2006 Tavmjong Bah. Licence permissive (Bitstream Vera License),
  autorisant la redistribution et la modification, y compris dans une
  application commerciale. Le fichier `LICENSE` de DejaVu n'étant pas embarqué
  ici, se référer à <https://dejavu-fonts.github.io/License.html>.
- Toute police de remplacement doit avoir une licence autorisant la
  redistribution dans le jeu (OFL, CC0, domaine public…) et être documentée
  dans ce fichier.
