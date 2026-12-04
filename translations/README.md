# Traductions — The Infinite Arcana

Catalogues `.po` des langues déclarées dans `project.godot`
(`internationalization/locale/list`), générés par
`tools/generate_translations.py` :

```bash
python3 tools/generate_translations.py
```

## Portée du catalogue

La source est le français : la chaîne passée à `tr()` est le `msgid`. Le
catalogue couvre six libellés du chrome de l'interface :

| msgid | usage |
|-------|-------|
| `Nouvelle donne` | bouton de nouvelle donne (barre de graine et bilan) |
| `Rejouer cette graine` | rejouer la graine courante |
| `Trier la main` | tri de la main (raccourci T) |
| `Journal des plis` | journal des plis déjà joués (raccourci J) |
| `Aide règles` | fenêtre d'aide (raccourci F1/H) |
| `Fermer` | fermeture de la fenêtre du journal |

`carte` / `cartes` porte les formes plurielles CLDR de `en`, `fr`, `ru`, `ar`
et `pl` (les cinq langues dont la suite vérifie réellement les catégories).

## Ce qui reste en français

Le texte long des règles (`rules_help_text()`), le récapitulatif de donne, le
journal des plis et les descriptions de mode sont encore écrits en français
dans `scripts/ui/game_controller.gd` : leur traduction demande une relecture
des règles par langue, pas seulement un remplacement de libellés. Les appels
`tr()` sont déjà en place là où les libellés sont traduits ; une entrée absente
d'un `.po` retombe sur le français (donc jamais de clé brute à l'écran).

## Complétude

La fiche de mission annonce 72 langues mais énumère 73 codes ; ce sont les 73
qui sont générés et vérifiés. Les traductions sont des rédactions de première
passe : les langues peu dotées (oc, wa, fy, br, co, sc, vec, grc, non…) et les
scripts non latins méritent une relecture par un locuteur natif avant une
sortie commerciale.
