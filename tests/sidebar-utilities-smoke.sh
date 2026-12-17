#!/usr/bin/env bash
set -euo pipefail
exec "$(dirname "$0")/run-shell.sh" <<'EOF'
ipc drawers list | tr ',' '\n' | grep -qx utilities
ipc drawers list | tr ',' '\n' | grep -qx sidebar
ipc drawers open utilities
sleep 0.6
[ "$(ipc drawers isOpen utilities)" = "true" ]
ipc drawers close
sleep 0.4
[ "$(ipc drawers isOpen utilities)" = "false" ]
ipc drawers open sidebar
sleep 0.6
[ "$(ipc drawers isOpen sidebar)" = "true" ]
ipc drawers close
sleep 0.4
[ "$(ipc drawers isOpen sidebar)" = "false" ]
ipc drawers toggle sidebar
sleep 0.6
[ "$(ipc drawers isOpen sidebar)" = "true" ]
ipc drawers close
sleep 0.4
ipc toaster info "Test" "Hello" "info"
sleep 0.3
[ "$(ipc toaster count)" -ge 1 ]
ipc toaster clear
EOF
