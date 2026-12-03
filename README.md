# The Infinite Arcana — prototype de gameplay

Prototype 2D jouable pour valider la boucle de duel avant de produire les
graphismes. Godot 4.6, jeu de cartes français de 78 cartes, main de 18 ou 39
cartes selon le mode, plis contre une IA de base.

## Lancer

Ouvre `project.godot` dans Godot 4.6 et lance le projet. Choisis A1, A2 ou B en
haut de l'écran, puis clique sur une carte non grisée pour la jouer. Les cartes
illégales sont grisées ; la souris permet de faire défiler les grandes mains.
Le bouton de mode recommence une donne.

Sans interface graphique, les tests se lancent avec :

```sh
scripts/ia-modal.sh test
```

## Comparer les variantes (simulateur local)

Pour simuler 100 donnes seedées dans A1, A2 et B sans interface graphique,
sans GPU et sans Modal (sortie CSV reproductible à graine) :

```sh
scripts/ia-modal.sh benchmark 100 20261202
```

Colonnes produites : `mode`, `seed_start`, `games`, `avg_tricks`,
`avg_player_points`, `avg_ai_points`, `ties_percent`, `avg_player_bouts`,
`avg_ai_bouts`, `avg_duration_ms`.

Mesures brutes observées sur `benchmark 100 20261202` :
- **A1** : 18,00 plis, 20,83 vs 22,07 pts, 3,00 % d'égalités, 0,71 vs 0,90 bouts ;
- **A2** : 39,00 plis, 46,39 vs 44,61 pts, 2,00 % d'égalités, 1,59 vs 1,41 bouts ;
- **B** : 39,00 plis, 44,89 vs 46,11 pts, 3,00 % d'égalités, 1,43 vs 1,57 bouts.

Limites : le simulateur oppose deux IA « normales » heuristiques simples
(`TarotRules.ai_choose_index`, sans mémoire des plis ni stratégie d'atout
avancée) et le joueur 1 entame toujours le premier pli. Ces mesures brutes ne
permettent pas à elles seules de conclure qu'une variante est équilibrée.

## Les trois variantes à comparer

- **A1** : duel court : 18 cartes par joueur ; 36 cartes tirées au hasard dans
  le paquet, les 42 autres restent hors de la donne.
- **A2** : duel complet : 39 cartes par joueur ; les 78 cartes sont distribuées.
- **B** : 18 cartes initiales chacun ; après chaque pli, chaque joueur pioche
  une carte jusqu'à épuisement du talon. Cela donne 39 plis par donne.

Les règles du duel sont des hypothèses de prototype, décrites dans
[`docs/REGLES_DUEL.md`](docs/REGLES_DUEL.md). Le tarot français officiel se joue
à 3–5 joueurs ; ces formats 1 contre 1 sont donc des variantes maison à tester,
pas une reproduction du règlement officiel. Le jeu utilise tout de même la
structure et les valeurs de cartes françaises.

Chaque donne affiche sa graine. « Nouvelle donne » en tire une autre ;
« Rejouer cette graine » reproduit la donne dans le même mode. Tu peux aussi
saisir une graine entière et comparer la même distribution entre A1, A2 et B.

## Jouabilité actuelle

- paquet logique complet, couleurs, atouts, bouts et valeur de score ;
- obligation de fournir la couleur, couper si l'on n'a pas la couleur,
  surcouper à l'atout si possible ;
- résolution des plis et total des points ;
- adversaire IA simple qui joue légalement ;
- donne complète jouable dans les trois modes.

Il n'y a pas encore de construction de deck, reliques, personnages, boss,
modificateurs, multijoueur ou illustrations finales. Ce prototype sert à
évaluer les règles et le rythme.

## IA / Modal

Le projet réutilise le script déjà présent sur ta machine :
`~/bin/ai gpu-cloud modal ...`. Aucun serveur ni secret Modal n'est dupliqué
dans ce dépôt. La commande projet est [`scripts/ia-modal.sh`](scripts/ia-modal.sh) ;
les missions séquentielles sont dans `docs/missions-ia-locale/`.

Modèle conseillé : `qwen3-coder:30b` sur le L40S Modal déjà utilisé par ton
orchestrateur. Le modèle Ollama fait environ 19 GB en Q4 et est conçu pour les
tâches agentiques de code. Il se charge ainsi dans les 48 GB du L40S. Le script
ne lit ni n'affiche tes jetons ; la configuration reste dans
`~/ai-orchestrator/state/modal-ollama.env`.

Les 30 $ sont un crédit mensuel, pas 30 heures réservées. Le tarif affiché par
Modal pour L40S est actuellement d'environ 1,95 $/h, soit environ 15 heures GPU
brutes si aucun autre coût n'est compté. Le CPU, la mémoire et les autres
projets du workspace consomment aussi le crédit. Les missions ci-dessus sont
estimées à 5,2 heures GPU au maximum théorique (environ 10,15 $ de GPU seul) ;
ce sont des estimations, pas des limites techniques. Avant usage, vérifie le
budget mensuel dur de 30 $ dans le workspace Modal : ce plafond couvre tous ses
projets et ne se règle pas depuis ce dépôt. Le déploiement demandé par le script
est configuré pour arrêter un conteneur après 3 heures et réduire après
3 minutes d'inactivité ; une mission n'est jamais lancée automatiquement.

## Licence

Le code du projet reste propriétaire. Les poids du modèle et leurs licences
restent soumis à la licence du fournisseur ; le modèle n'est pas ajouté au dépôt.
