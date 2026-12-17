#!/usr/bin/env bash
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TMP="$(mktemp -d "${TMPDIR:-/tmp}/isleap-wallpaper-smoke.XXXXXX")"
cleanup() { rm -rf "$TMP"; }
trap cleanup EXIT

export HOME="$TMP/home"
export XDG_CONFIG_HOME="$TMP/config"
export XDG_STATE_HOME="$TMP/state"
export XDG_CACHE_HOME="$TMP/cache"
export XDG_DATA_HOME="$TMP/data"
mkdir -p "$HOME/.config/isleap-shell" "$HOME/.local/state/isleap-shell" \
    "$HOME/Documents/GitHub" "$HOME/Pictures/Wallpapers" \
    "$XDG_CONFIG_HOME" "$XDG_STATE_HOME" "$XDG_CACHE_HOME" "$XDG_DATA_HOME" "$TMP/bin"
ln -s "$REPO" "$HOME/Documents/GitHub/isleap-shell"
printf '{}\n' >"$HOME/.local/state/isleap-shell/launcher.json"

CFG="$HOME/.config/isleap-shell"
MON="$CFG/monitors"
WALL_A="$HOME/Pictures/Wallpapers/a.png"
WALL_B="$HOME/Pictures/Wallpapers/b.png"
TINY_GIF="$HOME/Pictures/Wallpapers/tiny.gif"
python3 - "$WALL_A" "$WALL_B" "$TINY_GIF" <<'PY'
import base64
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
open(sys.argv[3], "wb").write(base64.b64decode("R0lGODlhAQABAIAAAAAAAP///ywAAAAAAQABAAACAUwAOw=="))
PY

monitors_json="$(hyprctl monitors -j)"
mapfile -t monitors < <(python3 -c 'import json,sys; print("\n".join(m["name"] for m in json.load(sys.stdin)))' <<<"$monitors_json")
FOCUSED_MONITOR="$(python3 -c 'import json,sys; data=json.load(sys.stdin); print(next((m["name"] for m in data if m.get("focused")), ""))' <<<"$monitors_json")"
if [ "${#monitors[@]}" -eq 0 ] || [ -z "$FOCUSED_MONITOR" ]; then
    echo "wallpaper smoke requires at least one Hyprland monitor" >&2
    exit 1
fi
for name in "${monitors[@]}"; do
    mkdir -p "$MON/$name"
    printf '{}\n' >"$MON/$name/config.json"
done

export CFG MON FOCUSED_MONITOR WALL_A WALL_B TINY_GIF

FAKE_AWWW_LOG="$TMP/fake-awww.log"
FAKE_AWWW_STATE="$TMP/awww-daemon.state"
FAKE_AWWW_SURFACE="$TMP/fake-awww.surface"
: >"$FAKE_AWWW_LOG"
: >"$FAKE_AWWW_SURFACE"
export FAKE_AWWW_LOG FAKE_AWWW_STATE FAKE_AWWW_SURFACE

cat >"$TMP/bin/awww" <<'SH'
#!/usr/bin/env bash
set -euo pipefail
: "${FAKE_AWWW_LOG:?}"
: "${FAKE_AWWW_STATE:?}"
: "${FAKE_AWWW_SURFACE:?}"
printf 'awww %s\n' "$*" >>"$FAKE_AWWW_LOG"
case "${1:-}" in
query)
    [ -f "$FAKE_AWWW_STATE" ]
    ;;
kill)
    rm -f "$FAKE_AWWW_STATE"
    ;;
img)
    sleep 0.4
    printf '%s\n' "${@: -1}" >"$FAKE_AWWW_SURFACE"
    ;;
*)
    ;;
esac
SH

cat >"$TMP/bin/awww-daemon" <<'SH'
#!/usr/bin/env bash
set -euo pipefail
: "${FAKE_AWWW_LOG:?}"
: "${FAKE_AWWW_STATE:?}"
printf 'awww-daemon %s\n' "$*" >>"$FAKE_AWWW_LOG"
sleep 0.4
touch "$FAKE_AWWW_STATE"
exit 0
SH
chmod +x "$TMP/bin/awww" "$TMP/bin/awww-daemon"
export PATH="$TMP/bin:$PATH"

