# DCF GPU WORKER BLACKWELL v1.0.1

Mudanças:
- JupyterLab automático na porta HTTP 8888.
- nginx na porta 8188, redirecionando `/` para `/index.html` e encaminhando API/WebSocket ao ComfyUI interno.
- Telemetria contínua e resumo automático por prompt do ComfyUI.

Saída automática por geração:
`/workspace/jobs/comfy_<prompt_id>/telemetry.csv`
`/workspace/jobs/comfy_<prompt_id>/metrics.json`
`/workspace/jobs/comfy_<prompt_id>/history.json`

Template RunPod:
- imagem `ghcr.io/projetoavatarvid-dotcom/dcf-gpu-worker-blackwell:v1.0.1`
- HTTP 8188 = ComfyUI
- HTTP 8888 = JupyterLab

Variável opcional:
`DCF_JUPYTER_TOKEN=<token>`
