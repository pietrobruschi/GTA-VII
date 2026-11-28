#!/usr/bin/env bash
set -euo pipefail
task_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
mkdir -p "$task_root/artifacts/logs"
task_log="$task_root/artifacts/logs/smoke.log"
"$task_root/tools/godot.sh" --headless --fixed-fps 60 --script res://tests/smoke_test.gd 2>&1 | tee "$task_log"
if rg -q 'SCRIPT ERROR:|Parse Error:|FAIL:|^ERROR:' "$task_log"; then
  echo "QA failed; inspect $task_log" >&2
  exit 1
fi
