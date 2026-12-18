#!/usr/bin/env bash
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TMP="$(mktemp -d "${TMPDIR:-/tmp}/isleap-config-runtime.XXXXXX")"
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
    "$HOME/Documents/GitHub" "$XDG_CONFIG_HOME" "$XDG_STATE_HOME" "$XDG_CACHE_HOME" "$XDG_DATA_HOME"
ln -s "$REPO" "$HOME/Documents/GitHub/isleap-shell"

CFG="$HOME/.config/isleap-shell"
MON="$CFG/monitors"
printf '{"general":{},"lock":{},"utilities":{},"bar":{"edge":"left","thickness":64}}\n' >"$CFG/config.json"
printf '{"radii":{"card":30},"spacing":{"md":13},"anim":{"small":250}}\n' >"$CFG/tokens.json"

for name in TOK-1 TOK-BAD TOK-P RACE-1 RACE-2 RACE-3 S3 S5 S6 S7 S8; do
    mkdir -p "$MON/$name"
done
printf '{"radii":{"card":40,"small":9},"anim":{"small":999}}\n' >"$MON/TOK-1/tokens.json"
printf '{"radii":\n' >"$MON/TOK-BAD/tokens.json"
printf '{"radii":{"card":41}}\n' >"$MON/TOK-P/tokens.json"
printf '{"bar":{"edge":"left","thickness":72,"bogus":9},"extra":{"keep":true}}\n' >"$MON/RACE-1/config.json"
printf '{"bar":\n' >"$MON/RACE-2/config.json"
printf '[]\n' >"$MON/RACE-3/config.json"
printf '{"bar":{"edge":"bottom"}}\n' >"$MON/S3/config.json"
printf '{"bar":{"edge":"left","thickness":"wide","bogus":9},"extra":{"keep":true}}\n' >"$MON/S5/config.json"
printf '{"bar":3,"keep":{"x":1}}\n' >"$MON/S6/config.json"
printf '{"bar":{"edge":"top","thickness":70},"extra":1}\n' >"$MON/S7/config.json"
printf 'not json\n' >"$MON/S8/config.json"

PROBE="$TMP/probe"
mkdir -p "$PROBE"
ln -s "$REPO/quickshell/config" "$PROBE/config"
cp "$REPO/tests/fixtures/config-probe/shell.qml" "$PROBE/shell.qml"

qs -p "$PROBE" --no-color >"$LOG" 2>&1 &
PID=$!
ready=0
for _ in $(seq 1 120); do
    if grep -q "Configuration Loaded" "$LOG"; then ready=1; break; fi
    if ! kill -0 "$PID" 2>/dev/null; then break; fi
    sleep 0.1
done
if [ "$ready" != 1 ]; then
    echo "probe shell failed to load" >&2
    cat "$LOG" >&2
    exit 1
fi

ipc() { qs ipc --pid "$PID" call probe "$@"; }

wait_eq() {
    local expected="$1"; shift
    local actual=""
    for _ in $(seq 1 40); do
        actual="$("$@" 2>/dev/null || true)"
        if [ "$actual" = "$expected" ]; then return 0; fi
        sleep 0.1
    done
    echo "expected '$expected' but got '$actual' from: $*" >&2
    return 1
}

wait_file() {
    for _ in $(seq 1 50); do
        [ -f "$1" ] && return 0
        sleep 0.1
    done
    echo "expected file missing: $1" >&2
    return 1
}

assert_text() {
    local file="$1" expected="$2"
    printf '%s' "$expected" >"$TMP/expected"
    if ! cmp -s "$TMP/expected" "$file"; then
        echo "text mismatch for $file" >&2
        diff -u "$TMP/expected" "$file" >&2 || true
        return 1
    fi
}

check_json() {
    python3 - "$1" "$2" <<'PY'
import json
import sys

with open(sys.argv[1]) as f:
    data = json.load(f)
assert eval(sys.argv[2], {"data": data}), (sys.argv[2], data)
PY
}

wait_eq left ipc cfgGlobalEdge
[ "$(ipc configInvalidErrors)" = "invalid screen name|invalid screen name|invalid screen name|invalid screen name|invalid screen name" ]
[ "$(ipc configInvalidRead)" = "left|left|left|left" ]
ipc configInvalidWrites >/dev/null
sleep 0.3
[ "$(ipc cfgGlobalEdge)" = "left" ]
for name in 123 true; do
    [ ! -e "$MON/$name" ] || { echo "invalid screen name created monitors/$name" >&2; exit 1; }
