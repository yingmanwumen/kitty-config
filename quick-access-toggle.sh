#!/usr/bin/env bash
set -euo pipefail

SOCKET="unix:/tmp/kitty-qat"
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

if kitten @ --to "$SOCKET" ls >/dev/null 2>&1; then
    RESIZE_ARGS=(--to "$SOCKET" resize-os-window --action=os-panel --incremental)
    [[ -n "${ACTIVE_OUTPUT:-}" ]] && RESIZE_ARGS+=("output-name=$ACTIVE_OUTPUT")
    [[ -n "${LINES_PX:-}" ]] && RESIZE_ARGS+=("lines=$LINES_PX")
    [[ -n "${MARGIN_X:-}" ]] && RESIZE_ARGS+=("margin-left=$MARGIN_X" "margin-right=$MARGIN_X")
    kitten @ "${RESIZE_ARGS[@]}" >/dev/null 2>&1 || true
    exec kitten quick-access-terminal --instance-group quick-access --listen-on "$SOCKET" "$@"
fi

rm -f /tmp/kitty-qat
ARGS=(--instance-group quick-access --listen-on "$SOCKET")
[[ -n "${ACTIVE_OUTPUT:-}" ]] && ARGS+=(-o "output_name=$ACTIVE_OUTPUT")
[[ -n "${LINES_PX:-}" ]] && ARGS+=(-o "lines=$LINES_PX")
[[ -n "${MARGIN_X:-}" ]] && ARGS+=(-o "margin_left=$MARGIN_X" -o "margin_right=$MARGIN_X")

exec kitten quick-access-terminal "${ARGS[@]}" "$@"
