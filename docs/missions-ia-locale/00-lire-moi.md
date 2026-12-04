# File de missions — prototype de gameplay

## But

Améliorer le jeu 2D jouable en s'appuyant sur les retours des donnes A1/A2/B.
Ces missions ne réintroduisent pas la vue FPS ni les graphismes finaux. Elles
ne codent pas les 200 modificateurs, personnages, reliques et boss.

## Lancement

Depuis la racine du dépôt :

```sh
scripts/ia-modal.sh status
scripts/ia-modal.sh test
scripts/ia-modal.sh modal-list
scripts/ia-modal.sh run 01
```

Une seule mission à la fois. Après son commit sur la branche `ia-locale/...`,
relis le diff et joue toi-même une donne avant de poursuivre. `scripts/ia-modal.sh
run next` lance la prochaine mission non marquée faite. Les preuves par mission
sont des commandes Godot qui échouent tant que la capacité demandée n'existe
pas ; ne marque pas une mission faite si sa preuve échoue.

## Modèle et garde-fou de coût

Le script IA local pilote déjà Modal et son service Ollama protégé. Modèle visé
sur le L40S : `qwen3-coder:30b` (Q4, environ 19 GB). Vérifie qu'il est présent
avec `scripts/ia-modal.sh modal-list` avant une mission ; le télécharger une
fois avec `scripts/ia-modal.sh modal-pull` si nécessaire.

Les missions (01-17) représentent environ **9,5 heures GPU d'estimation** si elles
utilisent toute leur durée : à environ 1,95 $/h, environ 18,50 $ de GPU brut,
plus CPU/mémoire. Ce ne sont pas des plafonds techniques. Modal applique le
crédit mensuel à l'espace de travail, partagé avec tes autres projets. Règle un budget
dur mensuel de 30 $ dans Modal ; le déploiement du script règle 3 minutes
d'inactivité et 3 heures maximum par conteneur. Vérifie le coût après chaque
mission.

| Mission | Durée max modèle | Preuve |
|---|---:|---|
| 01 — Donnes reproductibles | 0,6 h | `scripts/ia-modal.sh proof seed` |
| 02 — Difficulté IA | 0,9 h | `scripts/ia-modal.sh proof difficulty` |
| 03 — Tri de la main | 0,5 h | `scripts/ia-modal.sh proof sort` |
| 04 — Récapitulatif de donne | 0,6 h | `scripts/ia-modal.sh proof summary` |
| 05 — Journal de plis | 0,7 h | `scripts/ia-modal.sh proof log` |
| 06 — Simulateur d'équilibrage | 0,9 h | `scripts/ia-modal.sh proof benchmark` |
| 07 — Aide aux règles | 0,4 h | `scripts/ia-modal.sh proof help` |
| 08 — Revue gameplay finale | 0,6 h | `scripts/ia-modal.sh test` |
| 09 — Règles Mode B figées | 0,6 h | `scripts/ia-modal.sh proof seed` |
| 10 — IA Mode B difficile | 1,0 h | `scripts/ia-modal.sh proof difficulty` |
| 11 — UX Pioche visible | 0,8 h | `scripts/ia-modal.sh test` |
| 12 — Journal + Replay | 0,7 h | `scripts/ia-modal.sh proof log` |
| 13 — Benchmark Mode B | 0,9 h | `scripts/ia-modal.sh proof benchmark` |
| 14 — Aide règles in-game | 0,4 h | `scripts/ia-modal.sh proof help` |
| 15 — Récapitulatif amélioré | 0,6 h | `scripts/ia-modal.sh proof summary` |
| 16 — Tests finaux + validation | 0,6 h | `scripts/ia-modal.sh test` |
| 17 — Cartes visuelles de base | 0,8 h | `scripts/ia-modal.sh test` |

Les règles de duel restent celles de `docs/REGLES_DUEL.md`. Si une mission
semble nécessiter une nouvelle règle, l'agent doit proposer l'option et garder
la règle actuelle jusqu'à validation du joueur.