done
[ ! -e "$CFG/DP-1" ] || { echo "path traversal created $CFG/DP-1" >&2; exit 1; }

ipc batchSet 0.25 true 999 >/dev/null
sleep 0.4
check_json "$CFG/config.json" "data['appearance']['contrast'] == 0.25 and data['bar']['autoHide'] is True and data['drawers']['hoverDelayMs'] == 999"
ipc batchSet 0.0 false 150 >/dev/null
sleep 0.4
check_json "$CFG/config.json" "data['appearance']['contrast'] == 0 and data['bar']['autoHide'] is False and data['drawers']['hoverDelayMs'] == 150"

wait_eq 30 ipc globalTokenCard
[ "$(ipc tokenInvalidErrors)" = "invalid screen name|invalid screen name|invalid screen name|invalid screen name|invalid screen name" ]
[ "$(ipc tokenInvalidRead)" = "30|30|30|30" ]
ipc tokenInvalidWrites >/dev/null
sleep 0.3
wait_eq 30 ipc globalTokenCard
check_json "$CFG/tokens.json" "data['radii']['card'] == 30"
for name in 123 true; do
    [ ! -e "$MON/$name" ] || { echo "invalid token screen name created monitors/$name" >&2; exit 1; }
done

wait_eq 30 ipc globalTokenValue radii.card
wait_eq 41 ipc tokenValueAt TOK-P radii.card
[ "$(ipc tokenValueAt TOK-P radii.small)" = "12" ]
[ "$(ipc hasGlobalTokenOverride radii.card)" = "true" ]
[ "$(ipc hasTokenOverride TOK-P radii.card)" = "true" ]
[ "$(ipc hasTokenOverride TOK-P radii.small)" = "false" ]
[ "$(ipc hasTokenOverride TOK-P anim.small)" = "false" ]
[ "$(ipc tokenValueAt TOK-P anim.small)" = "250" ]
[ "$(ipc setTokenValue TOK-P radii.small 15)" = "true" ]
wait_eq 15 ipc tokenValueAt TOK-P radii.small
[ "$(ipc hasTokenOverride TOK-P radii.small)" = "true" ]
sleep 0.35
check_json "$MON/TOK-P/tokens.json" "data['radii'] == {'card': 41, 'small': 15}"
check_json "$CFG/tokens.json" "data['radii']['card'] == 30 and 'small' not in data.get('radii', {})"
[ "$(ipc globalTokenValue radii.small)" = "12" ]
[ "$(ipc setTokenValue TOK-P anim.small 260)" = "false" ]
[ "$(ipc hasTokenOverride TOK-P anim.small)" = "false" ]
[ "$(ipc tokenValueAt TOK-P anim.small)" = "250" ]
[ "$(ipc setGlobalTokenValue anim.small 260)" = "true" ]
wait_eq 260 ipc globalTokenValue anim.small
[ "$(ipc hasGlobalTokenOverride anim.small)" = "true" ]
wait_eq 260 ipc tokenValueAt TOK-P anim.small
sleep 0.35
check_json "$CFG/tokens.json" "data['anim']['small'] == 260"
[ "$(ipc setGlobalTokenValue anim.small 250)" = "true" ]
wait_eq 250 ipc globalTokenValue anim.small
sleep 0.35
check_json "$CFG/tokens.json" "data['anim']['small'] == 250"
ipc tokenResetOption TOK-P radii.small >/dev/null
sleep 0.35
check_json "$MON/TOK-P/tokens.json" "data == {'radii': {'card': 41}}"
[ "$(ipc hasTokenOverride TOK-P radii.small)" = "false" ]
wait_eq 12 ipc tokenValueAt TOK-P radii.small

