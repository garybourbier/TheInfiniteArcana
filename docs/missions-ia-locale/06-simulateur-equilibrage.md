# Mission 06 — Simulateur de variantes
DUREE: 0.9
PREUVE: scripts/ia-modal.sh proof benchmark

Ajoute un outil headless pour simuler un nombre défini de donnes seedées dans
A1, A2 et B avec deux IA. Il doit produire un rapport CSV ou Markdown avec
nombre de plis, score moyen, fréquence des égalités, bouts capturés et durée
des donnes.

L'outil doit être reproductible à graine et tourner sans interface graphique,
sans GPU et sans Modal. Il ne doit pas modifier l'état de la progression du
jeu. Documente une commande courte pour comparer 100 donnes par variante.

Ne conclus pas qu'une variante est « équilibrée » sur la seule base du rapport ;
présente les mesures brutes et les limites de l'IA utilisée.
