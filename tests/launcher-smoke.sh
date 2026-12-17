#!/usr/bin/env bash
set -euo pipefail
exec "$(dirname "$0")/run-shell.sh" <<'EOF'
ipc drawers list | grep -q launcher || { echo "launcher missing from drawers list" >&2; exit 1; }
ipc drawers open launcher
sleep 0.5
[ "$(ipc drawers isOpen launcher)" = "true" ] || { echo "launcher did not open" >&2; exit 1; }
ipc drawers close
sleep 0.3
[ "$(ipc drawers isOpen launcher)" = "false" ] || { echo "launcher did not close" >&2; exit 1; }
EOF
