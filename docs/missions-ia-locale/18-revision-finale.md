# Mission 18 — Révision finale

## Objectif
Vérifier que toutes les fonctionnalités sont correctement implémentées et que le projet est prêt à être livré.

## Tâches
1. Vérification de l'intégrité des règles du Mode B
2. Test manuel de 10 parties complètes en Mode B
3. Validation de tous les tests unitaires
4. Revue finale des documents et code
5. Mise à jour de la roadmap

## Validation
- Tous les tests passent (`scripts/ia-modal.sh test`)
- 10 parties manuelles en Mode B réussies
- Aucune erreur dans le code
- Documents cohérents et complets

## Résumé des décisions prises

- L'Excuse est jouable à tout moment (entame, réponse, défausse).
  Elle dispense de fournir la couleur demandée et de couper à l'atout.
  Elle garde ses 4,5 points chez son propriétaire.
  Si les deux joueurs posent l'Excuse dans le même pli, le premier joueur gagne le pli.

- Ordre de pioche après chaque pli : le **gagnant du pli pioche en premier**.

- Premier entameur (alternance) : donne 1, le joueur entame → donne 2, l'IA entame → donne 3, le joueur, etc.

- Rythme de pioche : une pioche par joueur **après chaque pli** (pas après chaque carte).