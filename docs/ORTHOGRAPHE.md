# Relevé orthographe et grammaire (mission 0009)

Relecture des textes français du dépôt : documentation, README, commentaires et
chaînes d'interface des scripts, textes des scènes, fiches de mission des deux
dossiers (`docs/missions-ia-locale/`, `docs/missions-freebuff/` et
`docs/missions-agents/freebuff/`).

## Outils

- `languagetool` : absent de la machine, aucune vérification automatique n'a pu
  être lancée ;
- `hunspell` : présent, mais sans dictionnaire `fr_FR` installé ;
- `cspell` : non installé (`npx` disponible) ; son dictionnaire français reste
  partiel sur le vocabulaire du tarot.

La relecture a donc été **manuelle**, en suivant les catégories de la fiche
(accents, accords, ponctuation, homophones, anglicismes évitables).

## Corrections appliquées

### Documentation générale

| Fichier | Avant | Après |
| --- | --- | --- |
| `docs/API.md` | « l'As vaut `10` » (contredit la suite du fichier : As = `1`) | « les cartes de l'As à 10 valent `1` » |
| `docs/export.md` | « Binaires générés dans `build/`, ignoré par Git » | « ignorés par Git » (accord) |
| `docs/export.md` | « uploader `index.html`… » | « téléverser `index.html`… » (anglicisme) |
| `docs/REGLES_DUEL.md` (× 3) | « Donne 1 : Joueur entame → Donne 2 : IA entame » | « donne 1, le joueur entame → donne 2, l'IA entame » (majuscules et ponctuation) |
| `docs/REGLES_DUEL.md` (× 2) et `18-revision-finale.md` | « Rythme de pioche : Une pioche par joueur » | « Rythme de pioche : une pioche par joueur » (minuscule après deux-points) |

### Scripts

| Fichier | Avant | Après |
| --- | --- | --- |
| `scripts/ui/game_controller.gd` | « couper si l'on est chicane » | « couper si l'on n'a pas la couleur » |
| `scripts/core/tarot_rules.gd` | « Fin de donne : On connaît presque tout. » | « Fin de donne : on connaît presque tout. » (minuscule après deux-points) |

### Fiches de mission

| Fichier | Avant | Après |
| --- | --- | --- |
| `docs/missions-freebuff/F5-tests-unitaires.md` | « Fourniture obligatoire : » suivi d'une phrase en caractères chinois | « uniquement les cartes de la même couleur » |
| idem | « bonnes tailles mains, talon » | « bonnes tailles de main et de talon » |
| idem | « même seed = même distribution », « Play full game sans crash » | « même graine = même distribution », « Partie complète jouée sans plantage » |
| `docs/missions-ia-locale/10-ia-mode-b-difficile.md` | « > 60% winrate vs IA normale » | « > 60 % de victoires contre l'IA normale » |
| `docs/missions-ia-locale/13-benchmark-mode-b.md` | « des graine spécifiques » | « des graines spécifiques » (accord) |
| `docs/missions-ia-locale/14-aide-regles.md` | « tableau points (As=4.5, Roi=4.5, …, As=0.5) » | « tableau des points (Roi = 4,5 ; Dame = 3,5 ; Cavalier = 2,5 ; Valet = 1,5 ; As à 10 = 0,5) » |
| `docs/missions-ia-locale/17-cartes-visuelles-base.md` | « Bouts (As, 21, Excuse) » | « Bouts (Petit, 21, Excuse) » |
| `docs/missions-ia-locale/18-revision-finale.md` | « Donne 1 : Joueur entame → … » | « donne 1, le joueur entame → … » |
| `docs/…/0001` et `F1` | « Nettoyage repo pour distribution », « builds locaux » | « Nettoyage du dépôt pour distribution », « compilations locales » |
| `docs/…/0002` et `F2` | « contre IA », « Cloner repo » | « contre une IA », « Cloner le dépôt » |
| `docs/…/0003` et `F3` | « retraçant missions 01-17 » | « retraçant les missions 01 à 17 » |
| `docs/…/0004` et `F4` | « Fichier cible: » | « Fichier cible : » |
| `docs/…/0006` et `F6` | « Binary: », « Export filter: », « Bundle: », « Headers CORS », « Fichier: » | « Binaire : », « Filtre d'export : », « Paquet : », « En-têtes CORS », « Fichier : » |
| `docs/…/0007` et `F7` | « Fichier: » | « Fichier : » |
| `docs/…/0008` et `F8` | « silence 0.1s », « Fonts : système » | « silence de 0,1 s », « Polices : copies locales de polices système » |
| `docs/…/0010` et `F10` | « Script: », « Accepter args: » | « Script : », « Accepter les arguments : » |

