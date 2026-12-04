# Mission 13 — Benchmark Mode B (seeds fixes)

## Objectif
Produire un benchmark fixe pour le Mode B avec des graines spécifiques.

## Décisions
- Utiliser la graine `20261202` pour les tests.
- Exécuter 100 parties par mode.
- Générer un CSV avec les statistiques de performance.

## Fichiers à modifier
- `scripts/tools/run_benchmark.gd` : Ajouter le benchmark Mode B

## Validation
- Lancer `godot --headless --script scripts/tools/run_benchmark.gd`
- Vérifier que le CSV contient les résultats pour A1, A2 et B.