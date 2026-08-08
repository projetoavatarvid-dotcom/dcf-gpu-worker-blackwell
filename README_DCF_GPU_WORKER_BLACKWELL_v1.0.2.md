# DCF GPU WORKER BLACKWELL v1.0.2

Patch de rede/servicos sobre v1.0.1.

## Correcoes

- ComfyUI continua publico em `8188`, mas `/` e servido pelo nginx sem redirect externo.
- ComfyUI interno permanece em `127.0.0.1:8189`.
- JupyterLab passa a rodar internamente em `127.0.0.1:8890`.
- nginx publica JupyterLab em `8888` com suporte a WebSocket.
- Terminais do Jupyter sao explicitamente habilitados.
- `READY` so e gravado depois que ComfyUI e Jupyter respondem internamente e via proxy local.
- Logs dos servicos aparecem no stdout do container e continuam salvos em `/workspace/_dcf_gpu_worker/`.

## Template RunPod

Nao precisa mudar as portas:
- HTTP 8188 = ComfyUI
- HTTP 8888 = JupyterLab

Troque apenas a imagem para:

`ghcr.io/projetoavatarvid-dotcom/dcf-gpu-worker-blackwell:v1.0.2`