wait_eq 40 ipc tokenCard TOK-1
[ "$(ipc tokenSmall TOK-1)" = "9" ]
[ "$(ipc animSmall TOK-1)" = "250" ]
[ "$(ipc animShared TOK-1)" = "1" ]
ipc setTokenCard TOK-1 42 >/dev/null
sleep 0.35
check_json "$MON/TOK-1/tokens.json" "data['radii'] == {'card': 42, 'small': 9} and data['anim'] == {'small': 999}"
check_json "$CFG/tokens.json" "data['radii']['card'] == 30"
[ "$(ipc tokenCard TOK-1)" = "42" ]
ipc setGlobalTokenCard 31 >/dev/null
sleep 0.35
[ "$(ipc globalTokenCard)" = "31" ]
check_json "$CFG/tokens.json" "data['radii']['card'] == 31"
wait_eq 31 ipc tokenCard TOK-NEW
printf '{"radii":{"card":33},"spacing":{"md":13},"anim":{"small":250}}\n' >"$CFG/tokens.json"
wait_eq 33 ipc globalTokenCard
wait_eq 33 ipc tokenCard TOK-NEW
wait_eq 42 ipc tokenCard TOK-1
ipc tokenResetOption TOK-1 radii.card >/dev/null
sleep 0.35
check_json "$MON/TOK-1/tokens.json" "data['radii'] == {'small': 9} and data['anim'] == {'small': 999}"
wait_eq 33 ipc tokenCard TOK-1
ipc tokenReset TOK-1 >/dev/null
sleep 0.35
assert_text "$MON/TOK-1/tokens.json" $'{}\n'
wait_eq 33 ipc tokenCard TOK-BAD
wait_eq "invalid json" ipc tokenError TOK-BAD
[ "$(ipc setTokenValue TOK-BAD radii.card 50)" = "false" ]
[ "$(ipc hasTokenOverride TOK-BAD radii.card)" = "false" ]
[ "$(ipc tokenValueAt TOK-BAD radii.card)" = "33" ]
cp "$MON/TOK-BAD/tokens.json" "$TMP/tokbad.orig"
ipc setTokenCard TOK-BAD 50 >/dev/null
sleep 0.35
cmp -s "$TMP/tokbad.orig" "$MON/TOK-BAD/tokens.json"
printf '{"radii":{"card":45}}\n' >"$MON/TOK-BAD/tokens.json"
wait_eq "" ipc tokenError TOK-BAD
wait_eq 45 ipc tokenCard TOK-BAD
ipc setTokenCard TOK-BAD 46 >/dev/null
sleep 0.35
check_json "$MON/TOK-BAD/tokens.json" "data == {'radii': {'card': 46}}"

wait_eq left ipc cfgEdge DP-1
ipc setCfgEdge DP-1 top >/dev/null
wait_file "$MON/DP-1/config.json"
sleep 0.35
assert_text "$MON/DP-1/config.json" $'{\n  "bar": {\n    "edge": "top"\n  }\n}\n'
wait_eq top ipc cfgEdge DP-1
check_json "$CFG/config.json" "data['bar']['edge'] == 'left' and data['bar']['thickness'] == 64"

wait_eq left ipc cfgEdge S1
ipc setCfgEdge S1 top >/dev/null
wait_file "$MON/S1/config.json"
sleep 0.35
cp "$MON/S1/config.json" "$TMP/s1-top.json"
printf '{"bar":{"edge":"bottom"}}\n' >"$MON/S1/config.json"
wait_eq bottom ipc cfgEdge S1
cp "$TMP/s1-top.json" "$MON/S1/config.json"
wait_eq top ipc cfgEdge S1

wait_eq bottom ipc cfgEdge S3
: >"$MON/S3/config.json"
wait_eq left ipc cfgEdge S3
ipc setCfgEdge S3 top >/dev/null
sleep 0.35
check_json "$MON/S3/config.json" "data == {'bar': {'edge': 'top'}}"

wait_eq left ipc cfgEdge S4
ipc setCfgEdge S4 top >/dev/null
wait_file "$MON/S4/config.json"
sleep 0.35
printf '{"bar":{"edge":"bottom"}}\n' >"$MON/S4/config.json"
wait_eq bottom ipc cfgEdge S4
ipc setCfgEdge S4 top >/dev/null
sleep 0.35
check_json "$MON/S4/config.json" "data == {'bar': {'edge': 'top'}}"

