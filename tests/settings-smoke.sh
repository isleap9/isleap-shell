#!/usr/bin/env bash
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TMP="$(mktemp -d "${TMPDIR:-/tmp}/isleap-settings.XXXXXX")"
cleanup() { rm -rf "$TMP"; }
trap cleanup EXIT

export HOME="$TMP/home"
export XDG_CONFIG_HOME="$TMP/config"
export XDG_STATE_HOME="$TMP/state"
export XDG_CACHE_HOME="$TMP/cache"
export XDG_DATA_HOME="$TMP/data"
mkdir -p "$HOME/.config/isleap-shell" "$HOME/.config/hypr/modules" \
    "$HOME/.local/state/isleap-shell" "$HOME/Documents/GitHub" \
    "$XDG_CONFIG_HOME" "$XDG_STATE_HOME" "$XDG_CACHE_HOME" "$XDG_DATA_HOME"
ln -s "$REPO" "$HOME/Documents/GitHub/isleap-shell"
printf '{}\n' >"$HOME/.local/state/isleap-shell/launcher.json"
: >"$HOME/.config/hypr/modules/monitors.lua"

# Pre-upgraded config shape avoids the first-load default rewrite while keeping
# every page on its built-in defaults.
printf '{"general":{},"lock":{},"utilities":{}}\n' >"$HOME/.config/isleap-shell/config.json"

"$REPO/tests/run-shell.sh" <<'EOF'
ipc settings open
sleep 0.4
[ "$(ipc settings isOpen)" = "true" ] || { echo "settings window did not open" >&2; exit 1; }

for id in appearance wallpaper background animations tokens bar monitors drawers sidebar utilities osd notifications session launcher dashboard files apps power language services keybinds cli about; do
    ipc settings showPage "$id"
    sleep 0.3
    [ "$(ipc settings isOpen)" = "true" ] || { echo "settings window closed while showing $id" >&2; exit 1; }
done

ipc settings close
sleep 0.3
[ "$(ipc settings isOpen)" = "false" ] || { echo "settings window did not close" >&2; exit 1; }
EOF

# The isolated config must not have been rewritten or removed by opening pages.
[ -f "$HOME/.config/isleap-shell/config.json" ] || { echo "isolated config was removed" >&2; exit 1; }
