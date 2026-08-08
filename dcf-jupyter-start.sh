#!/usr/bin/env bash
set -Eeuo pipefail

PORT="${DCF_JUPYTER_INTERNAL_PORT:-8890}"
ROOT="${DCF_WORKSPACE:-/workspace}"

cd "$ROOT"

exec jupyter lab \
  --ip=127.0.0.1 \
  --port="$PORT" \
  --no-browser \
  --allow-root \
  --ServerApp.root_dir="$ROOT" \
  --ServerApp.token="${DCF_JUPYTER_TOKEN:-}" \
  --ServerApp.password="" \
  --ServerApp.allow_remote_access=True \
  --ServerApp.trust_xheaders=True \
  --ServerApp.terminals_enabled=True
