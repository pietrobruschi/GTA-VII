#!/usr/bin/env bash
set -euo pipefail
task_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
task_engine="${GODOT_BIN:-}"
if [[ -z "$task_engine" ]]; then
  task_engine="$(command -v godot || command -v godot4 || true)"
fi
if [[ -z "$task_engine" ]]; then
  echo "Godot 4.7.2 is required. Set GODOT_BIN to the executable." >&2
  exit 127
fi
if [[ -n "${GTA_LOCAL_STATE_DIR:-}" ]]; then
  export XDG_DATA_HOME="$GTA_LOCAL_STATE_DIR/data"
  export XDG_CONFIG_HOME="$GTA_LOCAL_STATE_DIR/config"
  export XDG_CACHE_HOME="$GTA_LOCAL_STATE_DIR/cache"
  mkdir -p "$XDG_DATA_HOME" "$XDG_CONFIG_HOME" "$XDG_CACHE_HOME"
fi
exec "$task_engine" --path "$task_root/game" "$@"
