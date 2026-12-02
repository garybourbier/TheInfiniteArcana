# Mission 02 — Difficulté de l'adversaire
DUREE: 0.9
PREUVE: scripts/ia-modal.sh proof difficulty

Ajoute trois choix d'IA : facile, normale et difficile. Chaque niveau doit
respecter strictement les coups légaux. Facile choisit simplement parmi les
coups légaux ; normal conserve la stratégie actuelle ; difficile doit prendre
en compte le vainqueur probable du pli, les points engagés et la conservation
des atouts, sans lire les cartes cachées de la main humaine.

Ajoute le choix dans l'interface et rends-le visible pendant la donne. Garde
l'algorithme et ses paramètres dans le moteur, indépendant des scènes. Étends
`tests/proofs/test_ai_difficulty.gd` avec des parties complètes simulées aux
trois niveaux, puis lance la suite globale.

N'utilise pas d'information future ni de carte inconnue dans la décision IA.
