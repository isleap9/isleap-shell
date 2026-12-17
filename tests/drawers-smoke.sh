#!/usr/bin/env bash
set -euo pipefail
exec "$(dirname "$0")/run-shell.sh" <<'EOF'
ipc drawers list | grep -q dashboard || { echo "dashboard missing" >&2; exit 1; }
ipc drawers list | grep -q power || { echo "power missing" >&2; exit 1; }
ipc drawers open dashboard
sleep 0.5
[ "$(ipc drawers isOpen dashboard)" = "true" ] || { echo "dashboard did not open" >&2; exit 1; }
ipc dashboard tab weather
[ "$(ipc dashboard current)" = "weather" ] || { echo "dashboard tab did not switch" >&2; exit 1; }
ipc drawers open power
sleep 0.5
[ "$(ipc drawers isOpen power)" = "true" ] || { echo "power did not open" >&2; exit 1; }
ipc drawers close
sleep 0.3
[ "$(ipc drawers isOpen power)" = "false" ] || { echo "power did not close" >&2; exit 1; }
ipc drawers open controlcenter
sleep 0.5
[ "$(ipc drawers isOpen controlcenter)" = "true" ] || { echo "controlcenter did not open" >&2; exit 1; }
ipc drawers close
sleep 0.3
[ "$(ipc drawers isOpen controlcenter)" = "false" ] || { echo "controlcenter did not close" >&2; exit 1; }
EOF
