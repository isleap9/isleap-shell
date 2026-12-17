#!/usr/bin/env bash
set -uo pipefail
REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
LOG="$(mktemp "${TMPDIR:-/tmp}/isleap-shell-test.XXXXXX.log")"
qs -p "$REPO/quickshell" --no-color >"$LOG" 2>&1 &
PID=$!
cleanup() { kill "$PID" 2>/dev/null; wait "$PID" 2>/dev/null; }
trap cleanup EXIT
ready=0
for _ in $(seq 1 120); do
    if grep -q "Configuration Loaded" "$LOG"; then ready=1; break; fi
    if ! kill -0 "$PID" 2>/dev/null; then break; fi
    sleep 0.1
done
if [ "$ready" != 1 ]; then echo "shell failed to load:" >&2; cat "$LOG" >&2; exit 1; fi
ipc() { qs ipc --pid "$PID" call "$@"; }
export PID
export -f ipc
script="$(cat)"
bash -euo pipefail -c "$script"
rc=$?
sleep 0.3
cleanup
trap - EXIT
bad="$(grep -E "ERROR|WARN" "$LOG" | grep -Ev "Quickshell was built against Qt|Could not register notification server|Registration will be attempted again|Invalid path data; path truncated" || true)"
if [ "$rc" = 0 ] && [ -n "$bad" ]; then
    echo "unexpected shell log lines:" >&2
    printf '%s\n' "$bad" >&2
    rc=1
fi
if [ "$rc" != 0 ]; then echo "--- shell log ---" >&2; cat "$LOG" >&2; fi
rm -f "$LOG"
exit "$rc"
