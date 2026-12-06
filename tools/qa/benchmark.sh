#!/usr/bin/env bash
set -euo pipefail
task_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
task_phase="${1:-before}"
task_renderer="${2:-gl_compatibility}"
task_extra_args=()
if [[ "${3:-}" == "--preview" ]]; then
  task_extra_args=(--preview)
fi
if [[ ! "$task_phase" =~ ^[A-Za-z0-9_-]+$ ]]; then
  echo "Use a simple benchmark phase, such as before or after." >&2
  exit 2
fi
case "$task_renderer" in
  compatibility|gl_compatibility) task_renderer=gl_compatibility; task_driver=opengl3 ;;
  forward_plus) task_driver=vulkan ;;
  *) echo "Renderer must be gl_compatibility or forward_plus." >&2; exit 2 ;;
esac
task_output="$task_root/artifacts/visual_upgrade/$task_phase/$task_renderer"
if [[ -f "$task_output/metrics.json" ]]; then
  echo "Refusing to overwrite existing benchmark evidence: $task_output" >&2
  exit 2
fi
mkdir -p "$task_output"
export GTA_LOCAL_STATE_DIR="${GTA_LOCAL_STATE_DIR:-/tmp/gta-visual-$task_phase-$task_renderer}"
nvidia-smi --query-gpu=name,memory.total,memory.free,driver_version --format=csv > "$task_output/hardware.csv"
nvidia-smi --query-gpu=timestamp,name,memory.total,memory.used,utilization.gpu --format=csv -l 1 > "$task_output/nvidia_telemetry.csv" &
task_sampler_pid=$!
trap 'kill "$task_sampler_pid" 2>/dev/null || true; wait "$task_sampler_pid" 2>/dev/null || true' EXIT
"$task_root/tools/run_nvidia.sh" --rendering-method "$task_renderer" --rendering-driver "$task_driver" --resolution 1920x1080 --script res://tests/visual_benchmark.gd -- --phase="$task_phase" "${task_extra_args[@]}" 2>&1 | tee "$task_output/run.log"
if rg -q 'SCRIPT ERROR:|Parse Error:|^ERROR:' "$task_output/run.log"; then
  echo "Graphical benchmark failed; inspect $task_output/run.log" >&2
  exit 1
fi
if [[ ${#task_extra_args[@]} -gt 0 ]]; then
  echo "Preview images only (no performance claims): $task_output"
  exit 0
fi
if [[ ! -f "$task_output/metrics.json" ]]; then
  echo "Benchmark did not write metrics." >&2
  exit 1
fi
echo "Visual evidence: $task_output"
