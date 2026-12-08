#!/usr/bin/env bash
set -euo pipefail
task_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
task_mode="${1:-headless}"
task_log="$task_root/artifacts/logs/revision_m01_headless.log"
mkdir -p "$task_root/artifacts/logs"
if [[ "$task_mode" == "capture" ]]; then
  shift
  task_log="$task_root/artifacts/logs/revision_m01_graphical.log"
  "$task_root/tools/godot.sh" "$@" --script res://tests/revision_m01_test.gd -- --revision-capture 2>&1 | tee "$task_log"
elif [[ "$task_mode" == "headless" ]]; then
  if [[ $# -gt 0 ]]; then shift; fi
  "$task_root/tools/godot.sh" --headless --fixed-fps 60 "$@" --script res://tests/revision_m01_test.gd 2>&1 | tee "$task_log"
else
  echo "Usage: bash tools/qa/revision_m01.sh [headless|capture] [Godot options]" >&2
  exit 2
fi
if rg -q 'SCRIPT ERROR:|Parse Error:|FAIL:|^ERROR:' "$task_log"; then
  echo "Revision QA failed; inspect $task_log" >&2
  exit 1
fi
