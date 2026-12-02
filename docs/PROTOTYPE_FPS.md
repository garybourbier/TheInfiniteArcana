# Prototype FPS jouable minimal

## Objectif

Valider la lisibilité et le confort de manipulation d'une petite main de tarot
en vue subjective avant de produire le contenu de run. Une session doit
permettre de regarder la table, parcourir six cartes, en inspecter une,
la sélectionner, la déplacer dans l'espace de jeu et la poser.

## Périmètre

**Inclus :** une salle, une table, une caméra subjective fixe, deux mains
stylisées visibles, six cartes provisoires, éventail, survol, inspection,
sélection et pose sur la table.

**Exclus pour cette étape :** règles complètes, adversaire stratégique,
progression roguelike, modificateurs, reliques, boss, multijoueur et assets
finaux. Les six cartes sont des données de démonstration.

## Scènes

```text
scenes/
├── table/
│   ├── table.tscn              # scène racine, lumière, décor et table
│   └── table.gd                # orchestration du prototype
├── player/
│   ├── first_person_rig.tscn   # caméra et contrôleur de visée
│   └── first_person_rig.gd
├── hands/
│   ├── player_hands.tscn       # avant-bras stylisés et point d'attache
│   └── hand_fan.gd             # placement des cartes en éventail
└── cards/
    ├── card_3d.tscn            # carte manipulable (mesh + collision)
    └── card_3d.gd              # survol, inspection et sélection
```

Les chemins ci-dessus sont la cible d'architecture. Les scènes/scripts seront
ajoutés par petites étapes afin que chaque étape reste lançable dans Godot.

## Scripts et responsabilités

- `table.gd` : instancie la main de démonstration, reçoit la carte posée et
  gère le retour à l'état initial.
- `first_person_rig.gd` : déplacement limité du regard à la souris ; la caméra
  reste assise à la table, sans locomotion FPS dans ce prototype.
- `hand_fan.gd` : répartit les cartes en arc, déplace l'éventail et expose la
  carte active à l'inspection.
- `card_3d.gd` : état visuel, survol, sélection, prise en main et pose.
- `scripts/core/` : plus tard, règles pures sans dépendance aux nœuds ou à la
  caméra Godot.

## Contrôles proposés

| Action | Souris / clavier |
|---|---|
| Regarder autour de soi | Caméra fixe dans cette première tranche |
| Parcourir l'éventail | Molette ou `A` / `D` |
| Pointer une carte | Curseur |
| Inspecter une carte | Cliquer puis relâcher sans déplacer, ou `I` sur la sélection |
| Sélectionner une carte | Cliquer sur la carte |
| Déplacer la carte | Maintenir clic gauche et déplacer la souris |
| Poser sur la table | Relâcher dans la zone de jeu |
| Rendre une carte à la main | Relâcher hors de la zone de jeu |
| Libérer le curseur | `Échap` |

L'inspection rapproche la carte sélectionnée de la caméra. Une carte déplacée
au-delà de la zone de jeu revient dans l'éventail au relâchement.

## Étapes vérifiables

1. **Projet lançable** — ouvrir le projet et afficher une table éclairée, sans
   erreur de chargement.
2. **Caméra et mains** — vue subjective stable, mains visibles et curseur
   capturé/libéré proprement.
3. **Six cartes** — cartes lisibles, espacées en éventail et sélectionnables
   individuellement.
4. **Inspection** — la carte active vient au premier plan puis retourne à sa
   place sans changer l'ordre de la main.
5. **Manipulation** — une carte suit le pointeur dans une zone limitée et peut
   être reposée dans la main.
6. **Pose** — déposer une carte sur la table la fixe à un emplacement clair et
   laisse les autres cartes accessibles.
7. **Confort** — vérifier la lisibilité à 720p, la vitesse de souris et le
   comportement clavier ; ajuster l'arc avant d'essayer les mains de 18/39.

## Choix de présentation

Commencer avec des formes et symboles temporaires à fort contraste. Garder les
textures de face, le dos, les sons et les couleurs dans des ressources de thème
afin de pouvoir comparer dark fantasy, cyberpunk et fusion sans changer les
règles. Le rendu Compatibility et une caméra 3D conviennent à cette scène de
table stylisée ; le pixel art peut être appliqué aux textures et à l'interface
sans imposer un jeu entièrement en 2D.

