#!/usr/bin/env bash
set -Eeuo pipefail

OUT="/workspace/_dcf_gpu_worker/runtime.json"
mkdir -p "$(dirname "$OUT")"

python - "$OUT" <<'PY'
import json, sys
import torch
try:
    import triton
    triton_v = triton.__version__
except Exception:
    triton_v = None

data = {
    "python": sys.version,
    "torch": torch.__version__,
    "torch_cuda": torch.version.cuda,
    "cuda_available": torch.cuda.is_available(),
    "triton": triton_v,
    "gpu": torch.cuda.get_device_name(0) if torch.cuda.is_available() else None,
}
open(sys.argv[1], "w", encoding="utf-8").write(json.dumps(data, indent=2))
print(json.dumps(data, indent=2))
PY

nvidia-smi || true
