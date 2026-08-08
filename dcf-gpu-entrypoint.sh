#!/usr/bin/env bash
set -Eeuo pipefail

echo "============================================================"
echo " DCF GPU WORKER BLACKWELL v1.0.1"
echo "============================================================"
echo "Workspace      : ${DCF_WORKSPACE:-/workspace}"
echo "ComfyUI public : ${DCF_COMFY_PORT:-8188}"
echo "ComfyUI local  : ${DCF_COMFY_INTERNAL_PORT:-8189}"
echo "JupyterLab     : ${DCF_JUPYTER_PORT:-8888}"
echo

mkdir -p \
  "${DCF_WORKSPACE:-/workspace}/jobs" \
  "${DCF_TELEMETRY_ROOT:-/workspace/_dcf_gpu_telemetry}" \
  /workspace/_dcf_gpu_worker

dcf-runtime-audit || true

case "${1:-start}" in
  start)
    if [[ "${DCF_START_MODE:-auto}" == "idle" ]]; then
      exec sleep infinity
    fi

    dcf-gpu-telemetry "${DCF_TELEMETRY_ROOT:-/workspace/_dcf_gpu_telemetry}/live.csv" 1 \
      > /workspace/_dcf_gpu_worker/telemetry.log 2>&1 &
    echo $! > /workspace/_dcf_gpu_worker/telemetry.pid

    dcf-jupyter-start \
      > /workspace/_dcf_gpu_worker/jupyter.log 2>&1 &
    echo $! > /workspace/_dcf_gpu_worker/jupyter.pid

    dcf-comfy-start \
      > /workspace/_dcf_gpu_worker/comfy.log 2>&1 &
    echo $! > /workspace/_dcf_gpu_worker/comfy.pid

    nginx -g 'daemon off;' \
      > /workspace/_dcf_gpu_worker/nginx.log 2>&1 &
    echo $! > /workspace/_dcf_gpu_worker/nginx.pid

    for i in $(seq 1 120); do
      if curl -fsS --max-time 2 \
        "http://127.0.0.1:${DCF_COMFY_INTERNAL_PORT:-8189}/history" >/dev/null 2>&1; then
        break
      fi
      sleep 2
    done

    dcf-comfy-telemetry-watcher \
      > /workspace/_dcf_gpu_worker/watcher.log 2>&1 &
    echo $! > /workspace/_dcf_gpu_worker/watcher.pid

    echo "READY" > /workspace/_dcf_gpu_worker/status.txt

    wait -n \
      "$(cat /workspace/_dcf_gpu_worker/comfy.pid)" \
      "$(cat /workspace/_dcf_gpu_worker/nginx.pid)"
    ;;
  comfy) exec dcf-comfy-start ;;
  jupyter) exec dcf-jupyter-start ;;
  shell) exec /bin/bash ;;
  idle) exec sleep infinity ;;
  *) exec "$@" ;;
esac