python3 - "$CFG/config.json" "$WALL_A" <<'PY'
import json
import sys

with open(sys.argv[1], "w") as f:
    json.dump({
        "general": {},
        "lock": {},
        "utilities": {},
        "background": {
            "enabled": True,
            "wallpaperEnabled": True,
            "wallpaperTransition": "crossfade"
        },
        "appearance": {"wallpaper": sys.argv[2]}
    }, f)
    f.write("\n")
PY

touch "$FAKE_AWWW_STATE"

"$REPO/tests/run-shell.sh" <<'EOF'
OVERLAY="$MON/$FOCUSED_MONITOR/config.json"

wait_for() {
    local desc="$1" cond="$2"
    for _ in $(seq 1 80); do
        if eval "$cond"; then
            return 0
        fi
        sleep 0.1
    done
    echo "timed out waiting for: $desc" >&2
    cat "$FAKE_AWWW_LOG" >&2 || true
    return 1
}

set_transition() {
    python3 - "$CFG/config.json" "$1" <<'PY'
import json
import sys

path, value = sys.argv[1], sys.argv[2]
with open(path) as f:
    data = json.load(f)
data.setdefault("background", {})["wallpaperTransition"] = value
with open(path, "w") as f:
    json.dump(data, f)
PY
}

wait_for "stale daemon stopped at startup" '[ ! -f "$FAKE_AWWW_STATE" ] && grep -q "^awww kill" "$FAKE_AWWW_LOG"'
! grep -q "^awww img" "$FAKE_AWWW_LOG"
! grep -q "^awww-daemon" "$FAKE_AWWW_LOG"
wait_for "wallpaper IPC available" '[ "$(ipc wallpaper get)" = "$WALL_A" ]'

printf '{"background":{"wallpaperEnabled":false}}\n' >"$OVERLAY"
wait_for "fallback scoped awww apply" 'grep -q "^awww img --outputs $FOCUSED_MONITOR $WALL_A$" "$FAKE_AWWW_LOG" && [ -f "$FAKE_AWWW_STATE" ]'
printf '{"background":{"wallpaperEnabled":true}}\n' >"$OVERLAY"
wait_for "in-shell restores no daemon" '[ ! -f "$FAKE_AWWW_STATE" ] && [ "$(grep -c "^awww kill" "$FAKE_AWWW_LOG")" -ge 2 ] && [ "$(grep -c "^awww img" "$FAKE_AWWW_LOG")" -eq 1 ]'
printf '{"background":{"enabled":false}}\n' >"$OVERLAY"
wait_for "background disabled fallback apply" '[ -f "$FAKE_AWWW_STATE" ] && [ "$(grep -c "^awww img --outputs $FOCUSED_MONITOR $WALL_A$" "$FAKE_AWWW_LOG")" -eq 2 ]'
printf '{}\n' >"$OVERLAY"
wait_for "in-shell restores after enabled gate" '[ ! -f "$FAKE_AWWW_STATE" ] && [ "$(grep -c "^awww kill" "$FAKE_AWWW_LOG")" -ge 3 ] && [ "$(grep -c "^awww img" "$FAKE_AWWW_LOG")" -eq 2 ]'

ipc wallpaper set "$WALL_B" >/dev/null
wait_for "wallpaper set B" '[ "$(ipc wallpaper get)" = "$WALL_B" ]'
sleep 0.8
for transition in fade zoom wipe-left not-a-transition; do
    set_transition "$transition"
    sleep 0.2
    if [ "$(ipc wallpaper get)" = "$WALL_A" ]; then target="$WALL_B"; else target="$WALL_A"; fi
    ipc wallpaper set "$target" >/dev/null
    wait_for "transition $transition" '[ "$(ipc wallpaper get)" = "'"$target"'" ]'
    sleep 0.8
done

