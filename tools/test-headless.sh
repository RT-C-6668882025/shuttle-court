#!/usr/bin/env bash
set -euo pipefail

project="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$project"
godot="${GODOT_BIN:-godot}"
scratch="$(mktemp -d)"
trap 'rm -rf -- "$scratch"' EXIT
export XDG_CACHE_HOME="$scratch/cache"
export XDG_CONFIG_HOME="$scratch/config"
export XDG_DATA_HOME="$scratch/import-data"
mkdir -p "$XDG_CACHE_HOME" "$XDG_CONFIG_HOME" "$XDG_DATA_HOME"

run_godot() {
  local log="$1"
  shift
  if ! "$godot" --headless --path "$project" "$@" 2>&1 | tee "$log"; then
    return 1
  fi
  # Godot can log an assertion/parse error even when a script calls quit(0).
  if grep -Eq '^[[:space:]]*SCRIPT ERROR:|Failed to load script.*Parse error' "$log"; then
    return 1
  fi
}

run_godot "$scratch/import.log" --editor --import --quit
shopt -s nullglob
for script in tests/smoke.gd tests/*_test.gd; do
  printf '\n== %s ==\n' "$script"
  export XDG_DATA_HOME="$scratch/data-$(basename "$script" .gd)"
  mkdir -p "$XDG_DATA_HOME"
  run_godot "$scratch/$(basename "$script").log" --script "res://$script"
done
