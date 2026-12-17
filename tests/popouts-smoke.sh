#!/usr/bin/env bash
set -euo pipefail
exec "$(dirname "$0")/run-shell.sh" <<'EOF'
for name in lockstatus audio; do
    ipc popouts open "$name"
    sleep 0.3
    current="$(ipc popouts current)"
    [ "$current" = "$name" ] || { echo "expected $name, got $current" >&2; exit 1; }
    ipc popouts close
    sleep 0.1
    current="$(ipc popouts current)"
    [ -z "$current" ] || { echo "expected closed, got $current" >&2; exit 1; }
done
EOF
