#!/usr/bin/env bash
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TMP="$(mktemp -d "${TMPDIR:-/tmp}/isleap-per-screen.XXXXXX")"
cleanup() { rm -rf "$TMP"; }
trap cleanup EXIT

export HOME="$TMP/home"
export XDG_CONFIG_HOME="$TMP/config"
export XDG_STATE_HOME="$TMP/state"
export XDG_CACHE_HOME="$TMP/cache"
export XDG_DATA_HOME="$TMP/data"
mkdir -p "$HOME/.config/isleap-shell" "$HOME/.local/state/isleap-shell" "$HOME/Documents/GitHub" "$XDG_CONFIG_HOME" "$XDG_STATE_HOME" "$XDG_CACHE_HOME" "$XDG_DATA_HOME"
ln -s "$REPO" "$HOME/Documents/GitHub/isleap-shell"
printf '{}\n' >"$HOME/.local/state/isleap-shell/launcher.json"

monitors_json="$(hyprctl monitors -j)"
mapfile -t monitors < <(python3 -c 'import json,sys; print("\n".join(m["name"] for m in json.load(sys.stdin)))' <<<"$monitors_json")
FOCUSED_MONITOR="$(python3 -c 'import json,sys; data=json.load(sys.stdin); print(next((m["name"] for m in data if m.get("focused")), ""))' <<<"$monitors_json")"
if [ "${#monitors[@]}" -eq 0 ] || [ -z "$FOCUSED_MONITOR" ]; then
    echo "per-screen smoke requires at least one Hyprland monitor" >&2
    exit 1
fi
export FOCUSED_MONITOR

printf '{"general":{},"lock":{},"utilities":{},"launcher":{"enabled":false}}\n' >"$HOME/.config/isleap-shell/config.json"
printf '{"radii":{"card":26},"anim":{"curves":{"standard":[0.2,0,0,1,1,1]}}}\n' >"$HOME/.config/isleap-shell/tokens.json"
for name in "${monitors[@]}"; do
    dir="$HOME/.config/isleap-shell/monitors/$name"
    mkdir -p "$dir"
    printf '{"launcher":{"enabled":true}}\n' >"$dir/config.json"
    printf '{"radii":{"small":10}}\n' >"$dir/tokens.json"
done

"$REPO/tests/run-shell.sh" <<'EOF'
ipc drawers toggle launcher
sleep 0.5
[ "$(ipc drawers isOpen launcher)" = "true" ] || { echo "per-monitor launcher override did not open" >&2; exit 1; }
override="$HOME/.config/isleap-shell/monitors/$FOCUSED_MONITOR/config.json"
printf '{"launcher":{"enabled":false}}\n' >"$override"
for _ in $(seq 1 20); do
    [ "$(ipc drawers isOpen launcher)" = "false" ] && break
    sleep 0.1
done
[ "$(ipc drawers isOpen launcher)" = "false" ] || { echo "live overlay disable did not close drawer" >&2; exit 1; }
printf '{"launcher":{"enabled":true}}\n' >"$override"
sleep 0.4
ipc drawers toggle launcher
sleep 0.5
[ "$(ipc drawers isOpen launcher)" = "true" ] || { echo "re-enabled overlay did not open" >&2; exit 1; }
ipc drawers close
sleep 0.2
[ "$(ipc drawers isOpen launcher)" = "false" ] || { echo "launcher did not close" >&2; exit 1; }
EOF

python3 - "$HOME/.config/isleap-shell/config.json" "$HOME/.config/isleap-shell/monitors/$FOCUSED_MONITOR/config.json" <<'PY'
import json
import sys

with open(sys.argv[1]) as f:
    global_config = json.load(f)
assert global_config["launcher"]["enabled"] is False, global_config.get("launcher")
with open(sys.argv[2]) as f:
    overlay = json.load(f)
assert overlay == {"launcher": {"enabled": True}}, overlay
PY

printf '{\n' >"$HOME/.config/isleap-shell/tokens.json"
for name in "${monitors[@]}"; do
    dir="$HOME/.config/isleap-shell/monitors/$name"
    printf '{"bar":\n' >"$dir/config.json"
    printf '{"radii":\n' >"$dir/tokens.json"
done

"$REPO/tests/run-shell.sh" <<'EOF'
ipc drawers list | grep -q launcher
EOF
