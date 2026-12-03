# Mission F8 — Assets placeholders organisés
PREUVE: test -d assets && ls assets/ | grep -q . && echo OK
MÉTHODE: docs/missions-agents/freebuff/0000-methode.md
DUREE: 0.3
TYPE: assets

## Objectif
Structure `assets/` propre avec placeholders documentés.

## Structure cible
```
assets/
├── cards/
│   ├── atlas_cards.png          # Atlas 78 cartes (mission 17)
│   ├── card_definitions.json    # Mapping id -> region
│   ├── card_back.png            # Dos carte unifié
│   └── README.md                # Format, génération
├── sounds/
│   ├── draw_player.ogg          # Pioche joueur
│   ├── draw_ai.ogg              # Pioche IA
│   ├── trick_win.ogg            # Pli gagné
│   ├── trick_lose.ogg           # Pli perdu
│   ├── talon_empty.ogg          # Talon vide
│   └── README.md                # Format, licence
├── fonts/
│   ├── card_font.ttf            # Polices cartes (mission 17)
│   ├── ui_font.ttf              # Police UI
│   └── README.md                # Licences
└── shaders/
    ├── card_hover.gdshader      # Effet survol
    ├── card_draw.gdshader       # Animation pioche
    └── README.md
```

## Placeholders acceptables
- Sons : générés (bfxr, sfxr) ou silence de 0,1 s
- Polices : copies locales de polices système (DejaVu Sans)
- Shaders : basiques (pas d'effets complexes)

## Validation
- `assets/` existe avec tous sous-dossiers
- README.md dans chaque dossier
- Poids total < 5 MB (placeholders)
- Chemins référencés dans code/exemples