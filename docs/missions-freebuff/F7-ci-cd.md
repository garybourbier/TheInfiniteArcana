# Mission F7 — Script CI/CD GitHub Actions
DUREE: 0.4
TYPE: ci

## Objectif
`.github/workflows/build.yml` : build + test + export artifacts.

## Workflow

```yaml
name: Build & Test

on:
  push:
    branches: [main]
  pull_request:
  workflow_dispatch:

jobs:
  test:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - name: Install Godot 4.6
        uses: chickensoft-games/setup-godot@v1
        with:
          version: 4.6
      - name: Run tests
        run: |
          cd infinite-arcana
          godot --headless --script res://scripts/ia-modal.sh test

  build:
    needs: test
    runs-on: ubuntu-latest
    strategy:
      matrix:
        preset: [Linux, Windows, Web]
    steps:
      - uses: actions/checkout@v4
      - name: Install Godot 4.6
        uses: chickensoft-games/setup-godot@v1
        with:
          version: 4.6
          export-templates: true
      - name: Export ${{ matrix.preset }}
        run: |
          cd infinite-arcana
          godot --headless --export-release "${{ matrix.preset }}" "build/${{ matrix.preset }}/game"
      - uses: actions/upload-artifact@v4
        with:
          name: infinite-arcana-${{ matrix.preset }}
          path: build/${{ matrix.preset }}/
          retention-days: 7
```

## Fichier : `.github/workflows/build.yml`

## Validation
- Push sur main → workflow se lance
- Tests passent (badge vert)
- 3 artifacts uploadés (Linux, Windows, Web)
- Téléchargeables depuis Actions