# Règles du prototype de duel

## Référence et statut

Le jeu reprend le paquet français de 78 cartes, ses quatre couleurs de 14
cartes, ses 21 atouts numérotés et l'Excuse. Les valeurs sont stockées en
demi-points : As à 10 et atouts ordinaires = 0,5 ; Valet = 1,5 ; Cavalier =
2,5 ; Dame = 3,5 ; Roi, Petit, 21 et Excuse = 4,5. Le paquet complet vaut 91
points. Ces éléments viennent du [règlement de la Fédération française de
Tarot](https://www.fftarot.fr/assets/documents/ReglementFFT_DonnesLibres.pdf).

Le règlement fédéral couvre 3, 4 et 5 joueurs. Le 1 contre 1 d'Infinite Arcana
est une variante créée pour explorer le duel : aucune prétention de conformité
officielle. Les points sont simplement remportés par le gagnant du pli ; le
joueur qui pose l'Excuse garde ses 4,5 points, mais ne gagne pas le pli avec
cette carte. Pas d'enchères, de chien, de contrat, d'appel au Roi ni de primes
dans ce premier test.

## Règles partagées

1. Une partie est composée de plis à deux cartes.
2. Le gagnant d'un pli entame le suivant.
3. Si une couleur est demandée, on la fournit si possible.
4. Sans cette couleur, on coupe avec un atout si l'on en a un ; sinon on
   défausse librement.
5. Si un atout est demandé, on joue un atout si possible et on surcoupe si
   l'on a un atout supérieur ; sinon on joue un atout inférieur.
6. Un atout bat une carte de couleur ; entre deux cartes de même famille, le
   rang le plus élevé gagne.
7. L'Excuse ne peut pas remporter le pli. Elle est jouable à tout moment (entame, réponse, défausse).
   Elle dispense de fournir la couleur demandée et de couper à l'atout.
   Elle garde ses 4,5 points chez son propriétaire.
   Si les deux joueurs posent l'Excuse dans le même pli, le premier joueur gagne le pli.
8. La donne se termine quand les mains et, en mode B, le talon sont vides.
   Celui qui a remporté le plus de points gagne ; une égalité est possible.

## Règles du Mode B

1. Le talon contient 42 cartes (78 - 18 * 2).
2. Après chaque pli, le **gagnant du pli pioche en premier**.
3. Alternance du joueur entamant : donne 1, le joueur entame → donne 2, l'IA entame → donne 3, le joueur, etc.
4. Pioche : 2 cartes par pli jusqu'à épuisement du talon.
5. L'Excuse est jouable à tout moment (entame, réponse, défausse).
   Elle dispense de fournir la couleur demandée et de couper à l'atout.
   Elle garde ses 4,5 points chez son propriétaire.
   Si les deux joueurs posent l'Excuse dans le même pli, le premier joueur gagne le pli.

## Résumé des décisions

- L'Excuse est jouable à tout moment (entame, réponse, défausse).
  Elle dispense de fournir la couleur demandée et de couper à l'atout.
  Elle garde ses 4,5 points chez son propriétaire.
  Si les deux joueurs posent l'Excuse dans le même pli, le premier joueur gagne le pli.

- Ordre de pioche après chaque pli : le **gagnant du pli pioche en premier**.

- Premier entameur (alternance) : donne 1, le joueur entame → donne 2, l'IA entame → donne 3, le joueur, etc.

- Rythme de pioche : une pioche par joueur **après chaque pli** (pas après chaque carte).

## Résumé des décisions

- L'Excuse est jouable à tout moment (entame, réponse, défausse).
  Elle dispense de fournir la couleur demandée et de couper à l'atout.
  Elle garde ses 4,5 points chez son propriétaire.
  Si les deux joueurs posent l'Excuse dans le même pli, le premier joueur gagne le pli.

- Ordre de pioche après chaque pli : le **gagnant du pli pioche en premier**.

- Premier entameur (alternance) : donne 1, le joueur entame → donne 2, l'IA entame → donne 3, le joueur, etc.

- Rythme de pioche : une pioche par joueur **après chaque pli** (pas après chaque carte).

## Résumé des décisions

- L'Excuse est jouable à tout moment (entame, réponse, défausse).
  Elle dispense de fournir la couleur demandée et de couper à l'atout.
  Elle garde ses 4,5 points chez son propriétaire.
  Si les deux joueurs posent l'Excuse dans le même pli, le premier joueur gagne le pli.

- Ordre de pioche après chaque pli : le **gagnant du pli pioche en premier**.

- Premier entameur (alternance) : donne 1, le joueur entame → donne 2, l'IA entame → donne 3, le joueur, etc.

- Rythme de pioche : une pioche par joueur **après chaque pli** (pas après chaque carte).

## Résumé des décisions

- L'Excuse est jouable à tout moment (entame, réponse, défausse).
  Elle dispense de fournir la couleur demandée et de couper à l'atout.
  Elle garde ses 4,5 points chez son propriétaire.
  Si les deux joueurs posent l'Excuse dans le même pli, le premier joueur gagne le pli.

- Ordre de pioche après chaque pli : le **gagnant du pli pioche en premier**.

- Premier entameur (alternance) : donne 1, le joueur entame → donne 2, l'IA entame → donne 3, le joueur, etc.

- Rythme de pioche : une pioche par joueur **après chaque pli** (pas après chaque carte).

## Formats testés

**A1** prélève 36 cartes au hasard du paquet complet, puis en distribue 18 à
chaque joueur. Les 42 cartes restantes sont écartées pour cette donne.

**A2** distribue les 78 cartes, 39 à chaque joueur.

**B** distribue 18 cartes chacun, garde les 42 cartes restantes en talon, puis
fait piocher une carte à chaque joueur après chaque pli jusqu'à épuisement.
Les mains reviennent alors à 18 cartes et le duel continue jusqu'à la fin.

## Questions de gameplay à trancher après les essais

- L'Excuse garde-t-elle ses points chez son propriétaire comme actuellement,
  ou le duel doit-il reproduire l'échange d'une petite carte du tarot classique ?
- L'Excuse doit-elle pouvoir être jouée à tout moment (en dispensant de fournir
  ou couper, comme au tarot officiel) plutôt que seulement à l'entame ou en
  défausse ?
- A1 doit-il utiliser un sous-paquet construit, un échantillon aléatoire, ou une
  distribution avec un objectif de points adapté au sous-paquet ?
- A2 doit-il rester un duel de levées pur, ou intégrer une enchère/contrat ?
- B doit-il piocher après chaque pli, ou après chaque carte jouée ? Et en mode
  B, le gagnant du pli doit-il piocher en premier ou dans un ordre fixe (joueur
  puis IA) ?
- Qui entame le premier pli d'une donne (toujours le joueur, ou alternance /
  tirage au sort) ?
- Faut-il compter seulement les points, ou donner aussi une valeur aux plis,
  aux bouts et au contrôle des séries ?
