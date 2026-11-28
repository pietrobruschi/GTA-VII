#!/usr/bin/env bash
set -euo pipefail
task_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
mkdir -p "$task_root/exports/pack" "$task_root/artifacts/logs"
task_log="$task_root/artifacts/logs/export_pack.log"
"$task_root/tools/godot.sh" --headless --export-pack Linux "$task_root/exports/pack/GrandThesisAuto.pck" 2>&1 | tee "$task_log"
if rg -q 'SCRIPT ERROR:|Parse Error:|^ERROR:' "$task_log"; then
  echo "Pack export failed; inspect $task_log" >&2
  exit 1
fi
cp "$task_root/tools/build/LAUNCH.txt" "$task_root/exports/pack/LAUNCH.txt"
cp "$task_root/docs/ASSET_LICENSES.md" "$task_root/exports/pack/ASSET_LICENSES.md"
cp "$task_root/geodata/README.md" "$task_root/exports/pack/GEOGRAPHY.md"
echo "PCK can run offline with matching Godot engine: godot --main-pack GrandThesisAuto.pck"
