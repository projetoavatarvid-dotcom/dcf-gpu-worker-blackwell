#!/usr/bin/env bash
set -Eeuo pipefail

ROOT="${DCF_COMFY_ROOT:-/workspace/projects/ComfyUI-Blackwell}"
PORT="${DCF_COMFY_PORT:-8188}"

if [[ ! -f "$ROOT/main.py" ]]; then
  echo "[DCF GPU] ComfyUI main.py nao encontrado em: $ROOT" >&2
  echo "[DCF GPU] Confirme que o Network Volume correto esta montado em /workspace." >&2
  exit 20
fi

mkdir -p /workspace/_dcf_gpu_worker
echo "STARTING" > /workspace/_dcf_gpu_worker/status.txt

cd "$ROOT"

echo "[DCF GPU] iniciando ComfyUI em 0.0.0.0:${PORT}"
echo "[DCF GPU] Python: $(command -v python)"
python --version
python - <<'PY'
import torch
print("Torch:", torch.__version__)
print("Torch CUDA:", torch.version.cuda)
print("CUDA available:", torch.cuda.is_available())
if torch.cuda.is_available():
    print("GPU:", torch.cuda.get_device_name(0))
PY

echo "COMFY_STARTING" > /workspace/_dcf_gpu_worker/status.txt

exec python main.py \
  --listen 0.0.0.0 \
  --port "$PORT" \
  --enable-manager