## Points vérifiés sans correction

- Accents et cédilles : aucun mot déaccentué détecté dans les textes relus
  (`donne`, `plis`, `bouts`, `Excuse`, `couleur`, `talon`, `graine`).
- Homophones `a/à`, `et/est`, `ou/où`, `son/sont`, `ce/se` : aucun emploi fautif
  relevé.
- Accords des participes et des adjectifs : seule l'erreur de `docs/export.md`
  (« ignoré » pour « binaires ») a été trouvée.
- Majuscules après deux-points : toutes les occurrences fautives relevées ont
  été ramenées en minuscule (`tarot_rules.gd`, `REGLES_DUEL.md`,
  `18-revision-finale.md`) ; les puces de type « **Libellé** : texte » des fiches
  gardent leur majuscule initiale, usage admis en début de puce.
- Espace avant deux-points : les libellés rédigés à l'anglaise (« Fichier: »,
  « Script: », « Accepter args: ») ont été mis au format français ; les
  deux-points internes aux blocs de code et aux extraits de script n'ont pas été
  touchés.
- Ponctuation double (`: ; ! ?`) : une espace précède déjà chaque signe dans les
  textes français. Aucune conversion massive en espace insécable (U+00A0) n'a
  été faite : le diff aurait touché des centaines de lignes sans changer la
  lecture, et casserait les recherches textuelles.
- Anglicismes : `benchmark`, `headless`, `presets`, `shader`, `seed` (comme
  identifiant de code), `commit` et `artifact` sont conservés — ce sont des
  termes techniques imposés par les outils ou par le nom des fichiers et des
  clés de données. Les anglicismes évitables (`uploader`, `repo`, `winrate`,
  `crash`, `Play full game`) ont été remplacés.
- Chaînes d'interface de `game_controller.gd` : relecture complète (titre, aide
  aux règles, messages de tour, récapitulatif, journal) ; aucune faute restante
  détectée.
- Scènes `scenes/main.tscn` et `scenes/cards/card_placeholder.tscn` : aucun
  texte affiché, rien à corriger.

## Points signalés, hors périmètre de cette mission

Ces défauts ne sont pas orthographiques ; ils sont laissés en l'état mais
méritent une fiche dédiée.

1. `docs/REGLES_DUEL.md` contient **deux fois** la section « Résumé des
   décisions », à l'identique.
2. La section « Questions de gameplay à trancher » du même fichier est
   obsolète : l'Excuse, l'ordre de pioche et l'alternance de l'entameur y sont
   encore présentés comme ouverts alors que la mission 09 les a figés.
3. `docs/DECISIONS_DE_REGLES_OUVERTES.md` liste encore des points tranchés
   (Excuse, ordre de pioche, premier entameur).
4. `docs/missions-ia-locale/14-aide-regles.md` annonce des raccourcis
   (`Espace`, flèches) absents du contrôleur, qui utilise F1/H, T, J et Échap.
5. `docs/missions-freebuff/F10` et `docs/missions-agents/freebuff/0010`
   décrivent `scripts/benchmark_local.sh`, qui n'existe pas ; le benchmark passe
   par `scripts/ia-modal.sh benchmark`.
6. `scripts/core/tarot_game.gd` : l'alternance de l'entameur ne peut jamais
   désigner l'IA, `trick_number` étant remis à `0` juste avant le calcul de
   `leader`.
7. Les exemples de `docs/missions-ia-locale/16-tests-finaux.md` utilisent
   `setup_mode_b()` et `play_trick()`, qui n'existent pas dans l'API réelle
   (`start_game_with_seed()` et `play_card()`).
8. Les fiches `docs/missions-freebuff/F1` à `F10` doublent les fiches
   `docs/missions-agents/freebuff/0001` à `0010`, avec des divergences de
   contenu (F5 corrigée ici, 0005 l'était déjà).

## Limites

- Aucun correcteur automatique français n'était disponible : la validation
  repose sur une relecture humaine, pas sur un « 0 faute » mesuré par outil.
- Les fichiers générés ou techniques (`export_presets.cfg`, `.github/workflows`,
  `LICENSE.md`) n'ont pas été modifiés : leurs libellés sont imposés par Godot,
  GitHub Actions ou le format Keep a Changelog.
- Aucun changement fonctionnel : seules des chaînes affichées et des
  commentaires ont été modifiés dans les scripts.
