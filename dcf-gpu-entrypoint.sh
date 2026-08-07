#!/usr/bin/env bash
set -Eeuo pipefail

echo "============================================================"
echo " DCF GPU WORKER BLACKWELL v1.0.0"
echo "============================================================"
echo "Workspace : ${DCF_WORKSPACE:-/workspace}"
echo "ComfyUI   : ${DCF_COMFY_ROOT:-/workspace/projects/ComfyUI-Blackwell}"
echo "Port      : ${DCF_COMFY_PORT:-8188}"
echo

mkdir -p \
  "${DCF_WORKSPACE:-/workspace}/jobs" \
  "${DCF_TELEMETRY_ROOT:-/workspace/_dcf_gpu_telemetry}"

dcf-runtime-audit || true

case "${1:-start}" in
  start)
    if [[ "${DCF_START_MODE:-auto}" == "idle" ]]; then
      echo "[DCF] START_MODE=idle; keeping container alive."
      exec sleep infinity
    fi
    exec dcf-comfy-start
    ;;
  comfy)
    exec dcf-comfy-start
    ;;
  shell)
    exec /bin/bash
    ;;
  idle)
    exec sleep infinity
    ;;
  *)
    exec "$@"
    ;;
esac