ipc setCfgEdge RACE-1 top >/dev/null
wait_eq top ipc cfgEdge RACE-1
sleep 0.35
check_json "$MON/RACE-1/config.json" "data['bar'] == {'edge': 'top', 'thickness': 72, 'bogus': 9} and data['extra'] == {'keep': True}"
cp "$MON/RACE-2/config.json" "$TMP/race2.orig"
ipc setCfgEdge RACE-2 top >/dev/null
sleep 0.4
cmp -s "$TMP/race2.orig" "$MON/RACE-2/config.json"
wait_eq "invalid json" ipc cfgError RACE-2
[ "$(ipc cfgEdge RACE-2)" = "left" ]
cp "$MON/RACE-3/config.json" "$TMP/race3.orig"
ipc setCfgEdge RACE-3 top >/dev/null
sleep 0.4
cmp -s "$TMP/race3.orig" "$MON/RACE-3/config.json"
wait_eq "expected object root" ipc cfgError RACE-3
[ "$(ipc cfgEdge RACE-3)" = "left" ]

ipc cfgEdge S8 >/dev/null
wait_eq "invalid json" ipc cfgError S8
: >"$MON/S8/config.json"
wait_eq "" ipc cfgError S8
wait_eq left ipc cfgEdge S8
ipc setCfgEdge S8 top >/dev/null
sleep 0.35
check_json "$MON/S8/config.json" "data == {'bar': {'edge': 'top'}}"

ipc cfgEdge S5 >/dev/null
sleep 0.25
wait_eq 64 ipc cfgThickness S5
ipc setCfgEdge S5 top >/dev/null
sleep 0.35
check_json "$MON/S5/config.json" "data['bar'] == {'edge': 'top', 'thickness': 'wide', 'bogus': 9} and data['extra'] == {'keep': True}"
[ "$(ipc cfgThickness S5)" = "64" ]

ipc cfgEdge S6 >/dev/null
sleep 0.25
cp "$MON/S6/config.json" "$TMP/s6.orig"
ipc setCfgBarRaw S6 5 >/dev/null
sleep 0.3
cmp -s "$TMP/s6.orig" "$MON/S6/config.json"
ipc setCfgEdge S6 top >/dev/null
sleep 0.35
check_json "$MON/S6/config.json" "data == {'bar': {'edge': 'top'}, 'keep': {'x': 1}}"

wait_eq top ipc cfgEdge S7
[ "$(ipc hasCfgOverride S7 bar.edge)" = "true" ]
[ "$(ipc hasCfgOverride S7 bar.thickness)" = "true" ]
[ "$(ipc hasCfgOverride S7 bar.dragThreshold)" = "false" ]
[ "$(ipc hasCfgOverride S7 services.weather)" = "false" ]
[ "$(ipc hasCfgOverride S7 appearance.mode)" = "false" ]
[ "$(ipc hasCfgOverride S7 bar.workspaces)" = "false" ]
[ "$(ipc hasCfgOverride S5 bar.thickness)" = "false" ]
[ "$(ipc hasCfgOverride S5 bar.edge)" = "true" ]
[ "$(ipc hasCfgOverride RACE-2 bar.edge)" = "false" ]
[ "$(ipc hasCfgOverrideInvalid)" = "false|false|false|false|false|false" ]
ipc cfgResetOption S7 bar.edge >/dev/null
sleep 0.35
check_json "$MON/S7/config.json" "data == {'bar': {'thickness': 70}, 'extra': 1}"
ipc cfgResetOption S7 bar.thickness >/dev/null
sleep 0.35
check_json "$MON/S7/config.json" "data == {'extra': 1}"
ipc cfgReset S7 >/dev/null
sleep 0.35
assert_text "$MON/S7/config.json" $'{}\n'

check_json "$CFG/config.json" "data['bar']['edge'] == 'left' and data['bar']['thickness'] == 64"
check_json "$CFG/tokens.json" "data['radii']['card'] == 33 and data['spacing']['md'] == 13 and data['anim']['small'] == 250"
[ ! -e "$MON/123" ] && [ ! -e "$MON/true" ] && [ ! -e "$CFG/DP-1" ]

kill "$PID" 2>/dev/null || true
wait "$PID" 2>/dev/null || true
PID=""
bad="$(grep -E "ERROR|WARN" "$LOG" | grep -Ev "Quickshell was built against Qt" || true)"
if [ -n "$bad" ]; then
    echo "unexpected probe log lines:" >&2
    printf '%s\n' "$bad" >&2
    exit 1
fi
echo "config runtime smoke passed"
