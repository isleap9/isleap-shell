#!/usr/bin/env bash
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TMP="$(mktemp -d "${TMPDIR:-/tmp}/isleap-wallpaper-canvas.XXXXXX")"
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
    "$XDG_CONFIG_HOME" "$XDG_STATE_HOME" "$XDG_CACHE_HOME" "$XDG_DATA_HOME" "$TMP/probe"
ln -s "$REPO" "$HOME/Documents/GitHub/isleap-shell"
for name in config services components daemons; do
    ln -s "$REPO/quickshell/$name" "$TMP/probe/$name"
done
ln -s "$REPO/quickshell/modules" "$TMP/probe/modules"
cp "$REPO/tests/fixtures/wallpaper-canvas-probe/shell.qml" "$TMP/probe/shell.qml"
printf '{"general":{},"lock":{},"utilities":{}}\n' >"$HOME/.config/isleap-shell/config.json"
printf '{}\n' >"$HOME/.local/state/isleap-shell/launcher.json"

python3 - "$HOME/Pictures/Wallpapers/a.png" "$HOME/Pictures/Wallpapers/b #2?.png" <<'PY'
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


open(sys.argv[1], "wb").write(png((220, 40, 80)))
open(sys.argv[2], "wb").write(png((40, 90, 220)))
PY

B_PATH="$HOME/Pictures/Wallpapers/b #2?.png"
SRC_A="file://$HOME/Pictures/Wallpapers/a.png"
SRC_B="$(python3 - "$B_PATH" <<'PY'
import sys
import urllib.parse
print("file://" + urllib.parse.quote(sys.argv[1]))
PY
)"
SRC_VIDEO="file://$HOME/Pictures/Wallpapers/broken.mp4"
printf 'not a video\n' >"$HOME/Pictures/Wallpapers/broken.mp4"
export SRC_A SRC_B SRC_VIDEO

qs -p "$TMP/probe" --no-color >"$LOG" 2>&1 &
PID=$!
ready=0
for _ in $(seq 1 120); do
    if grep -q "Configuration Loaded" "$LOG"; then ready=1; break; fi
    if ! kill -0 "$PID" 2>/dev/null; then break; fi
    sleep 0.1
done
if [ "$ready" != 1 ]; then
    echo "canvas probe failed to load" >&2
    cat "$LOG" >&2
    exit 1
fi

ipc() { qs ipc --pid "$PID" call probe "$@"; }

wait_state() {
    local desc="$1" condition="$2"
    local out=""
    for _ in $(seq 1 60); do
        out="$(ipc state 2>/dev/null || true)"
        if [ -n "$out" ] && python3 -c "import json,os,sys; d=json.load(sys.stdin); sys.exit(0 if ($condition) else 1)" <<<"$out"; then
            return 0
        fi
        sleep 0.1
    done
    echo "timed out waiting for: $desc" >&2
    echo "state: $out" >&2
    return 1
}

ipc setScale 0 >/dev/null
ipc setCanvas "$SRC_A" image crossfade true >/dev/null
wait_state "initial A" 'd["currentSource"] == os.environ["SRC_A"] and d["hasCurrent"] and not d["transitioning"] and d["nonEmpty"] == [os.environ["SRC_A"]]'
ipc setCanvas "$SRC_B" image crossfade true >/dev/null
wait_state "zero-duration B commits" 'd["currentSource"] == os.environ["SRC_B"] and d["hasCurrent"] and not d["transitioning"] and d["progress"] == 1 and d["nonEmpty"] == [os.environ["SRC_B"]]'
ipc setCanvas "$SRC_A" image crossfade true >/dev/null
wait_state "zero-duration A returns" 'd["currentSource"] == os.environ["SRC_A"] and d["hasCurrent"] and not d["transitioning"] and d["progress"] == 1 and d["nonEmpty"] == [os.environ["SRC_A"]]'

ipc setScale 1 >/dev/null
ipc setCanvas "$SRC_B" image crossfade true >/dev/null
wait_state "mid-transition active" 'd["transitioning"] and d["currentSource"] == os.environ["SRC_A"]'
ipc setCanvas "$SRC_A" image crossfade true >/dev/null
wait_state "mid-transition latest wins" 'd["currentSource"] == os.environ["SRC_A"] and d["hasCurrent"] and not d["transitioning"] and d["progress"] == 1 and d["nonEmpty"] == [os.environ["SRC_A"]]'

ipc setCanvas "$SRC_VIDEO" video zoom false >/dev/null
sleep 1.0
wait_state "failed paused video keeps current" 'd["currentSource"] == os.environ["SRC_A"] and d["currentKind"] == "image" and d["hasCurrent"] and not d["transitioning"] and d["progress"] == 1 and d["nonEmpty"] == [os.environ["SRC_A"]]'

kill "$PID" 2>/dev/null || true
wait "$PID" 2>/dev/null || true
PID=""
bad="$(grep -E "ERROR|WARN" "$LOG" | grep -Ev "Quickshell was built against Qt|Could not register notification server|Registration will be attempted again|Invalid path data; path truncated|Could not open media. FFmpeg error description: Invalid data found when processing input" || true)"
if [ -n "$bad" ]; then
    echo "unexpected probe log lines:" >&2
    printf '%s\n' "$bad" >&2
    exit 1
fi
echo "wallpaper canvas smoke passed"
