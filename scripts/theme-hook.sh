#!/usr/bin/env bash
# theme-hook.sh — post-hook runner for the generated app themes.
# Each app uses its real reload mechanism (or the closest safe fallback):
#   kitty    SIGUSR1 reloads config in running kitty instances
#   starship no daemon; next prompt reads the spliced palette from starship.toml
#   btop     SIGUSR2 reloads config and the selected theme
#   hypr     hyprctl reload re-reads the Lua config (including isleap.lua)
#   kde      merge scheme into ~/.config/kdeglobals + KGlobalSettings signal
#   gtk      GTK loads user gtk.css once per process at startup (no live reload)

set -uo pipefail

SCRIPT_PATH=$(readlink -f "${BASH_SOURCE[0]}")
SCRIPT_DIR=$(dirname -- "$SCRIPT_PATH")

hook="${1:-}"

case "$hook" in
kitty)
    pkill -USR1 -x kitty 2>/dev/null || true
    ;;
starship)
    bash "$SCRIPT_DIR/starship-splice.sh" \
        "$HOME/.config/isleap-shell/themes/starship.toml" \
        "$HOME/.config/starship.toml" >/dev/null 2>&1 || true
    ;;
btop)
    pkill -SIGUSR2 -x btop 2>/dev/null || true
    ;;
gtk)
    # GTK 3 and GTK 4 load the user CSS stylesheet once at application start.
    # There is no process-safe signal or D-Bus call to make already running
    # GTK apps re-parse ~/.config/gtk-3.0/gtk.css / gtk-4.0/gtk.css; new apps
    # pick it up immediately and running ones do so on next launch.
    ;;
kde)
    bash "$SCRIPT_DIR/apply-kde-colors.sh" \
        "$HOME/.local/share/color-schemes/Isleap.colors" >/dev/null 2>&1 || true
    ;;
hypr)
    hyprctl reload >/dev/null 2>&1 || true
    ;;
*)
    printf 'theme-hook.sh: unknown app: %s\n' "$hook" >&2
    exit 2
    ;;
esac

exit 0
