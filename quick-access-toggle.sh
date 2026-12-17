#!/usr/bin/env bash
set -euo pipefail

ACTIVE_OUTPUT="$(qdbus6 org.kde.KWin /KWin org.kde.KWin.activeOutputName 2>/dev/null || true)"

# Compute 50% height (px) and 5% left/right margins (90% width, matching Yakuake default)
read -r LINES_PX MARGIN_X <<<"$(python3 - "$ACTIVE_OUTPUT" <<'PY'
import json, subprocess, sys

target_name = sys.argv[1] if len(sys.argv) > 1 else ""
try:
    data = json.loads(subprocess.check_output(["kscreen-doctor", "-j"], text=True))
    enabled = [o for o in data.get("outputs", []) if o.get("enabled")]
    target = next((o for o in enabled if o.get("name") == target_name), None)
    if not target:
        target = next((o for o in enabled if o.get("priority") == 1), enabled[0] if enabled else None)
    if target:
        cur_id = target.get("currentModeId")
        mode = next((m for m in target.get("modes", []) if m.get("id") == cur_id), None)
        if mode:
            w = mode["size"]["width"]
            h = mode["size"]["height"]
            if target.get("rotation") in (2, 8):
                w, h = h, w
            scale = float(target.get("scale", 1.0)) or 1.0
            logical_w = w / scale
            logical_h = h / scale
            print(f"{int(round(logical_h * 0.50))}px {int(round(logical_w * 0.05))}")
except Exception:
    pass
PY
)" || true

ARGS=(--instance-group "quick-access-${ACTIVE_OUTPUT:-default}")
if [[ -n "${ACTIVE_OUTPUT:-}" ]]; then
    ARGS+=(-o "output_name=$ACTIVE_OUTPUT")
fi
if [[ -n "${LINES_PX:-}" ]]; then
    ARGS+=(-o "lines=$LINES_PX")
fi
if [[ -n "${MARGIN_X:-}" ]]; then
    ARGS+=(-o "margin_left=$MARGIN_X" -o "margin_right=$MARGIN_X")
fi

exec kitten quick-access-terminal "${ARGS[@]}" "$@"
