# Mission 28 — Préparation Release 1.0

## Objectif
Tout valider, packager, documenter pour sortie publique.

## Tâches

### 1. Validation complète
- Checklist QA : 50 cas de test (gameplay, UI, edge cases)
- Tests régression : 100 parties automatisées (diff seeds)
- Performance : 60 FPS config min, 0 crash 24h soak test
- Accessibilité : audit WCAG 2.1 AA complet
- Sécurité : pas de secret dans build, permissions minimales

### 2. Builds finales
- Linux : AppImage + .deb + .tar.gz (GL Compatibility)
- Windows : .exe + installer NSIS (signature si certif)
- macOS : .dmg notarisé (Apple Developer requis)
- Web : .wasm + .pck + index.html (PWA ready)
- Steam : build depot + steamworks SDK intégré

### 3. Documentation
- `README.md` : install, jouer, contribuer
- `CONTRIBUTING.md` : workflow, code style, PR template
- `CHANGELOG.md` : depuis v0.1 (keep a changelog)
- `docs/modding/` : API complète + exemples
- `docs/accessibility.md` : guide joueur

### 4. Marketing & Store
- Screenshots : 1920x1080 (5 min), 3840x2160 (3 min)
- Trailer : 60s + 30s (WebM VP9, pas de musique copyright)
- Description store : FR/EN/ES/DE/JA/KO/ZH (72 langues)
- Tags : strategy, card-game, tarot, singleplayer, accessible
- Age rating : PEGI 3 / ESRB E / IARC

### 5. Lancement
- GitHub Release : tag v1.0.0, assets builds, notes
- itch.io : page complète, builds, devlog
- Steam : store page, build depot, review build
- Annonce : Mastodon, Bluesky, Discord, Reddit r/godot

## Fichiers à créer/modifier
- `.github/workflows/release.yml` (CI/CD)
- `export_presets.cfg` (tous presets)
- `steamworks.sdk/` (si Steam)
- `marketing/` (assets)
- `CHANGELOG.md` (finaliser)

## Critères de validation
- [ ] 5 plateformes buildées + testées
- [ ] 0 bug critique connu
- [ ] Accessibilité validée utilisateurs réels
- [ ] Modding API documentée + exemple
- [ ] Store pages prêtes publication