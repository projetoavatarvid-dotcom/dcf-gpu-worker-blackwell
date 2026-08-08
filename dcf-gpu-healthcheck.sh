#!/usr/bin/env bash
set -Eeuo pipefail

COMFY_PORT="${DCF_COMFY_PORT:-8188}"
JUPYTER_PORT="${DCF_JUPYTER_PORT:-8888}"

command -v nvidia-smi >/dev/null 2>&1 || exit 10

python - <<'PY' >/dev/null 2>&1
import torch
assert torch.cuda.is_available()
PY

curl -fsS --max-time 5 \
  "http://127.0.0.1:${COMFY_PORT}/object_info" >/dev/null || exit 12

code="$(curl -sS --max-time 5 -o /dev/null -w '%{http_code}' \
  "http://127.0.0.1:${JUPYTER_PORT}/lab" || true)"
[[ "$code" == "200" || "$code" == "302" ]] || exit 13

status="$(cat /workspace/_dcf_gpu_worker/status.txt 2>/dev/null || true)"
[[ "$status" == "READY" ]] || exit 14

exit 0
