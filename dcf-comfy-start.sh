#!/usr/bin/env bash
set -Eeuo pipefail

ROOT="${DCF_COMFY_ROOT:-/workspace/projects/ComfyUI-Blackwell}"
PORT="${DCF_COMFY_INTERNAL_PORT:-8189}"

if [[ ! -f "$ROOT/main.py" ]]; then
  echo "[DCF GPU] ComfyUI main.py nao encontrado em: $ROOT" >&2
  exit 20
fi

cd "$ROOT"
exec python main.py \
  --listen 127.0.0.1 \
  --port "$PORT" \
  --enable-manager
