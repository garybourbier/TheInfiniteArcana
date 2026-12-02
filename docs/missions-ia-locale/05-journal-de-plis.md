# Mission 05 — Journal consultable des plis
DUREE: 0.7
PREUVE: scripts/ia-modal.sh proof log

Conserve un historique structuré de chaque pli : numéro, joueur qui entame,
deux cartes jouées, gagnant, points obtenus et score après résolution. Ajoute
un panneau repliable que le joueur peut consulter en cours de partie et après
la donne.

Le journal ne doit afficher que les cartes déjà jouées ; il ne doit jamais
révéler la main cachée de l'IA. Offre une exportation JSON locale optionnelle
pour comparer des donnes, sans réseau ni compte utilisateur.
