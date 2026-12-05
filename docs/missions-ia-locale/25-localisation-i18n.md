# Mission 25 — Localisation & i18n (72 langues)

## Objectif
Support complet 72 langues (69 vivantes + latin, grec ancien, vieux norrois) avec RTL, polices, formats.

## Tâches

### 1. Infrastructure i18n
- `i18n/translation.csv` : source unique (clé, contexte, fr, en, ...)
- `scripts/i18n/translation_manager.gd` : chargement, fallback, hot-swap
- Format : CSV → .translation (Godot) + JSON (web export)
- Script CI : validation complétude, détection clés manquantes

### 2. Polices par script
- **Latin/Cyrillique/Grec** : Noto Sans (variable font, 1 fichier)
- **CJK** : Noto Sans SC/TC/JP/KR (subset dynamiques)
- **Arabe/Hébreu/Thaï/Devanagari** : Noto Sans + shaping HarfBuzz
- **RTL** : mirroring UI automatique (margin/padding/text_align)
- Fallback chain configurée par langue

### 3. Formats locaux
- `scripts/i18n/locale_formats.gd` : dates, nombres, devises, pluriels
- CLDR data embedded (plural rules 6 catégories)
- Formatage nombres : espace insécable milliers, virgule décimale (FR) vs point (EN)
- Devise : € / $ / ¥ / £ selon locale

### 4. Intégration UI
- `TranslationServer.set_locale()` au démarrage + changement runtime
- Menu langue : drapeau + nom natif + nom anglais
- Preview police dans sélecteur
- Persistance locale choisie

### 5. QA Localisation
- Pseudo-localisation (accents, expansion 30%, RTL flip) pour tests
- Script vérification : overflow texte, troncature, clés manquantes
- Screenshots automatisés 72 langues (headless)
- Community review workflow (GitHub Issues + Crowdin/Weblate ready)

## Fichiers à créer/modifier
- `i18n/translation.csv` (existant → étendre)
- `scripts/i18n/translation_manager.gd` (nouveau)
- `scripts/i18n/locale_formats.gd` (nouveau)
- `scripts/i18n/pseudo_loc.gd` (nouveau)
- `fonts/font_fallbacks.tres` (nouveau)
- `.github/workflows/i18n.yml` (CI check)

## Critères de validation
- [ ] 72 langues listées, 100% clés traduites (FR/EN minimum)
- [ ] RTL : UI mirrorée correctement (ar, he, fa)
- [ ] CJK : pas de tofu (□), shaping correct
- [ ] Changement langue runtime < 500ms
- [ ] Pseudo-loc détecte 100% overflow
- [ ] Build web : lazy-load langues (chunk par langue)