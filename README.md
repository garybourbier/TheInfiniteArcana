# The Infinite Arcana

Prototype de jeu de tarot roguelike en vue subjective, sous Godot 4.6.

## Direction du prototype

- Vue à la première personne autour d'une table de jeu.
- Main 3D de six cartes, présentée en éventail.
- Inspection rapprochée, sélection, déplacement et pose d'une carte.
- Présentation dark fantasy en pixel art comme thème de départ ; cyberpunk et
  fusion restent des thèmes visuels interchangeables à explorer ensuite.
- Les règles et données du jeu restent séparées de la présentation Godot.

Le prototype ne contient pas encore le moteur complet du tarot, le multijoueur,
les reliques, les modificateurs, ni les 22 combats de boss.

## Ouvrir le projet

1. Installer Godot 4.6 (édition standard, sans module C# nécessaire).
2. Ouvrir `project.godot` dans Godot.
3. La scène de démarrage et les étapes de construction sont décrites dans
   [`docs/PROTOTYPE_FPS.md`](docs/PROTOTYPE_FPS.md).

## Arborescence

```text
scenes/       scènes Godot du prototype FPS
scripts/      interaction FPS, cartes et données de règles
data/         définitions de cartes et thèmes
docs/         architecture, contrôles et feuille de route
assets/       ressources originales (aucun asset tiers inclus)
```

## Licence

Code et documents : licence propriétaire, droits commerciaux réservés. Aucun
droit d'exploitation n'est accordé sans autorisation écrite. Voir
[`LICENSE.md`](LICENSE.md). Les futurs assets tiers devront être accompagnés de
leurs licences et mentions respectives.

