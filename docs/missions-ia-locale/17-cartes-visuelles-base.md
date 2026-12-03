# Mission 17 — Cartes visuelles de base (placeholder art)
DUREE: 0.8
PREUVE: scripts/ia-modal.sh test

## Objectif
Remplacer les cartes texte-only par des visuels de base (SVG/programmatique) pour rendre le jeu jouable et lisible. Pas d'art final — placeholders propres.

## Spécifications visuelles

### Format carte
- Ratio standard tarot : **70×120 mm** → pixels : **280×480** (×4) ou **140×240** (×2)
- Coins arrondis (radius 8-12px)
- Bordure : 2px couleur selon rareté/type

### Design par type

#### Atouts (21 + Excuse)
- Fond : dégradé violet/or (#4B0082 → #DAA520)
- Grand numéro central (police serif, blanc, outline noir)
- Nom français : "Le Bateleur", "La Papesse"... "Le Monde", "L'Excuse"
- Petit symbole en coin (♢ pour atouts)
- **Excuse** : fond étoilé, symbole ☆, "L'Excuse" en bas

#### Couleurs (14 cartes × 4)
| Couleur | Fond | Symbole | Nom cartes |
|---------|------|---------|------------|
| Cœurs | Rouge dégradé (#C00 → #FF6B6B) | ♥ | As, 2-10, Valet, Cavalier, Dame, Roi |
| Carreaux | Rouge dégradé (#C00 → #FF6B6B) | ♦ | Idem |
| Piques | Bleu/noir dégradé (#1a1a2e → #16213e) | ♠ | Idem |
| Trèfles | Vert dégradé (#0B3D0B → #2E7D32) | ♣ | Idem |

#### Éléments communs
- Coin haut-gauche : rang (A, 2-10, V, C, D, R) + symbole petit
- Centre : grand symbole couleur (♥♦♠♣) ou illustration simple
- Coin bas-droite : rang inversé (lisible retournée)
- **Bouts** (Petit, 21, Excuse) : petit badge ★ doré en coin

### Implémentation technique (Godot)
```gdscript
# Option A : SVG générés par code (TextureRect + Shader)
# Option B : Atlas texture unique (plus performant)

# Recommandé : Atlas 4k (4096×4096) avec toutes 78 cartes
# Généré via script Python/Pillow ou dessinés à la main basiques
```

### Fichiers à créer
- `assets/cards/atlas_cards.png` (atlas unique)
- `assets/cards/card_definitions.json` (mapping card_id → region atlas)
- `scripts/ui/card_visual.gd` : `get_card_texture(card_id)` → TextureRect
- `scenes/main.tscn` : remplacer Label carte par CardVisual

### Placeholders acceptables
- Pas d'illustrations complexes
- Géométrie simple : cercles, losanges, cœurs vectoriels
- Typographie lisible (police système ou TTF incluse)
- Couleurs distinctes par famille

## Validation
- 78 cartes distinctes visibles en jeu
- Main 18-39 cartes lisible (pas de chevauchement illisible)
- Talon : dos de carte unifié (motif simple, dos symétrique)
- Animations pioche/replay utilisent visuels
- Poids atlas < 2 MB

## Note
> Art final (illustrations uniques par carte, style cohérent) = mission future post-gameplay-validation. Ici : **lisibilité + distinction rapide** seulement.