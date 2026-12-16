#!/usr/bin/env bash
# shell-action.sh — run a shell-agnostic keybind action against the active shell.
#
# Hyprland keybinds call `shell-action.sh <action>` instead of hardcoding
# `caelestia:*` global shortcuts or `qs ipc call ...`.
# When isleap gains a real equivalent for an action, update its branch below.

set -uo pipefail

SCRIPT_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
SHELL_SWITCH="$SCRIPT_DIR/shell-switch.sh"

action=${1:-}
if [[ -z $action ]]; then
    printf 'usage: shell-action.sh <action>\n' >&2
    exit 2
fi

active=$("$SHELL_SWITCH" active)

caelestia_global() {
    hyprctl dispatch global "caelestia:$1" >/dev/null 2>&1 || true
}

isleap_ipc() {
    qs ipc call "$@" >/dev/null 2>&1 || true
}

brightness_step() {
    local dir=$1
    if command -v brightnessctl >/dev/null 2>&1; then
        brightnessctl set "5%${dir}" >/dev/null 2>&1 || true
    fi
}

media_cmd() {
    if command -v playerctl >/dev/null 2>&1; then
        playerctl "$1" >/dev/null 2>&1 || true
    fi
}

if [[ $active == caelestia ]]; then
    case "$action" in
        launcher)          caelestia_global launcher ;;
        dashboard)
            if ! qs ipc call drawers toggle dashboard >/dev/null 2>&1; then
                qs ipc call dashboard toggle >/dev/null 2>&1 || true
            fi
            ;;
        sidebar)           caelestia_global sidebar ;;
        session)           caelestia_global session ;;
        clearNotifs)       caelestia_global clearNotifs ;;
        showall)           caelestia_global showall ;;
        lock)              caelestia_global lock ;;
        brightnessUp)      caelestia_global brightnessUp ;;
        brightnessDown)    caelestia_global brightnessDown ;;
        mediaToggle)       caelestia_global mediaToggle ;;
        mediaNext)         caelestia_global mediaNext ;;
        mediaPrev)         caelestia_global mediaPrev ;;
        mediaStop)         caelestia_global mediaStop ;;
        *)
            printf 'shell-action: unknown action: %s\n' "$action" >&2
            exit 2
            ;;
    esac
    exit 0
fi

# isleap
case "$action" in
    launcher)          isleap_ipc drawers toggle launcher ;;
    dashboard)         isleap_ipc drawers toggle dashboard ;;
    sidebar)           isleap_ipc drawers toggle controlcenter ;;
    session)           isleap_ipc drawers toggle power ;;
    clearNotifs)       isleap_ipc notifs clear ;;
    showall)           isleap_ipc drawers toggle controlcenter ;;
    lock)
        if command -v hyprlock >/dev/null 2>&1; then
            hyprlock >/dev/null 2>&1 &
        fi
        ;;
    brightnessUp)      brightness_step + ;;
    brightnessDown)    brightness_step - ;;
    mediaToggle)       media_cmd play-pause ;;
    mediaNext)         media_cmd next ;;
    mediaPrev)         media_cmd previous ;;
    mediaStop)         media_cmd stop ;;
    *)
        printf 'shell-action: unknown action: %s\n' "$action" >&2
        exit 2
        ;;
esac
