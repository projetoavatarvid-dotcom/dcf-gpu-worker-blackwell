# DCF GPU WORKER BLACKWELL v1.0

Imagem Docker do Digital Clone Framework para executar o ComfyUI-Blackwell em GPUs NVIDIA Blackwell na RunPod.

## Ambiente de referência auditado

A v1.0 foi definida a partir de um Pod funcional com:

- NVIDIA RTX PRO 4500 Blackwell
- Driver 580.159.04
- Compute Capability 12.0
- Python 3.12.3
- PyTorch 2.13.0+cu130
- CUDA 13.0
- Triton 3.7.1
- comfy-kitchen 0.2.26
- ComfyUI commit `6f7cd7fceaaf60d2669b554936394a7412c6fde5`

SageAttention e xFormers não faziam parte do ambiente homologado e, portanto, não entram na v1.0.0.

## Arquitetura

A imagem contém o runtime GPU. O Network Volume continua contendo:

```text
/workspace/
├── models/
├── projects/ComfyUI-Blackwell/
├── workflows/
├── inputs/
├── outputs/
└── jobs/
```

O ComfyUI é iniciado automaticamente a partir de:

```text
/workspace/projects/ComfyUI-Blackwell
```

## Porta ComfyUI

A imagem expõe a porta:

```text
8188/tcp
```

e inicia o ComfyUI com:

```text
--listen 0.0.0.0 --port 8188
```

No template da RunPod, exponha `8188` como porta HTTP.

## Network Volume DCF

Configuração atual:

```text
Network Volume ID: 80zgznqvtq
Mount path:        /workspace
```

## Telemetria por job

Exemplo:

```bash
dcf-job-telemetry H3_BASE_001 -- python /workspace/jobs/H3_BASE_001/run.py
```

O job cria:

```text
/workspace/jobs/H3_BASE_001/
├── telemetry.csv
├── metrics.json
└── job.log
```

`metrics.json` inclui peak VRAM, peak RAM, tempo, utilização média, potência média, temperatura máxima e o teste de compatibilidade com a meta de 31 GiB.

## Publicação

Crie um repositório público chamado:

```text
dcf-gpu-worker-blackwell
```

Depois faça o primeiro push e publique a tag:

```bash
git tag v1.0.0
git push origin v1.0.0
```

O GitHub Actions construirá:

```text
ghcr.io/projetoavatarvid-dotcom/dcf-gpu-worker-blackwell:v1.0.0
```

## RunPod

Use a imagem acima no Pod/Template GPU, monte o Network Volume em `/workspace` e exponha a porta HTTP 8188.

## Modos de inicialização

Padrão:

```text
DCF_START_MODE=auto
```

inicia o ComfyUI.

Para diagnóstico sem iniciar o ComfyUI:

```text
DCF_START_MODE=idle
```

## Healthcheck

O container só fica saudável quando:

1. `nvidia-smi` funciona;
2. `torch.cuda.is_available()` é verdadeiro;
3. `/object_info` responde em `127.0.0.1:8188`.

## Observação sobre o lock Python

`requirements-blackwell.lock.txt` é a captura integral do ambiente funcional auditado. O build usa também o índice oficial PyTorch CUDA 13.0 para resolver wheels CUDA quando necessário.
