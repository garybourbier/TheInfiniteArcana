# Assets — polices

Polices système copiées localement pour garantir un rendu identique sur toutes
les plateformes d'export.

## Fichiers

| Fichier | Police | Écriture |
|---------|--------|----------|
| `card_font.ttf` | DejaVu Sans **Bold** | Numéros d'atouts, rangs des cartes |
| `ui_font.ttf` | DejaVu Sans **Regular** | Latin, cyrillique, grec (interface) |
| `NotoSansArabic-Regular.ttf` | Noto Sans Arabic | Arabe (ar, fa, ur — RTL) |
| `NotoSansHebrew-Regular.ttf` | Noto Sans Hebrew | Hébreu (he, RTL) |
| `NotoSansThai-Regular.ttf` | Noto Sans Thai | Thaï (th) |
| `NotoSansDevanagari-Regular.ttf` | Noto Sans Devanagari | Hindi (hi) |
| `NotoSansBengali-Regular.ttf` | Noto Sans Bengali | Bengali (bn) |
| `NotoSansGurmukhi-Regular.ttf` | Noto Sans Gurmukhi | Pendjabi (pa) |
| `NotoSansArmenian-Regular.ttf` | Noto Sans Armenian | Arménien (hy) |
| `NotoSansGeorgian-Regular.ttf` | Noto Sans Georgian | Géorgien (ka) |
| `NotoSansCJK-subset.ttf` | Noto Sans CJK (sous-ensemble) | Chinois, japonais (zh, ja), hangul (ko) |

Le choix police/langue est fait par `scripts/ui/fonts.gd` (écriture déduite du
code de langue, repli sur `ui_font.ttf`). `tests/a11y_i18n_test.gd` vérifie que
chaque caractère des 73 catalogues est rendu par la police de sa langue.

## Origine et régénération

Copiées depuis le système (Debian/Ubuntu : `/usr/share/fonts/TTF/`) :

```bash
cp /usr/share/fonts/TTF/DejaVuSans-Bold.ttf assets/fonts/card_font.ttf
cp /usr/share/fonts/TTF/DejaVuSans.ttf      assets/fonts/ui_font.ttf

# Noto (Debian/Ubuntu : fonts-noto-core, fonts-noto-cjk)
cp /usr/share/fonts/noto/NotoSansArabic-Regular.ttf     assets/fonts/
cp /usr/share/fonts/noto/NotoSansHebrew-Regular.ttf     assets/fonts/
cp /usr/share/fonts/noto/NotoSansThai-Regular.ttf       assets/fonts/
cp /usr/share/fonts/noto/NotoSansDevanagari-Regular.ttf assets/fonts/
cp /usr/share/fonts/noto/NotoSansBengali-Regular.ttf    assets/fonts/
cp /usr/share/fonts/noto/NotoSansGurmukhi-Regular.ttf   assets/fonts/
cp /usr/share/fonts/noto/NotoSansArmenian-Regular.ttf   assets/fonts/
cp /usr/share/fonts/noto/NotoSansGeorgian-Regular.ttf   assets/fonts/

# CJK : sous-ensemble des glyphes du catalogue (24 Ko au lieu de 18 Mo).
# Le texte se relit depuis tools/generate_translations.py (zh, ja, ko).
pyftsubset /usr/share/fonts/noto-cjk/NotoSansCJK-Regular.ttc --font-number=0 \
  --text="$(python3 -c "import importlib.util; s=importlib.util.spec_from_file_location('g','tools/generate_translations.py'); g=importlib.util.module_from_spec(s); s.loader.exec_module(g); print(''.join(sorted(set(''.join(''.join(g.CATALOG[c]) for c in ('zh','ja','ko'))))))")" \
  --output-file=assets/fonts/NotoSansCJK-subset.ttf --no-hinting --desubroutinize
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
- **Noto Sans** (Arabic, Hebrew, Thai, Devanagari, Bengali, Gurmukhi,
  Armenian, Georgian, CJK) — Copyright © Google Inc., licence SIL Open Font
  License 1.1 (<https://openfontlicense.org/>), qui autorise la redistribution
  et l'embarquement dans une application commerciale.
- Toute police de remplacement doit avoir une licence autorisant la
  redistribution dans le jeu (OFL, CC0, domaine public…) et être documentée
  dans ce fichier.
