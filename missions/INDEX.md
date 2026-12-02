# Pack de missions — prototype FPS

Exécuter les missions **dans l'ordre**, une seule à la fois, depuis la racine
du dépôt. Coller à Qwen Code le contenu du fichier de mission correspondant.
Après chaque mission : examiner le diff, vérifier les critères, demander un
commit local, puis noter les heures GPU réelles. Ne pas lancer la mission
suivante si la précédente n'est pas validée.

## Cible du pack

Livrer une tranche jouable et présentable : table 3D à la première personne,
mains visibles, six cartes lisibles en éventail, navigation, inspection,
sélection, déplacement et pose/reprise de cartes. La direction reste dark
fantasy, avec un thème cyberpunk de démonstration ; les règles de tarot et le
contenu des runs restent hors périmètre.

## Missions et budget GPU maximal

| # | Mission | GPUh |
|---|---|---:|
| 00 | Audit et environnement de travail | 1,0 |
| 01 | Stabiliser le lancement et les scènes | 1,5 |
| 02 | Caméra subjective et contrôles | 2,0 |
| 03 | Main 3D et éventail lisible | 2,5 |
| 04 | Inspection et sélection | 2,0 |
| 05 | Glisser, poser, reprendre | 3,0 |
| 06 | Thèmes de présentation | 2,5 |
| 07 | Qualité, ergonomie et performances | 2,5 |
| 08 | Validation automatisée et anti-régression | 3,0 |
| 09 | Revue intégrée et corrections ciblées | 2,0 |
| 10 | Documentation et livraison | 1,5 |
|  | **Missions planifiées** | **23,5** |
|  | **Réserve** | **6,5** |

Les GPUh sont une enveloppe de consommation du modèle, pas une promesse de
durée de développement. Godot et les vérifications locales ne doivent pas
laisser l'endpoint GPU actif pendant les pauses.

## Ordre et fichiers

- `00_AUDIT.md`
- `01_LANCEMENT.md`
- `02_CAMERA.md`
- `03_MAIN_EVENTAIL.md`
- `04_INSPECTION_SELECTION.md`
- `05_GLISSER_POSER.md`
- `06_THEMES.md`
- `07_QUALITE_PERFORMANCES.md`
- `08_VALIDATION.md`
- `09_REVUE_INTEGREE.md`
- `10_LIVRAISON.md`

## Instructions globales à donner avant la première mission

Lis `README.md`, `docs/PROTOTYPE_FPS.md`, `docs/ROADMAP.md`, `modal/README.md`
et le fichier de mission actif. Travaille uniquement dans le périmètre de la
mission. Avant de modifier, inspecte le projet et son état Git. Préserve la
licence propriétaire, ne télécharge ni ne copie d'assets tiers, n'invente pas
de règles de tarot finales et n'ajoute pas les 200 modificateurs, personnages,
reliques ou boss. Ne publie rien et ne pousse aucun remote. Pour chaque
changement, lance les vérifications pertinentes, rapporte leur sortie, relis
le diff, puis crée un commit local avec un message décrivant la mission. Si un
critère échoue, corrige-le dans la mission courante ou explique précisément le
blocage sans masquer les erreurs.

