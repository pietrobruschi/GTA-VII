#!/usr/bin/env bash
set -euo pipefail
task_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
task_mode="${1:-headless}"
if [[ $# -gt 0 ]]; then shift; fi
mkdir -p "$task_root/artifacts/logs" "$task_root/artifacts/m02"
task_log="$task_root/artifacts/logs/m02_${task_mode}.log"
if [[ "$task_mode" == "headless" ]]; then
  "$task_root/tools/godot.sh" --headless --fixed-fps 60 "$@" --script res://tests/m02_test.gd 2>&1 | tee "$task_log"
elif [[ "$task_mode" == "capture" ]]; then
  "$task_root/tools/godot.sh" "$@" --script res://tests/m02_test.gd -- --m02-capture 2>&1 | tee "$task_log"
elif [[ "$task_mode" == "movie" ]]; then
  "$task_root/tools/godot.sh" "$@" --write-movie "$task_root/artifacts/m02/Mission02.avi" --fixed-fps 30 --script res://tests/m02_test.gd -- --m02-capture --m02-movie 2>&1 | tee "$task_log"
else
  echo "Usage: bash tools/qa/m02.sh [headless|capture|movie] [Godot options]" >&2
  exit 2
fi
if rg -q 'SCRIPT ERROR:|Parse Error:|FAIL:|^ERROR:' "$task_log"; then
  echo "Mission2 QA failed; inspect $task_log" >&2
  exit 1
fi
