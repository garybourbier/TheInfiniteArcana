#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
AI_BIN="${IA_BIN:-$HOME/bin/ai}"
MODEL="${IA_MODEL:-qwen3-coder:30b}"

usage() {
  cat <<'TXT'
Usage : scripts/ia-modal.sh <commande>

Projet :
  status                 état Git et missions
  test                   import Godot headless + tests des règles et donnes
  benchmark [nombre] [graine]  rapport CSV local A1/A2/B (sans GPU)
  run <NN|next>          lance UNE mission sur Modal, sur une branche dédiée

Modal (réutilise ~/bin/ai et son compte déjà configuré) :
  modal-cost             coût et applications Modal
  modal-list             modèles dans le volume Ollama distant
  modal-ping             ping explicite du service (peut réveiller un GPU)
  modal-pull [modèle]    télécharge qwen3-coder:30b dans le volume
  modal-deploy           déploie 1 L40S, timeout 3 h, arrêt après 3 min inactives
  modal-stop             arrête l'application Ollama Modal

Avant la première mission, connecter l'orchestrateur au service avec sa
commande `ai gpu-cloud modal use ...` si cela n'a pas déjà été fait.
TXT
}

need_ai() {
  if [[ ! -x "$AI_BIN" ]]; then
    echo "Commande IA introuvable : $AI_BIN (changer IA_BIN si nécessaire)." >&2
    exit 2
  fi
}

need_godot() {
  local godot_bin="${GODOT_BIN:-}"
  if [[ -z "$godot_bin" ]]; then
    godot_bin="$(command -v godot || command -v godot4 || true)"
  fi
  if [[ -z "$godot_bin" && -x "$ROOT/.tools/godot" ]]; then
    godot_bin="$ROOT/.tools/godot"
  fi
  if [[ -z "$godot_bin" || ! -x "$godot_bin" ]]; then
    echo "Godot 4.6 introuvable. Définis GODOT_BIN=/chemin/vers/godot pour le test." >&2
    exit 2
  fi
  printf '%s' "$godot_bin"
}

case "${1:-help}" in
  help|-h|--help)
    usage
    ;;
  status)
    need_ai
    git -C "$ROOT" status --short --branch
    "$AI_BIN" missions "$ROOT"
    ;;
  test)
    GODOT="$(need_godot)"
    export XDG_DATA_HOME="${XDG_DATA_HOME:-$ROOT/.godot-user-data}"
    export XDG_CONFIG_HOME="${XDG_CONFIG_HOME:-$ROOT/.godot-config}"
    "$GODOT" --headless --path "$ROOT" --quit-after 1
    "$GODOT" --headless --path "$ROOT" --script res://tests/test_game.gd
    "$GODOT" --headless --path "$ROOT" --script res://tests/test_tarot_deck.gd
    "$GODOT" --headless --path "$ROOT" --script res://tests/test_tarot_rules.gd
    "$GODOT" --headless --path "$ROOT" --script res://tests/test_tarot_game.gd
    "$GODOT" --headless --path "$ROOT" --script res://tests/ai_behavior_test.gd
    ;;
  proof)
    GODOT="$(need_godot)"
    export XDG_DATA_HOME="${XDG_DATA_HOME:-$ROOT/.godot-user-data}"
    export XDG_CONFIG_HOME="${XDG_CONFIG_HOME:-$ROOT/.godot-config}"
    case "${2:-}" in
      seed)      TEST=res://tests/proofs/test_seeded_deals.gd ;;
      difficulty) TEST=res://tests/proofs/test_ai_difficulty.gd ;;
      sort)      TEST=res://tests/proofs/test_hand_sort.gd ;;
      summary)   TEST=res://tests/proofs/test_match_summary.gd ;;
      log)       TEST=res://tests/proofs/test_trick_log.gd ;;
      benchmark) TEST=res://tests/proofs/test_benchmark.gd ;;
      help)      TEST=res://tests/proofs/test_rules_help.gd ;;
      *) echo "Preuve attendue : seed, difficulty, sort, summary, log, benchmark, help." >&2; exit 2 ;;
    esac
    "$GODOT" --headless --path "$ROOT" --script "$TEST"
    ;;
  benchmark)
    GODOT="$(need_godot)"
    export XDG_DATA_HOME="${XDG_DATA_HOME:-$ROOT/.godot-user-data}"
    export XDG_CONFIG_HOME="${XDG_CONFIG_HOME:-$ROOT/.godot-config}"
    count="${2:-100}"
    seed="${3:-20261202}"
    if [[ ! "$count" =~ ^[0-9]+$ || ! "$seed" =~ ^-?[0-9]+$ ]]; then
      echo "Usage : scripts/ia-modal.sh benchmark [nombre_de_donnes] [graine]" >&2
      exit 2
    fi
    "$GODOT" --headless --path "$ROOT" --script res://scripts/tools/run_benchmark.gd -- "$count" "$seed"
    ;;
  run)
    need_ai
    target="${2:-next}"
    if [[ ! -f "$HOME/ai-orchestrator/state/modal-ollama.env" ]]; then
      echo "Modal non configuré pour l'orchestrateur. Configure-le d'abord avec ai gpu-cloud modal." >&2
      exit 2
    fi
    if [[ "$target" == "next" ]]; then
      PATH="$ROOT/.tools:$PATH" GODOT_BIN="$ROOT/.tools/godot" \
        ORCH_MISSION_MOTEUR=gpu ORCH_MODEL="$MODEL" "$AI_BIN" missions next "$ROOT"
    elif [[ "$target" =~ ^[0-9]+$ ]]; then
      PATH="$ROOT/.tools:$PATH" GODOT_BIN="$ROOT/.tools/godot" \
        ORCH_MISSION_MOTEUR=gpu ORCH_MODEL="$MODEL" "$AI_BIN" missions "$target" "$ROOT"
    else
      echo "Numéro de mission attendu (ex. 02) ou next." >&2
      exit 2
    fi
    ;;
  modal-cost)
    need_ai
    "$AI_BIN" gpu-cloud modal cout
    ;;
  modal-list)
    need_ai
    "$AI_BIN" gpu-cloud modal liste
    ;;
  modal-ping)
    need_ai
    "$AI_BIN" gpu-cloud modal ping
    ;;
  modal-pull)
    need_ai
    "$AI_BIN" gpu-cloud modal pull "${2:-qwen3-coder:30b}"
    ;;
  modal-deploy)
    need_ai
    ORCH_MODAL_GPU=L40S ORCH_MODAL_TIMEOUT=10800 ORCH_MODAL_SCALEDOWN=180 \
      "$AI_BIN" gpu-cloud modal serve
    ;;
  modal-stop)
    need_ai
    "$AI_BIN" gpu-cloud modal stop
    ;;
  *)
    usage >&2
    exit 2
    ;;
esac
