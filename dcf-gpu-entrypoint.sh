#!/usr/bin/env bash
set -Eeuo pipefail

echo "============================================================"
echo " DCF GPU WORKER BLACKWELL v1.0.2"
echo "============================================================"
echo "Workspace       : ${DCF_WORKSPACE:-/workspace}"
echo "ComfyUI public  : ${DCF_COMFY_PORT:-8188}"
echo "ComfyUI internal: ${DCF_COMFY_INTERNAL_PORT:-8189}"
echo "Jupyter public  : ${DCF_JUPYTER_PORT:-8888}"
echo "Jupyter internal: ${DCF_JUPYTER_INTERNAL_PORT:-8890}"
echo

mkdir -p \
  "${DCF_WORKSPACE:-/workspace}/jobs" \
  "${DCF_TELEMETRY_ROOT:-/workspace/_dcf_gpu_telemetry}" \
  /workspace/_dcf_gpu_worker

echo "STARTING" > /workspace/_dcf_gpu_worker/status.txt
dcf-runtime-audit || true

case "${1:-start}" in
  start)
    if [[ "${DCF_START_MODE:-auto}" == "idle" ]]; then
      exec sleep infinity
    fi

    dcf-gpu-telemetry "${DCF_TELEMETRY_ROOT:-/workspace/_dcf_gpu_telemetry}/live.csv" 1 \
      > >(tee -a /workspace/_dcf_gpu_worker/telemetry.log) 2>&1 &
    echo $! > /workspace/_dcf_gpu_worker/telemetry.pid

    dcf-jupyter-start \
      > >(tee -a /workspace/_dcf_gpu_worker/jupyter.log) 2>&1 &
    echo $! > /workspace/_dcf_gpu_worker/jupyter.pid

    dcf-comfy-start \
      > >(tee -a /workspace/_dcf_gpu_worker/comfy.log) 2>&1 &
    echo $! > /workspace/_dcf_gpu_worker/comfy.pid

    nginx -g 'daemon off;' \
      > >(tee -a /workspace/_dcf_gpu_worker/nginx.log) 2>&1 &
    echo $! > /workspace/_dcf_gpu_worker/nginx.pid

    echo "[DCF] aguardando ComfyUI interno..."
    comfy_ok=0
    for i in $(seq 1 120); do
      if curl -fsS --max-time 2 \
        "http://127.0.0.1:${DCF_COMFY_INTERNAL_PORT:-8189}/history" >/dev/null 2>&1; then
        comfy_ok=1
        break
      fi
      sleep 2
    done

    echo "[DCF] aguardando Jupyter interno..."
    jupyter_ok=0
    for i in $(seq 1 120); do
      code="$(curl -sS --max-time 2 -o /dev/null -w '%{http_code}' \
        "http://127.0.0.1:${DCF_JUPYTER_INTERNAL_PORT:-8890}/lab" || true)"
      if [[ "$code" == "200" || "$code" == "302" ]]; then
        jupyter_ok=1
        break
      fi
      sleep 2
    done

    if [[ "$comfy_ok" != "1" ]]; then
      echo "ERROR_COMFY_NOT_READY" > /workspace/_dcf_gpu_worker/status.txt
      echo "[DCF] ComfyUI interno nao ficou pronto." >&2
      exit 31
    fi

    if [[ "$jupyter_ok" != "1" ]]; then
      echo "ERROR_JUPYTER_NOT_READY" > /workspace/_dcf_gpu_worker/status.txt
      echo "[DCF] Jupyter interno nao ficou pronto." >&2
      exit 32
    fi

    echo "[DCF] validando portas publicas locais..."
    curl -fsS --max-time 5 \
      "http://127.0.0.1:${DCF_COMFY_PORT:-8188}/object_info" >/dev/null \
      || { echo "ERROR_COMFY_PROXY" > /workspace/_dcf_gpu_worker/status.txt; exit 33; }

    code="$(curl -sS --max-time 5 -o /dev/null -w '%{http_code}' \
      "http://127.0.0.1:${DCF_JUPYTER_PORT:-8888}/lab" || true)"
    if [[ "$code" != "200" && "$code" != "302" ]]; then
      echo "ERROR_JUPYTER_PROXY" > /workspace/_dcf_gpu_worker/status.txt
      exit 34
    fi

    dcf-comfy-telemetry-watcher \
      > >(tee -a /workspace/_dcf_gpu_worker/watcher.log) 2>&1 &
    echo $! > /workspace/_dcf_gpu_worker/watcher.pid

    echo "READY" > /workspace/_dcf_gpu_worker/status.txt
    echo "[DCF] READY"

    wait -n \
      "$(cat /workspace/_dcf_gpu_worker/comfy.pid)" \
      "$(cat /workspace/_dcf_gpu_worker/jupyter.pid)" \
      "$(cat /workspace/_dcf_gpu_worker/nginx.pid)"
    ;;
  comfy) exec dcf-comfy-start ;;
  jupyter) exec dcf-jupyter-start ;;
  shell) exec /bin/bash ;;
  idle) exec sleep infinity ;;
  *) exec "$@" ;;
esac
