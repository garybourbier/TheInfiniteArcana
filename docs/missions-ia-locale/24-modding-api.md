# Mission 24 — API Modding & Extensibilité

## Objectif
Permettre à la communauté de créer mods, variantes, cartes custom.

## Tâches

### 1. Système de mods
- `mod_manager.gd` : chargement mods depuis `user://mods/`
- Manifest `mod.json` : id, version, dépendances, entry_point
- Isolation : chaque mod = sous-arbre scène propre
- API versionnée : `mod_api_v1.gd` (interface stable)

### 2. Points d'extension
- **Règles** : `IRuleHook` — modifier scoring, distribution, annonces
- **Cartes** : `ICardFactory` — nouvelles cartes, effets, visuels
- **IA** : `IAiStrategy` — plugins IA personnalisés
- **UI** : `IUiExtension` — panneaux, overlays, thèmes
- **Événements** : `EventBus` — on_card_played, on_trick_won, etc.

### 3. Outils créateurs
- `mod_template/` : structure dossier + README
- `mod_validator.gd` : vérification manifest, API compatibility
- Console dev : `mod_reload()` hot-reload sans restart
- Exemple mod : "Tarot de Marseille" (skins cartes)

### 4. Sécurité & Sandbox
- Mods = GDScript seulement (pas C#, pas C++)
- Pas d'accès filesystem hors `user://mods/<mod_id>/`
- Pas d'accès réseau
- Timeout exécution : 100ms/frame max par mod

### 5. Distribution
- `mods_index.json` : registry local (checksums, versions)
- Bouton "Ouvrir dossier mods" dans settings
- Workshop-ready : format compatible itch.io / GitHub Releases

## Fichiers à créer/modifier
- `scripts/modding/mod_manager.gd` (nouveau)
- `scripts/modding/mod_api_v1.gd` (nouveau)
- `scripts/modding/mod_validator.gd` (nouveau)
- `scripts/modding/event_bus.gd` (nouveau)
- `mods/template/mod.json` (nouveau)
- `mods/template/mod.gd` (nouveau)
- `docs/modding/API.md` (nouveau)

## Critères de validation
- [ ] Mod "Hello World" charge et affiche log
- [ ] Mod change scoring (ex: +10 pts par atout)
- [ ] Mod ajoute nouvelle carte visuelle
- [ ] Hot-reload fonctionne
- [ ] Mod invalide rejeté proprement
- [ ] 0 crash avec 10 mods actifs