FROM nvidia/cuda:13.0.2-cudnn-runtime-ubuntu24.04

ARG DEBIAN_FRONTEND=noninteractive
ENV PYTHONUNBUFFERED=1 \
    PIP_DISABLE_PIP_VERSION_CHECK=1 \
    PIP_NO_CACHE_DIR=1 \
    DCF_WORKSPACE=/workspace \
    DCF_COMFY_ROOT=/workspace/projects/ComfyUI-Blackwell \
    DCF_COMFY_PORT=8188 \
    DCF_COMFY_INTERNAL_PORT=8189 \
    DCF_JUPYTER_PORT=8888 \
    DCF_JUPYTER_INTERNAL_PORT=8890 \
    DCF_TELEMETRY_ROOT=/workspace/_dcf_gpu_telemetry \
    DCF_START_MODE=auto \
    NVIDIA_VISIBLE_DEVICES=all \
    NVIDIA_DRIVER_CAPABILITIES=compute,utility

RUN apt-get update && apt-get install -y --no-install-recommends \
      python3 python3-pip python3-venv python3-dev \
      git git-lfs curl wget ca-certificates jq rsync nginx \
      ffmpeg libgl1 libglib2.0-0 libsm6 libxext6 libxrender1 \
      build-essential ninja-build pkg-config \
    && rm -rf /var/lib/apt/lists/*

RUN python3 -m venv /opt/dcf-gpu
ENV PATH="/opt/dcf-gpu/bin:${PATH}"

COPY requirements-blackwell.lock.txt /opt/dcf/requirements-blackwell.lock.txt

RUN python -m pip install --upgrade pip setuptools wheel \
    && python -m pip install \
         --extra-index-url https://download.pytorch.org/whl/cu130 \
         -r /opt/dcf/requirements-blackwell.lock.txt \
    && python -m pip install "jupyterlab==4.6.2" "jupyter_server_terminals==0.5.4" "terminado>=0.18,<1"

COPY dcf-gpu-entrypoint.sh /usr/local/bin/dcf-gpu-entrypoint
COPY dcf-comfy-start.sh /usr/local/bin/dcf-comfy-start
COPY dcf-jupyter-start.sh /usr/local/bin/dcf-jupyter-start
COPY dcf-gpu-healthcheck.sh /usr/local/bin/dcf-gpu-healthcheck
COPY dcf-gpu-telemetry.sh /usr/local/bin/dcf-gpu-telemetry
COPY dcf-comfy-telemetry-watcher.py /usr/local/bin/dcf-comfy-telemetry-watcher
COPY dcf-job-telemetry.sh /usr/local/bin/dcf-job-telemetry
COPY dcf-runtime-audit.sh /usr/local/bin/dcf-runtime-audit
COPY dcf-nginx.conf /etc/nginx/nginx.conf
COPY dcf-gpu-worker.manifest.json /opt/dcf/dcf-gpu-worker.manifest.json
COPY custom-nodes.lock.json /opt/dcf/custom-nodes.lock.json

RUN chmod +x \
      /usr/local/bin/dcf-gpu-entrypoint \
      /usr/local/bin/dcf-comfy-start \
      /usr/local/bin/dcf-jupyter-start \
      /usr/local/bin/dcf-gpu-healthcheck \
      /usr/local/bin/dcf-gpu-telemetry \
      /usr/local/bin/dcf-comfy-telemetry-watcher \
      /usr/local/bin/dcf-job-telemetry \
      /usr/local/bin/dcf-runtime-audit

RUN python - <<'PY'
import torch, triton, jupyter_server_terminals, terminado
assert torch.__version__.startswith("2.13.0")
assert torch.version.cuda == "13.0"
assert triton.__version__ == "3.7.1"
print("torch:", torch.__version__)
print("torch cuda:", torch.version.cuda)
print("triton:", triton.__version__)
print("jupyter_server_terminals:", jupyter_server_terminals.__version__)
print("terminado:", terminado.__version__)
PY

WORKDIR /workspace
EXPOSE 8188 8888

HEALTHCHECK --interval=30s --timeout=10s --start-period=120s --retries=10 \
  CMD dcf-gpu-healthcheck || exit 1

ENTRYPOINT ["/usr/local/bin/dcf-gpu-entrypoint"]
CMD ["start"]
