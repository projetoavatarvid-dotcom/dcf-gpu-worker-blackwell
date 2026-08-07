#!/usr/bin/env bash
set -Eeuo pipefail

OUT="${1:-${DCF_TELEMETRY_ROOT:-/workspace/_dcf_gpu_telemetry}/gpu.csv}"
INTERVAL="${2:-1}"

mkdir -p "$(dirname "$OUT")"
echo "timestamp,gpu_index,gpu_name,memory_used_mib,memory_total_mib,gpu_util_percent,power_w,temperature_c,ram_used_mib,ram_total_mib" > "$OUT"

while true; do
  ts="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
  read -r ram_total_kb ram_used_kb < <(
    awk '
      /^MemTotal:/ {total=$2}
      /^MemAvailable:/ {avail=$2}
      END {print total, total-avail}
    ' /proc/meminfo
  )
  ram_total_mib=$((ram_total_kb / 1024))
  ram_used_mib=$((ram_used_kb / 1024))

  nvidia-smi \
    --query-gpu=index,name,memory.used,memory.total,utilization.gpu,power.draw,temperature.gpu \
    --format=csv,noheader,nounits |
  while IFS=',' read -r idx name memused memtotal util power temp; do
    trim() { echo "$1" | xargs; }
    echo "$ts,$(trim "$idx"),$(trim "$name"),$(trim "$memused"),$(trim "$memtotal"),$(trim "$util"),$(trim "$power"),$(trim "$temp"),$ram_used_mib,$ram_total_mib" >> "$OUT"
  done

  sleep "$INTERVAL"
done
