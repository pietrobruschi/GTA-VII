#!/usr/bin/env bash
set -euo pipefail
task_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
task_data="${XDG_DATA_HOME:-${HOME}/.local/share}"
task_templates="$task_data/godot/export_templates/4.7.2.stable"
if [[ ! -f "$task_templates/linux_release.x86_64" || ! -f "$task_templates/windows_release_x86_64.exe" ]]; then
  echo "Install matching Godot 4.7.2.stable Linux and Windows export templates in: $task_templates" >&2
  exit 2
fi
mkdir -p "$task_root/exports/linux" "$task_root/exports/windows"
"$task_root/tools/godot.sh" --headless --export-release Linux "$task_root/exports/linux/GrandThesisAuto.x86_64"
"$task_root/tools/godot.sh" --headless --export-release Windows "$task_root/exports/windows/GrandThesisAuto.exe"
cp "$task_root/tools/build/LAUNCH.txt" "$task_root/exports/linux/LAUNCH.txt"
cp "$task_root/tools/build/LAUNCH.txt" "$task_root/exports/windows/LAUNCH.txt"
cp "$task_root/docs/ASSET_LICENSES.md" "$task_root/exports/linux/ASSET_LICENSES.md"
cp "$task_root/docs/ASSET_LICENSES.md" "$task_root/exports/windows/ASSET_LICENSES.md"
cp "$task_root/geodata/README.md" "$task_root/exports/linux/GEOGRAPHY.md"
cp "$task_root/geodata/README.md" "$task_root/exports/windows/GEOGRAPHY.md"
echo "Exports written under $task_root/exports; test outside repository before distribution."
