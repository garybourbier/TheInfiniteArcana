# Mission F10 — Script benchmark local (sans Modal)
PREUVE: ./scripts/ia-modal.sh benchmark 10 20261203 2>&1 | grep -q 'PASS\|bench' && echo OK
MÉTHODE: docs/missions-agents/freebuff/0000-methode.md
DUREE: 0.4
TYPE: scripts

## Objectif
`scripts/benchmark_local.sh` : lance Godot headless, génère CSV reproductible sans Modal.

## Script : `scripts/benchmark_local.sh`

```bash
#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
GODOT_BIN="${GODOT_BIN:-$(command -v godot || command -v godot4)}"

usage() {
    cat <<'TXT'
Usage: scripts/benchmark_local.sh [count] [seed] [mode] [diff1] [diff2]

Exemples:
  scripts/benchmark_local.sh 100 20261203 B hard normal
  scripts/benchmark_local.sh 50 12345 B hard hard
TXT
}

COUNT="${1:-100}"
SEED="${2:-20261203}"
MODE="${3:-B}"
DIFF1="${4:-hard}"
DIFF2="${5:-normal}"

if [[ ! "$COUNT" =~ ^[0-9]+$ ]] || [[ ! "$SEED" =~ ^-?[0-9]+$ ]]; then
    usage
    exit 2
fi

if [[ -z "$GODOT_BIN" || ! -x "$GODOT_BIN" ]]; then
    echo "Godot 4.6 introuvable. Définis GODOT_BIN=/chemin/vers/godot" >&2
    exit 2
fi

export XDG_DATA_HOME="${XDG_DATA_HOME:-$ROOT/.godot-user-data}"
export XDG_CONFIG_HOME="${XDG_CONFIG_HOME:-$ROOT/.godot-config}"

echo "Benchmark: $COUNT parties | Mode $MODE | Seed $SEED | $DIFF1 vs $DIFF2"

"$GODOT_BIN" --headless --path "$ROOT" \
  --script res://scripts/tools/run_benchmark.gd \
  -- "$COUNT" "$SEED" "$MODE" "$DIFF1" "$DIFF2"

CSV=$(ls -t "$ROOT"/benchmark_${MODE}_${SEED}_${COUNT}.csv 2>/dev/null | head -1)
if [[ -n "$CSV" ]]; then
    echo "Résultats: $CSV"
    head -5 "$CSV"
    echo "..."
    tail -5 "$CSV"
else
    echo "CSV non trouvé"
fi
```

## Intégration `run_benchmark.gd`
Accepter les arguments : `count seed mode diff1 diff2`

## Validation
```bash
chmod +x scripts/benchmark_local.sh
scripts/benchmark_local.sh 10 20261203 B hard normal
# CSV généré, 10 lignes + header
```