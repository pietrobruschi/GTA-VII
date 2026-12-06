#!/usr/bin/env bash
set -euo pipefail
task_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
task_before="$task_root/artifacts/visual_upgrade/before/gl_compatibility"
task_after="$task_root/artifacts/visual_upgrade/accepted/forward_plus"
task_output="$task_root/artifacts/visual_upgrade/comparisons"
mkdir -p "$task_output"
for task_view in 01_player_spawn 02_asphalt 03_facade 04_plaza_orbit; do
  ffmpeg -hide_banner -loglevel error -y -i "$task_before/$task_view.png" -i "$task_after/$task_view.png" \
    -filter_complex '[0:v]scale=960:540[before];[1:v]scale=960:540[after];[before][after]hstack=inputs=2' \
    -frames:v 1 -update 1 "$task_output/$task_view.png"
done
echo "Actual viewport comparisons (before left, after right): $task_output"
