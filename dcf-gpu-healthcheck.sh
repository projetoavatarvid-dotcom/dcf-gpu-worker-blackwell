#!/usr/bin/env bash
set -Eeuo pipefail

PORT="${DCF_COMFY_PORT:-8188}"
URL="http://127.0.0.1:${PORT}/object_info"

if ! command -v nvidia-smi >/dev/null 2>&1; then
  echo "nvidia-smi unavailable" >&2
  exit 10
fi

if ! python - <<'PY' >/dev/null 2>&1
import torch
assert torch.cuda.is_available()
PY
then
  echo "PyTorch CUDA unavailable" >&2
  exit 11
fi

if ! curl -fsS --max-time 5 "$URL" >/dev/null; then
  echo "ComfyUI not ready at $URL" >&2
  exit 12
fi

mkdir -p /workspace/_dcf_gpu_worker
echo "READY" > /workspace/_dcf_gpu_worker/status.txt
exit 0
