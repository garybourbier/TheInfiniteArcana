# Mission 08 — Validation automatisée et anti-régression

**Budget modèle : 3 GPUh.**

Ajoute des vérifications adaptées au projet Godot : validation/import headless,
tests des fonctions déterministes (disposition de main, sélection, limites
d'angle, zones de pose, transitions d'état), et une commande documentée pour
les lancer. Préfère des tests sans GPU ; ne déclenche aucun téléchargement
automatique dans le script de test. Pour ce prototype, n'ajoute pas de tests
sur 200 modificateurs ou règles de tarot non définies.

**Acceptation :** commande reproductible, sorties d'échec compréhensibles,
tests couvrant les interactions critiques et passage de toute la suite sur
Godot 4.6. Documente séparément les vérifications visuelles manuelles.
