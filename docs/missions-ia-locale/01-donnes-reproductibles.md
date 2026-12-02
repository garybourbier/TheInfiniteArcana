# Mission 01 — Donnes reproductibles
DUREE: 0.6
PREUVE: scripts/ia-modal.sh proof seed

Ajoute une graine explicite au mélange pour rejouer exactement une donne. La
graine doit pouvoir être choisie dans l'interface, réutilisée par A1, A2 et B,
et montrée pendant la partie. Garde un bouton « nouvelle donne » qui en crée
une nouvelle et permet aussi de rejouer la même graine.

Complète le test `tests/proofs/test_seeded_deals.gd` si nécessaire. Même mode +
même graine doit produire le même ordre de paquet, mêmes mains et mêmes plis
contre la même version de l'IA. Des graines différentes doivent normalement
produire des donnes différentes.

N'ajoute aucun effet ou règle de scoring. Lance `scripts/ia-modal.sh test` et
la preuve dédiée. Documente la commande de rejeu dans le README.
