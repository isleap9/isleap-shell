#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
tests/run-shell.sh <<'EOF'
ipc notifs count | grep -Eq '^[0-9]+$'
ipc notifs isDnd | grep -Eq '^(true|false)$'
EOF
