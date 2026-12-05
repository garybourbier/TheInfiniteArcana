# Mission 26 — Accessibilité Complète (WCAG 2.1 AA)

## Objectif
Jeu jouable par tous : handicap visuel, auditif, moteur, cognitif.

## Tâches

### 1. Visuel
- **Lecteur d'écran** : ARIA labels Godot (AccessibleDescription), ordre focus logique
- **Contraste** : 4.5:1 minimum (7:1 AAA pour texte), testé axe-core
- **Daltonisme** : 4 modes (protan/deutan/tritan/mono) + symboles différenciants
- **Grossissement** : UI scalable 100%-300%, pas de perte fonctionnelle
- **Réduit mouvement** : `ProjectSettings.accessibility/reduced_motion` respecté partout

### 2. Auditif
- **Sous-titres** : tous SFX + voix, positionnés, couleur par locuteur
- **Indicateurs visuels** : flash écran sur son important (coupure, annonce)
- **Volume indépendant** : Music / SFX / Voice / UI (4 bus)
- **Mono audio** : option downmix stéréo → mono

### 3. Moteur
- **Clavier seul** : Tab navigation, flèches, Entrée/Espace, Échap = retour
- **Manette** : mapping complet, deadzone configurable, vibration optionnelle
- **Une main** : tous contrôles accessibles main gauche OU droite
- **Remplacement touches** : remapping complet, profils sauvegardés
- **Auto-play** : mode "IA joue pour moi" (tour complet ou 1 action)

### 4. Cognitif
- **Mode simplifié** : UI épurée, pas de timer, aide permanente
- **Tutoriel interactif** : pas à pas, rejouable, skipable
- **Aide contextuelle** : F1 / bouton ? = overlay explication situation
- **Pas de pièges** : pas de QTE, pas de double-clic requis, délais généreux
- **Sauvegarde auto** : à chaque action, reprise instantanée

### 5. Tests & Certification
- Checklist WCAG 2.1 AA (50 critères)
- Test utilisateurs réels (3 profils min)
- Outil automatisé : `axe-core` via Godot Web export
- Documentation accessibilité dans README + menu aide

## Fichiers à créer/modifier
- `scripts/accessibility/accessibility_manager.gd` (nouveau)
- `scripts/accessibility/screen_reader.gd` (nouveau)
- `scripts/accessibility/input_remap.gd` (nouveau)
- `scenes/ui/accessibility_menu.tscn` (nouveau)
- `docs/ACCESSIBILITY.md` (nouveau)
- `project.godot` (settings accessibilité)

## Critères de validation
- [ ] WCAG 2.1 AA : 100% critères pass
- [ ] Navigation 100% clavier + manette
- [ ] 4 modes daltoniens + symboles
- [ ] Lecteur d'écran : NVDA/JAWS/Orca testés
- [ ] Mode une main : toutes actions accessibles
- [ ] Auto-play : partie complète sans input