#!/usr/bin/env bash
set -Eeuo pipefail

# Usage:
#   dcf-job-telemetry <job_id> -- <command ...>
#
# Example:
#   dcf-job-telemetry H3_BASE_001 -- python /workspace/jobs/H3_BASE_001/run.py

JOB_ID="${1:?job_id required}"
shift
[[ "${1:-}" == "--" ]] || { echo "Usage: dcf-job-telemetry <job_id> -- <command...>" >&2; exit 2; }
shift

ROOT="${DCF_WORKSPACE:-/workspace}/jobs/${JOB_ID}"
mkdir -p "$ROOT"

CSV="$ROOT/telemetry.csv"
METRICS="$ROOT/metrics.json"
LOG="$ROOT/job.log"

start_epoch="$(date +%s)"
dcf-gpu-telemetry "$CSV" 1 &
TEL_PID=$!

cleanup() {
  kill "$TEL_PID" >/dev/null 2>&1 || true
  wait "$TEL_PID" >/dev/null 2>&1 || true
}
trap cleanup EXIT

set +e
"$@" > >(tee "$LOG") 2>&1
status=$?
set -e

cleanup
trap - EXIT

end_epoch="$(date +%s)"
wall=$((end_epoch - start_epoch))

python - "$CSV" "$METRICS" "$wall" "$status" <<'PY'
import csv, json, sys, pathlib

csv_path = pathlib.Path(sys.argv[1])
out_path = pathlib.Path(sys.argv[2])
wall = int(sys.argv[3])
status_code = int(sys.argv[4])

rows = list(csv.DictReader(csv_path.open(encoding="utf-8"))) if csv_path.exists() else []

def nums(field):
    vals=[]
    for r in rows:
        try: vals.append(float(r[field]))
        except Exception: pass
    return vals

vram=nums("memory_used_mib")
ram=nums("ram_used_mib")
util=nums("gpu_util_percent")
power=nums("power_w")
temp=nums("temperature_c")
total=nums("memory_total_mib")

peak_vram=max(vram) if vram else None
peak_ram=max(ram) if ram else None
gpu_total=max(total) if total else None

data = {
    "status": "SUCCESS" if status_code == 0 else "FAILED",
    "exit_code": status_code,
    "samples": len(rows),
    "wall_time_seconds": wall,
    "peak_vram_mib": peak_vram,
    "peak_vram_gib": round(peak_vram/1024, 3) if peak_vram is not None else None,
    "gpu_vram_total_mib": gpu_total,
    "gpu_vram_total_gib": round(gpu_total/1024, 3) if gpu_total is not None else None,
    "peak_ram_mib": peak_ram,
    "peak_ram_gib": round(peak_ram/1024, 3) if peak_ram is not None else None,
    "avg_gpu_util_percent": round(sum(util)/len(util), 2) if util else None,
    "avg_power_w": round(sum(power)/len(power), 2) if power else None,
    "max_temperature_c": max(temp) if temp else None,
    "fits_32gb_target_31gib": bool(peak_vram is not None and peak_vram <= 31*1024),
    "margin_to_31gib_mib": round(31*1024-peak_vram, 1) if peak_vram is not None else None
}

out_path.write_text(json.dumps(data, indent=2), encoding="utf-8")
print(json.dumps(data, indent=2))
PY

exit "$status"
