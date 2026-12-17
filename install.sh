#!/usr/bin/env bash
# install.sh — link this isleap-shell checkout into ~/.config for Quickshell.
#
#   git clone https://github.com/isleap9/isleap-shell.git ~/Documents/GitHub/isleap-shell
#   cd ~/Documents/GitHub/isleap-shell && ./install.sh
#
# It symlinks ~/.config/quickshell -> ./quickshell and
# ~/.config/matugen -> ./matugen, backs up conflicting paths, creates the state
# directories and checks the tools/fonts the shell expects. Packages are never
# installed automatically.
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BACKUP="$HOME/.config-backup-$(date +%Y%m%d-%H%M%S)"

bold=$'\e[1m'; green=$'\e[32m'; yellow=$'\e[33m'; red=$'\e[31m'; reset=$'\e[0m'
step() { echo; echo "${bold}${green}==>${reset}${bold} $*${reset}"; }
note() { echo "    $*"; }
warn() { echo "${yellow}  ! $*${reset}"; }
die()  { echo "${red}error: $*${reset}" >&2; exit 1; }

usage() {
    cat <<EOF
Usage: ./install.sh [--help]

Links ~/.config/quickshell and ~/.config/matugen to this checkout, creates the
config/state directories and checks required packages. Existing conflicting
paths are moved to ~/.config-backup-<date>. No packages are installed.
EOF
}

[[ ${1:-} == -h || ${1:-} == --help ]] && { usage; exit 0; }
[[ $# -eq 0 ]] || die "unknown argument: $1 (try --help)"
[[ $EUID -ne 0 ]] || die "run this as your normal user, not root"
[[ -f "$REPO/quickshell/shell.qml" ]] || die "shell.qml not found in $REPO/quickshell"

# ── Dependencies ─────────────────────────────────────────────────────────────
# Show everything the shell uses so a fresh machine knows what to install.
print_dependency_list() {
    note "pacman/yay packages (verify names with yay -Ss if needed):"
    note "  shell:   quickshell qt6-multimedia qt6-multimedia-ffmpeg matugen awww jq python cava glib2"
    note "  desktop: hyprland hyprlock hyprsunset brightnessctl playerctl cliphist wl-clipboard libnotify networkmanager"
    note "  fonts:   ttf-rubik-vf ttf-jetbrains-mono-nerd ttf-material-symbols-variable"
    note "  optional: ddcutil / asdbctl (external monitor brightness), kitty (monitor settings editor, file manager terminal), trash-cli (file manager Trash fallback)"
}

step "Checking dependencies"
MISSING=()
MISSING_SEEN=" "
add_missing() {
    local pkg="$1"
    if [[ $MISSING_SEEN != *" $pkg "* ]]; then
        MISSING+=("$pkg")
        MISSING_SEEN+="$pkg "
    fi
}

check_cmd() {
    local cmd="$1" pkg="$2"
    if ! command -v "$cmd" >/dev/null 2>&1; then
        warn "missing command: $cmd (package: $pkg)"
        add_missing "$pkg"
    fi
}

check_cmd qs quickshell
check_cmd matugen matugen
check_cmd awww awww
check_cmd jq jq
check_cmd python3 python
check_cmd hyprctl hyprland
check_cmd hyprlock hyprlock
check_cmd hyprsunset hyprsunset
check_cmd brightnessctl brightnessctl
check_cmd playerctl playerctl
check_cmd cliphist cliphist
check_cmd wl-copy wl-clipboard
check_cmd wl-paste wl-clipboard
check_cmd notify-send libnotify
check_cmd grim grim
check_cmd slurp slurp
check_cmd fuzzel fuzzel
check_cmd swappy swappy
check_cmd gpu-screen-recorder gpu-screen-recorder
check_cmd ffmpeg ffmpeg
check_cmd cava cava
check_cmd gdbus glib2
check_cmd nmcli networkmanager

if command -v pacman >/dev/null 2>&1; then
    for pkg in qt6-multimedia qt6-multimedia-ffmpeg ttf-rubik-vf ttf-jetbrains-mono-nerd ttf-material-symbols-variable; do
        if ! pacman -Qq "$pkg" >/dev/null 2>&1; then
            warn "missing package: $pkg"
            add_missing "$pkg"
        fi
    done
fi
for cmd in ddcutil kitty asdbctl; do
    command -v "$cmd" >/dev/null 2>&1 || note "optional command not found: $cmd"
done

if (( ${#MISSING[@]} > 0 )); then
    warn "missing packages: ${MISSING[*]}"
    note "install them yourself, for example:"
    note "  yay -S --needed ${MISSING[*]}"
else
    note "all required commands and packages found"
fi
if (( ${#MISSING[@]} > 0 )); then
    step "Package list"
    print_dependency_list
fi

# ── Links ────────────────────────────────────────────────────────────────────
step "Linking config directories and CLI"
mkdir -p "$HOME/.config" "$HOME/.local/bin" "$HOME/.local/state/isleap-shell" "$HOME/.config/isleap-shell"

link_config() {
    local path="$1" target="$2" name
    name="$(basename "$path")"
    if [[ -L "$path" && "$(readlink "$path")" == "$target" ]]; then
        note "$path already points to $target"
        return
    fi
    if [[ -e "$path" || -L "$path" ]]; then
        mkdir -p "$BACKUP"
        mv "$path" "$BACKUP/$name"
        note "moved existing $path to $BACKUP/$name"
    fi
    ln -s "$target" "$path"
    note "$path -> $target"
}

link_config "$HOME/.config/quickshell" "$REPO/quickshell"
link_config "$HOME/.config/matugen" "$REPO/matugen"
link_config "$HOME/.local/bin/isleap" "$REPO/scripts/isleap"
if [[ -d "$HOME/.config/fish" ]]; then
    mkdir -p "$HOME/.config/fish/completions"
    link_config "$HOME/.config/fish/completions/isleap.fish" "$REPO/scripts/isleap.fish"
fi

for dir in "$REPO/scripts"; do
    [[ -d "$dir" ]] && find "$dir" -type f \( -name '*.sh' -o -name '*.py' -o -name 'isleap' \) -exec chmod +x {} +
done

case ":$PATH:" in
*":$HOME/.local/bin:"*) ;;
*)
    note "isleap CLI linked at ~/.local/bin/isleap (not on PATH yet)"
    note "  add it in fish:  fish_add_path ~/.local/bin"
    note "  Hyprland keybinds generated by the shell use the full path already"
    ;;
esac

if [[ -d "$BACKUP" ]]; then
    note "previous paths backed up in $BACKUP"
fi

if [[ "$REPO" != "$HOME/Documents/GitHub/isleap-shell" ]]; then
    warn "checkout is at $REPO (not ~/Documents/GitHub/isleap-shell)"
    note "matugen/config.toml paths assume ~/Documents/GitHub/isleap-shell (try ./sync.sh if you move the repo)"
fi

step "Done"
note "Start the shell with: qs -n -d"
note "Settings live in ~/.config/isleap-shell/config.json; colors in ~/.local/state/isleap-shell/colors.json"
(( ${#MISSING[@]} > 0 )) && note "Install the missing packages above before starting the shell."
exit 0
