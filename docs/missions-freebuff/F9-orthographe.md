# Mission F9 — Vérification orthographe/grammaire
DUREE: 0.2
TYPE: qa

## Objectif
Corriger fautes français dans docs, README, scripts, commentaires.

## Fichiers à vérifier
- `docs/*.md` (REGLES_DUEL.md, ROADMAP.md, DECISIONS_DE_REGLES_OUVERTES.md, MISSIONS_TERMINEES.md, API.md)
- `README.md`
- `scripts/**/*.gd` (commentaires, strings UI)
- `scenes/*.tscn` (textes UI)
- `docs/missions-ia-locale/*.md`
- `docs/missions-freebuff/*.md`

## Outils suggérés
```bash
# LanguageTool (CLI)
languagetool --language fr-FR docs/*.md

# Ou cspell (Node)
npx cspell "docs/**/*.md" "scripts/**/*.gd" --language fr
```

## Corrections types
- Accents manquants (à, é, è, ê, ô, ù, ç)
- Accords (masculin/féminin, singulier/pluriel)
- Ponctuation (espaces insécables avant : ; ! ?)
- Homophones (à/a, et/est, ou/où, son/sont)
- Anglicismes évitables (debug → déboguer, fallback → repli)

## Validation
- 0 faute détectée par LanguageTool/cspell
- Relecture manuelle 5 min