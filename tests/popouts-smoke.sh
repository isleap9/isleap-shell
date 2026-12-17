#!/usr/bin/env bash
set -euo pipefail
exec "$(dirname "$0")/run-shell.sh" <<'EOF'
for name in lockstatus audio activewindow network wirelesspassword bluetooth battery kblayout; do
    ipc popouts open "$name"
    sleep 0.3
    current="$(ipc popouts current)"
    [ "$current" = "$name" ] || { echo "expected $name, got $current" >&2; exit 1; }
    ipc popouts close
    sleep 0.1
    current="$(ipc popouts current)"
    [ -z "$current" ] || { echo "expected closed, got $current" >&2; exit 1; }
done
ipc popouts open activewindow
sleep 0.3
ipc popouts detach winfo
sleep 0.4
current="$(ipc popouts current)"
[ "$current" = "winfo" ] || { echo "expected winfo, got $current" >&2; exit 1; }
ipc popouts close
sleep 0.1
current="$(ipc popouts current)"
[ -z "$current" ] || { echo "expected closed, got $current" >&2; exit 1; }
ipc popouts open traymenu
sleep 0.2
current="$(ipc popouts current)"
[ -z "$current" ] || { echo "expected traymenu no-op, got $current" >&2; exit 1; }
EOF
