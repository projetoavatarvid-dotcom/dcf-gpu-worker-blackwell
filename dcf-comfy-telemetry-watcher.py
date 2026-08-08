#!/opt/dcf-gpu/bin/python
import csv, json, time, urllib.request
from datetime import datetime, timezone
from pathlib import Path

API = "http://127.0.0.1:8189/history"
WORKSPACE = Path("/workspace")
LIVE = WORKSPACE / "_dcf_gpu_telemetry" / "live.csv"
JOBS = WORKSPACE / "jobs"
STATE = WORKSPACE / "_dcf_gpu_worker" / "telemetry-watcher-state.json"
JOBS.mkdir(parents=True, exist_ok=True)
STATE.parent.mkdir(parents=True, exist_ok=True)

def load_seen():
    if STATE.exists():
        try:
            return set(json.loads(STATE.read_text()).get("seen", []))
        except Exception:
            pass
    return set()

def save_seen(seen):
    STATE.write_text(json.dumps({"seen": sorted(seen)}, indent=2))

def fetch_history():
    with urllib.request.urlopen(API, timeout=5) as r:
        return json.load(r)

def event_times(item):
    status = item.get("status", {})
    start = end = None
    result = status.get("status_str")
    for msg in status.get("messages", []):
        if not isinstance(msg, list) or len(msg) != 2:
            continue
        name, data = msg
        ts = data.get("timestamp")
        if ts is None:
            continue
        if name == "execution_start":
            start = ts / 1000.0
        elif name in ("execution_success", "execution_error", "execution_interrupted"):
            end = ts / 1000.0
    return start, end, result

def parse_ts(s):
    return datetime.strptime(s, "%Y-%m-%dT%H:%M:%SZ").replace(
        tzinfo=timezone.utc
    ).timestamp()

def collect_rows(start, end):
    if not LIVE.exists():
        return []
    with LIVE.open(encoding="utf-8") as f:
        rows = list(csv.DictReader(f))
    out = []
    for r in rows:
        try:
            t = parse_ts(r["timestamp"])
        except Exception:
            continue
        if start - 2 <= t <= end + 2:
            out.append(r)
    return out

def nums(rows, field):
    vals = []
    for r in rows:
        try:
            vals.append(float(r[field]))
        except Exception:
            pass
    return vals

def summarize(prompt_id, item, rows, start, end, result):
    job = JOBS / f"comfy_{prompt_id}"
    job.mkdir(parents=True, exist_ok=True)

    if rows:
        with (job / "telemetry.csv").open("w", newline="", encoding="utf-8") as f:
            w = csv.DictWriter(f, fieldnames=rows[0].keys())
            w.writeheader()
            w.writerows(rows)

    vram = nums(rows, "memory_used_mib")
    total = nums(rows, "memory_total_mib")
    ram = nums(rows, "ram_used_mib")
    util = nums(rows, "gpu_util_percent")
    power = nums(rows, "power_w")
    temp = nums(rows, "temperature_c")

    peak_vram = max(vram) if vram else None
    peak_ram = max(ram) if ram else None
    gpu_total = max(total) if total else None

    metrics = {
        "prompt_id": prompt_id,
        "status": result,
        "wall_time_seconds": round(end - start, 3),
        "samples": len(rows),
        "peak_vram_gib": round(peak_vram/1024, 3) if peak_vram is not None else None,
        "gpu_vram_total_gib": round(gpu_total/1024, 3) if gpu_total is not None else None,
        "peak_ram_gib": round(peak_ram/1024, 3) if peak_ram is not None else None,
        "avg_gpu_util_percent": round(sum(util)/len(util), 2) if util else None,
        "peak_gpu_util_percent": max(util) if util else None,
        "avg_power_w": round(sum(power)/len(power), 2) if power else None,
        "max_power_w": max(power) if power else None,
        "max_temperature_c": max(temp) if temp else None,
        "fits_31gib_target": bool(peak_vram is not None and peak_vram <= 31*1024),
    }

    (job / "metrics.json").write_text(
        json.dumps(metrics, indent=2, ensure_ascii=False),
        encoding="utf-8",
    )
    (job / "history.json").write_text(
        json.dumps(item, indent=2, ensure_ascii=False),
        encoding="utf-8",
    )
    print(json.dumps(metrics, ensure_ascii=False), flush=True)

seen = load_seen()

while True:
    try:
        history = fetch_history()
        changed = False
        for prompt_id, item in history.items():
            if prompt_id in seen:
                continue
            start, end, result = event_times(item)
            completed = bool(item.get("status", {}).get("completed"))
            if completed and start is not None and end is not None:
                summarize(prompt_id, item, collect_rows(start, end), start, end, result)
                seen.add(prompt_id)
                changed = True
        if changed:
            save_seen(seen)
    except Exception as e:
        print(f"[watcher] {type(e).__name__}: {e}", flush=True)
    time.sleep(2)
