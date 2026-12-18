#!/usr/bin/env bash
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
FIXTURE="$REPO/tests/fixtures/settings-reset-probe"
TMP="$(mktemp -d "${TMPDIR:-/tmp}/isleap-settings-reset.XXXXXX")"
LOG="$TMP/probe.log"
PID=""

cleanup() {
    local rc=$?
    if [ -n "$PID" ]; then
        kill "$PID" 2>/dev/null || true
        wait "$PID" 2>/dev/null || true
    fi
    if [ "$rc" -ne 0 ] && [ -f "$LOG" ]; then
        echo "--- probe log ---" >&2
        cat "$LOG" >&2
    fi
    rm -rf "$TMP"
}
trap cleanup EXIT

export HOME="$TMP/home"
export XDG_CONFIG_HOME="$TMP/config"
export XDG_STATE_HOME="$TMP/state"
export XDG_CACHE_HOME="$TMP/cache"
export XDG_DATA_HOME="$TMP/data"
mkdir -p "$HOME/.config/isleap-shell" "$HOME/.local/state/isleap-shell" \
    "$HOME/Documents/GitHub" "$HOME/Pictures/Wallpapers" \
    "$XDG_CONFIG_HOME" "$XDG_STATE_HOME" "$XDG_CACHE_HOME" "$XDG_DATA_HOME" \
    "$TMP/bin" "$TMP/probe"
ln -s "$REPO" "$HOME/Documents/GitHub/isleap-shell"
printf '{}\n' >"$HOME/.local/state/isleap-shell/launcher.json"

# Keep wallpaper fallback checks local and side-effect free.
cat >"$TMP/bin/awww" <<'SH'
#!/usr/bin/env bash
exit 1
SH
cat >"$TMP/bin/awww-daemon" <<'SH'
#!/usr/bin/env bash
exit 0
SH
chmod +x "$TMP/bin/awww" "$TMP/bin/awww-daemon"
export PATH="$TMP/bin:$PATH"

CFG="$HOME/.config/isleap-shell"
python3 - "$HOME/seed-avatar.png" "$HOME/seed-logo.png" <<'PY'
import struct
import sys
import zlib


def chunk(tag, data):
    return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)


def png(rgb):
    width = height = 8
    raw = b"".join(b"\x00" + bytes(rgb) * width for _ in range(height))
    return (b"\x89PNG\r\n\x1a\n"
            + chunk(b"IHDR", struct.pack(">IIBBBBB", width, height, 8, 2, 0, 0, 0))
            + chunk(b"IDAT", zlib.compress(raw))
            + chunk(b"IEND", b""))


for path in sys.argv[1:]:
    with open(path, "wb") as handle:
        handle.write(png((220, 40, 80)))
PY
python3 "$FIXTURE/checks.py" seed "$CFG/config.json" "$CFG/tokens.json"

PROBE="$TMP/probe"
for name in config services components daemons modules; do
    ln -s "$REPO/quickshell/$name" "$PROBE/$name"
done
cp "$FIXTURE/shell.qml" "$PROBE/shell.qml"

qs -p "$PROBE" --no-color >"$LOG" 2>&1 &
PID=$!
ready=0
for _ in $(seq 1 120); do
    if grep -q "Configuration Loaded" "$LOG"; then ready=1; break; fi
    if ! kill -0 "$PID" 2>/dev/null; then break; fi
    sleep 0.1
done
if [ "$ready" != 1 ]; then
    echo "reset probe failed to load" >&2
    cat "$LOG" >&2
    exit 1
fi

ipc() { qs ipc --pid "$PID" call resetprobe "$@"; }

wait_config() {
    local group="$1"
    for _ in $(seq 1 60); do
        if python3 "$FIXTURE/checks.py" check-config "$CFG/config.json" "$group" 2>/dev/null; then
            return 0
        fi
        sleep 0.1
    done
    python3 "$FIXTURE/checks.py" check-config "$CFG/config.json" "$group" || true
    echo "config reset did not persist defaults for group: $group" >&2
    return 1
}

reset_page() {
    local name="$1"
    local group="$2"
    local result
    result="$(ipc reset "$name")"
    if [ "$result" != "ok" ]; then
        echo "resetPage($name) failed: $result" >&2
        return 1
    fi
    wait_config "$group"
}

reset_page appearance appearance
reset_page animations animations
reset_page wallpaper wallpaper
reset_page background background
reset_page sidebar sidebar
reset_page osd osd
reset_page session session
reset_page apps apps
reset_page language language
reset_page files files
reset_page tokens tokens

for _ in $(seq 1 60); do
    if python3 "$FIXTURE/checks.py" check-tokens "$CFG/tokens.json" 2>/dev/null; then
        break
    fi
    sleep 0.1
done
python3 "$FIXTURE/checks.py" check-tokens "$CFG/tokens.json"
printf '{}\n' >"$TMP/expected-tokens"
cmp -s "$TMP/expected-tokens" "$CFG/tokens.json" || {
    echo "reset tokens.json did not become an empty object" >&2
    exit 1
}
[ "$(ipc fontUi)" = "Rubik" ]
[ "$(ipc fontMono)" = "JetBrains Mono" ]
[ "$(ipc tokenValue radii.card)" = "24" ]
[ "$(ipc tokenOverridden radii.card)" = "false" ]

python3 "$FIXTURE/checks.py" check-config "$CFG/config.json" all

kill "$PID" 2>/dev/null || true
wait "$PID" 2>/dev/null || true
PID=""
bad="$(grep -E "ERROR|WARN" "$LOG" | grep -Ev "Quickshell was built against Qt" || true)"
if [ -n "$bad" ]; then
    echo "unexpected probe log lines:" >&2
    printf '%s\n' "$bad" >&2
    exit 1
fi
echo "settings reset runtime smoke passed"
