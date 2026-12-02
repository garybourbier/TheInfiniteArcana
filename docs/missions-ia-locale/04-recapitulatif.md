# Mission 04 — Récapitulatif d'une donne
DUREE: 0.6
PREUVE: scripts/ia-modal.sh proof summary

À la fin d'une donne, affiche un écran de résultat avec mode, graine, score de
chaque joueur, nombre de plis gagnés, points par famille, bouts capturés,
Excuse et vainqueur. Les nombres doivent se réconcilier avec tous les points
du paquet actif ; en A1, utilise uniquement les 36 cartes tirées.

Ajoute une méthode `summary()` au moteur pour produire les mêmes données
indépendamment de l'interface. Complète `tests/proofs/test_match_summary.gd`
et vérifie aussi un résultat égal.

N'applique pas les seuils de contrat du tarot à 3–5 joueurs à ce duel : il
reste actuellement au score majoritaire simple.
