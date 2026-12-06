#!/usr/bin/env bash
set -euo pipefail
task_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
if ! command -v nvidia-smi >/dev/null; then
  echo "NVIDIA driver utility nvidia-smi is required for this dedicated-GPU launcher." >&2
  exit 2
fi
if ! task_gpu="$(nvidia-smi --query-gpu=name,memory.total,driver_version --format=csv,noheader 2>&1)"; then
  printf 'NVIDIA driver query failed: %s\n' "$task_gpu" >&2
  exit 2
fi
if [[ "$task_gpu" != *"GTX 1650"* ]]; then
  echo "Expected GTX 1650; driver reported: $task_gpu" >&2
  exit 2
fi
echo "NVIDIA hardware: $task_gpu"
export __NV_PRIME_RENDER_OFFLOAD=1
export __GLX_VENDOR_LIBRARY_NAME=nvidia
export __VK_LAYER_NV_optimus=NVIDIA_only
exec "$task_root/tools/godot.sh" "$@"
