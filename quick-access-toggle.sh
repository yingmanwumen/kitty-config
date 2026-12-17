#!/usr/bin/env bash
set -euo pipefail

# Compute 70% of the primary enabled output's logical height in pixels
LINES_PX="$(python3 - <<'PY'
import json, subprocess

try:
    data = json.loads(subprocess.check_output(["kscreen-doctor", "-j"], text=True))
    enabled = [o for o in data.get("outputs", []) if o.get("enabled")]
    primary = next((o for o in enabled if o.get("priority") == 1), enabled[0] if enabled else None)
    if primary:
        cur_id = primary.get("currentModeId")
        mode = next((m for m in primary.get("modes", []) if m.get("id") == cur_id), None)
        if mode:
            w = mode["size"]["width"]
            h = mode["size"]["height"]
            # rotation 2 (90 deg) or 8 (270 deg) swaps width and height
            if primary.get("rotation") in (2, 8):
                w, h = h, w
            scale = float(primary.get("scale", 1.0)) or 1.0
            logical_h = h / scale
            print(f"{int(round(logical_h * 0.70))}px")
except Exception:
    pass
PY
)"

if [[ -n "$LINES_PX" ]]; then
    exec kitten quick-access-terminal -o "lines=$LINES_PX" "$@"
else
    exec kitten quick-access-terminal "$@"
fi
