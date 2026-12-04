# Assets — cartes

Placeholders de la mission 17 : lisibilité et distinction rapide des 78 cartes,
pas d'art final. Tous les fichiers sont générés programmatiquement (Python +
Pillow) et peuvent être remplacés sans toucher au code.

## Fichiers

| Fichier | Rôle |
|---------|------|
| `atlas_cards.png` | Atlas unique des 78 cartes (1820×1440 px) |
| `card_back.png` | Dos de carte unifié, motif symétrique (140×240 px) |
| `card_definitions.json` | Définitions des cartes + régions de l'atlas |

## Format de l'atlas

- grille de **13 colonnes × 6 lignes**, une cellule par carte ;
- cellule de **140×240 px** (ratio tarot 70×120 mm, facteur ×2) ;
- l'identifiant de carte `id` (0–77) occupe la cellule
  `(id % 13, id // 13)`, soit l'origine `(x = (id % 13) * 140, y = (id // 13) * 240)` ;
- ordre des identifiants : atouts 0–21, puis Cœurs 22–35, Carreaux 36–49,
  Piques 50–63, Trèfles 64–77 ;
- **cet `id` est l'indice d'atlas, pas l'ordre interne de `TarotDeck.create_deck()`**
  (Piques, Cœurs, Carreaux, Trèfles, atouts, Excuse). Le passage de l'identifiant
  de carte (`spades_01`, `trump_01`, `excuse`…) vers cet indice reste à écrire
  dans `scripts/ui/card_visual.gd` (mission 17) ;
- couleurs : atouts violet → or, Cœurs/Carreaux rouge, Piques bleu nuit,
  Trèfles vert ; symbole de couleur et rang affichés en grand.

## `card_definitions.json`

```json
{
  "atlas": {
    "file": "atlas_cards.png",
    "columns": 13,
    "rows": 6,
    "cell_width": 140,
    "cell_height": 240,
    "image_width": 1820,
    "image_height": 1440
  },
  "cards": {
    "0": {
      "name": "Le Bateleur",
      "type": "major_arcana",
      "suit": "major",
      "atlas": { "x": 0, "y": 0, "w": 140, "h": 240 }
    }
  }
}
```

`type` vaut `major_arcana`, `court` ou `number` ; `suit` vaut `major`,
`hearts`, `diamonds`, `spades` ou `clubs`. La région `atlas` donne directement
le rectangle à découper dans l'image.

## Utilisation (Godot)

```gdscript
const CARD_DEFINITIONS := "res://assets/cards/card_definitions.json"
const ATLAS := preload("res://assets/cards/atlas_cards.png")

func get_card_region(card_id: int) -> Rect2:
    var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(CARD_DEFINITIONS))
    var region: Dictionary = data["cards"][str(card_id)]["atlas"]
    return Rect2(region["x"], region["y"], region["w"], region["h"])
```

## Régénération des placeholders

```bash
python3 - <<'PY'
import json
from PIL import Image, ImageDraw, ImageFont

CELL_W, CELL_H, COLS = 140, 240, 13
COLORS = {"major": (75, 0, 130), "hearts": (192, 0, 0), "diamonds": (192, 0, 0),
          "spades": (26, 26, 46), "clubs": (11, 61, 11)}
with open("assets/cards/card_definitions.json", encoding="utf-8") as f:
    cards = json.load(f)["cards"]
atlas = Image.new("RGB", (CELL_W * COLS, CELL_H * 6))
d = ImageDraw.Draw(atlas)
font = ImageFont.truetype("/usr/share/fonts/TTF/DejaVuSans-Bold.ttf", 48)
for key, card in cards.items():
    cid = int(key)
    x, y = (cid % COLS) * CELL_W, (cid // COLS) * CELL_H
    d.rectangle([x, y, x + CELL_W - 1, y + CELL_H - 1], fill=COLORS[card["suit"]])
    label = str(cid) if card["type"] == "major_arcana" else card["name"].split()[0]
    d.text((x + CELL_W / 2, y + CELL_H / 2), label, font=font, fill="white", anchor="mm")
atlas.save("assets/cards/atlas_cards.png", optimize=True)
PY
```

## Remplacement

L'atlas définitif (illustrations uniques, style cohérent) est prévu par la
mission 17 post-validation du gameplay. Conserver la grille et le schéma JSON
pour que le code n'ait pas à changer.
