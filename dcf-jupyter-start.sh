#!/usr/bin/env bash
set -Eeuo pipefail

PORT="${DCF_JUPYTER_PORT:-8888}"
ROOT="${DCF_WORKSPACE:-/workspace}"

cd "$ROOT"

exec jupyter lab \
  --ip=0.0.0.0 \
  --port="$PORT" \
  --no-browser \
  --allow-root \
  --ServerApp.root_dir="$ROOT" \
  --ServerApp.token="${DCF_JUPYTER_TOKEN:-}" \
  --ServerApp.password=""