ipc wallpaper set "$TINY_GIF" >/dev/null
wait_for "gif wallpaper set" '[ "$(ipc wallpaper get)" = "$TINY_GIF" ]'
sleep 0.5
[ ! -f "$FAKE_AWWW_STATE" ]
[ "$(grep -c "^awww img" "$FAKE_AWWW_LOG")" -eq 2 ]
ipc wallpaper set "$WALL_A" >/dev/null
wait_for "wallpaper restored after gif" '[ "$(ipc wallpaper get)" = "$WALL_A" ]'
sleep 0.5

MISSING="$HOME/Pictures/Wallpapers/missing.png"
ipc wallpaper set "$MISSING" >/dev/null
wait_for "missing wallpaper set" '[ "$(ipc wallpaper get)" = "$MISSING" ]'
sleep 0.4
ipc wallpaper set "$WALL_A" >/dev/null
wait_for "wallpaper restored after missing" '[ "$(ipc wallpaper get)" = "$WALL_A" ]'
sleep 0.5

printf '{"background":{"wallpaperEnabled":false}}\n' >"$OVERLAY"
wait_for "third daemon spawn logged" '[ "$(grep -c "^awww-daemon" "$FAKE_AWWW_LOG")" -ge 3 ]'
ipc wallpaper set "$WALL_B" >/dev/null
wait_for "latest B applied after startup" 'grep -q "^awww img --outputs $FOCUSED_MONITOR $WALL_B$" "$FAKE_AWWW_LOG" && [ -f "$FAKE_AWWW_STATE" ]'
[ "$(grep -c "^awww-daemon" "$FAKE_AWWW_LOG")" -eq 3 ]
wait_for "startup B surface applied" '[ "$(cat "$FAKE_AWWW_SURFACE")" = "$WALL_B" ]'
sleep 0.1

ipc wallpaper set "$WALL_A" >/dev/null
wait_for "in-flight A img logged" '[ "$(grep -c "^awww img --outputs $FOCUSED_MONITOR $WALL_A$" "$FAKE_AWWW_LOG")" -ge 3 ]'
ipc wallpaper set "$WALL_B" >/dev/null
wait_for "B reapplied after stale A completion" '[ "$(grep -c "^awww img --outputs $FOCUSED_MONITOR $WALL_B$" "$FAKE_AWWW_LOG")" -ge 2 ] && [ "$(cat "$FAKE_AWWW_SURFACE")" = "$WALL_B" ]'
printf '{}\n' >"$OVERLAY"
wait_for "rapid scenario returns in-shell" '[ ! -f "$FAKE_AWWW_STATE" ] && [ "$(grep -c "^awww kill" "$FAKE_AWWW_LOG")" -ge 4 ]'
ipc wallpaper set "$WALL_A" >/dev/null
wait_for "final wallpaper restored" '[ "$(ipc wallpaper get)" = "$WALL_A" ]'
EOF

python3 - "$FAKE_AWWW_LOG" "$FOCUSED_MONITOR" "$WALL_A" "$WALL_B" "$CFG/config.json" "$MON/$FOCUSED_MONITOR/config.json" "$FAKE_AWWW_STATE" "$FAKE_AWWW_SURFACE" <<'PY'
import json
import os
import sys

(log_path, monitor, wall_a, wall_b, config_path, overlay_path,
 state_path, surface_path) = sys.argv[1:]
with open(log_path) as f:
    lines = [line.rstrip("\n") for line in f if line.strip()]
img = [line for line in lines if line.startswith("awww img")]
assert img, lines
assert all(line.startswith(f"awww img --outputs {monitor} ") for line in img), img
assert sum(1 for line in img if line.endswith(f" {wall_a}")) >= 3, img
assert sum(1 for line in img if line.endswith(f" {wall_b}")) >= 2, img
assert img[-1] == f"awww img --outputs {monitor} {wall_b}", img
assert sum(1 for line in lines if line.startswith("awww-daemon")) == 3, lines
assert sum(1 for line in lines if line == "awww kill") >= 4, lines
with open(config_path) as f:
    config = json.load(f)
assert config["appearance"]["wallpaper"] == wall_a, config["appearance"]
with open(overlay_path) as f:
    overlay = json.load(f)
assert overlay == {}, overlay
assert not os.path.exists(state_path)
with open(surface_path) as f:
    assert f.read().strip() == wall_b
PY

echo "wallpaper smoke passed"
