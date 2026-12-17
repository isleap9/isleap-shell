# shellcheck shell=bash
# Command implementations for the isleap CLI (sourced by scripts/isleap).
# Expects the constants and helpers from scripts/isleap to be in scope.

# Re-run Matugen from the current config when the shell is not running.
regenerate_offline() {
    local wallpaper mode scheme contrast
    wallpaper=$(config_get '.appearance.wallpaper // ""')
    [[ -n $wallpaper && -f $wallpaper && -x $MATUGEN_RUN ]] || return 0
    mode=$(config_get '.appearance.mode // "dark"')
    scheme=$(config_get '.appearance.schemeType // "scheme-tonal-spot"')
    contrast=$(config_get '.appearance.contrast // 0')
    "$MATUGEN_RUN" image "$wallpaper" --mode "$mode" --type "$scheme" \
        --contrast "$(awk -v n="$contrast" 'BEGIN { printf "%.2f", n }')" \
        --source-color-index 0 --quiet >/dev/null 2>&1 ||
        printf 'isleap: warning: matugen palette regeneration failed\n' >&2
}

apply_wallpaper_offline() {
    local path=$1 i
    if ! awww query >/dev/null 2>&1; then
        if command -v setsid >/dev/null 2>&1; then
            setsid -f awww-daemon >/dev/null 2>&1 </dev/null || true
        else
            awww-daemon >/dev/null 2>&1 </dev/null &
        fi
        for i in 1 2 3 4 5 6 7 8 9 10; do
            awww query >/dev/null 2>&1 && break
            sleep 0.2
        done
    fi
    awww img "$path" >/dev/null 2>&1 ||
        printf 'isleap: warning: could not set wallpaper with awww\n' >&2
    regenerate_offline
}

set_wallpaper() {
    local raw=$1 path
    raw=$(expand_tilde "$raw")
    path=$(realpath -e -- "$raw" 2>/dev/null) || die "wallpaper not found: $raw"
    [[ -f $path ]] || die "not a file: $path"
    [[ ${path,,} =~ $IMAGE_RE ]] || die "unsupported image type: $path"
    config_set '.appearance.wallpaper = $v' --arg v "$path"
    shell_running || apply_wallpaper_offline "$path"
    printf '%s\n' "$path"
}

random_wallpaper() {
    local dir current candidate
    local -a images=() pool=()
    dir=$(config_get '.appearance.wallpaperDir // ""')
    [[ -n $dir ]] || dir="$HOME/Pictures/Wallpapers"
    dir=$(expand_tilde "$dir")
    [[ -d $dir ]] || die "wallpaper folder not found: $dir"
    current=$(config_get '.appearance.wallpaper // ""')
    while IFS= read -r -d '' candidate; do
        [[ ${candidate,,} =~ $IMAGE_RE ]] && images+=("$candidate")
    done < <(find "$dir" -maxdepth 1 -type f -print0 2>/dev/null | sort -z)
    ((${#images[@]})) || die "no wallpapers in $dir"
    for candidate in "${images[@]}"; do
        [[ $candidate == "$current" ]] || pool+=("$candidate")
    done
    ((${#pool[@]})) || pool=("${images[@]}")
    set_wallpaper "${pool[RANDOM % ${#pool[@]}]}"
}

theme_show() {
    printf 'mode: %s\n' "$(config_get '.appearance.mode // "dark"')"
    printf 'scheme: %s\n' "$(config_get '.appearance.schemeType // "scheme-tonal-spot"')"
    printf 'contrast: %s\n' "$(config_get '.appearance.contrast // 0')"
}

cmd_theme() {
    local sub=${1:-get}
    if (($# > 0)); then shift; fi
    case "$sub" in
    get | show)
        (($# == 0)) || usage_error "theme: too many arguments"
        theme_show
        ;;
    dark | light)
        (($# == 0)) || usage_error "theme $sub: too many arguments"
        config_set '.appearance.mode = $v' --arg v "$sub"
        shell_running || regenerate_offline
        printf 'mode: %s\n' "$sub"
        ;;
    scheme)
        (($# == 1)) || usage_error "usage: isleap theme scheme <name>"
        local value=$1
        [[ $value == scheme-* ]] || value="scheme-$value"
        in_list "$value" "${SCHEMES[@]}" ||
            die "unknown scheme '$1' (valid: ${SCHEMES[*]})"
        config_set '.appearance.schemeType = $v' --arg v "$value"
        shell_running || regenerate_offline
        printf 'scheme: %s\n' "$value"
        ;;
    contrast)
        (($# == 1)) || usage_error "usage: isleap theme contrast <-1..1>"
        local value=$1 num
        [[ $value =~ ^-?[0-9]+([.][0-9]+)?$ ]] ||
            die "contrast must be a number between -1 and 1"
        awk -v n="$value" 'BEGIN { exit !(n >= -1 && n <= 1) }' ||
            die "contrast must be between -1 and 1"
        num=$(awk -v n="$value" 'BEGIN { print n + 0 }')
        config_set '.appearance.contrast = $v' --argjson v "$num"
        shell_running || regenerate_offline
        printf 'contrast: %s\n' "$num"
        ;;
    *)
        usage_error "unknown theme command: $sub"
        ;;
    esac
}

cmd_wallpaper() {
    local sub=${1:-get}
    if (($# > 0)); then shift; fi
    case "$sub" in
    get)
        (($# == 0)) || usage_error "wallpaper: too many arguments"
        local current
        current=$(config_get '.appearance.wallpaper // ""')
        [[ -n $current ]] || die "no wallpaper set"
        printf '%s\n' "$current"
        ;;
    set)
        (($# == 1)) || usage_error "usage: isleap wallpaper set <path>"
        set_wallpaper "$1"
        ;;
    random)
        (($# == 0)) || usage_error "wallpaper random: too many arguments"
        random_wallpaper
        ;;
    *)
        usage_error "unknown wallpaper command: $sub"
        ;;
    esac
}

dnd_state() {
    local value
    if shell_running; then
        value=$(ipc notifs isDnd) || return 1
    else
        value=$(config_get '.notifications.doNotDisturb // false')
    fi
    [[ $value == "true" ]] && printf 'on\n' || printf 'off\n'
}

cmd_dnd() {
    local action=${1:-status}
    if (($# > 0)); then shift; fi
    case "$action" in
    status)
        (($# == 0)) || usage_error "notifs dnd: too many arguments"
        dnd_state || exit 1
        ;;
    on | off | toggle)
        (($# == 0)) || usage_error "notifs dnd: too many arguments"
        if shell_running; then
            local current
            current=$(ipc notifs isDnd) || exit 1
            case "$action" in
            toggle) ipc notifs toggleDnd >/dev/null || exit 1 ;;
            on) [[ $current == "true" ]] || ipc notifs toggleDnd >/dev/null || exit 1 ;;
            off) [[ $current == "false" ]] || ipc notifs toggleDnd >/dev/null || exit 1 ;;
            esac
        else
            case "$action" in
            on) config_set '.notifications.doNotDisturb = true' ;;
            off) config_set '.notifications.doNotDisturb = false' ;;
            toggle) config_set '.notifications.doNotDisturb = ((.notifications.doNotDisturb // false) | not)' ;;
            esac
        fi
        dnd_state || exit 1
        ;;
    *)
        usage_error "unknown dnd action: $action (use on|off|toggle)"
        ;;
    esac
}

cmd_notifs() {
    local sub=${1:-count}
    if (($# > 0)); then shift; fi
    case "$sub" in
    count | list | clear)
        (($# == 0)) || usage_error "notifs $sub: too many arguments"
        require_shell
        ipc notifs "$sub" || exit 1
        ;;
    dnd)
        cmd_dnd "$@"
        ;;
    *)
        usage_error "unknown notifs command: $sub"
        ;;
    esac
}

drawer_action() {
    local action=$1
    shift
    (($# == 1)) || usage_error "usage: isleap $action <drawer>"
    in_list "$1" "${DRAWERS[@]}" ||
        die "unknown drawer '$1' (valid: ${DRAWERS[*]})"
    require_shell
    ipc drawers "$action" "$1" >/dev/null || exit 1
}

cmd_drawer_list() {
    (($# == 0)) || usage_error "drawers: too many arguments"
    require_shell
    ipc drawers list || exit 1
}

cmd_close() {
    (($# == 0)) || usage_error "close: too many arguments"
    require_shell
    ipc drawers close >/dev/null || exit 1
}

cmd_dashboard() {
    local sub=${1:-tab}
    if (($# > 0)); then shift; fi
    case "$sub" in
    tab)
        require_shell
        if (($# == 0)); then
            ipc dashboard current || exit 1
        elif (($# == 1)); then
            in_list "$1" "${DASHBOARD_TABS[@]}" ||
                die "unknown dashboard tab '$1' (valid: ${DASHBOARD_TABS[*]})"
            ipc dashboard tab "$1" >/dev/null || exit 1
        else
            usage_error "usage: isleap dashboard [tab [id]]"
        fi
        ;;
    *)
        usage_error "unknown dashboard command: $sub"
        ;;
    esac
}

cmd_settings() {
    local sub=${1:-toggle}
    if (($# > 0)); then shift; fi
    case "$sub" in
    toggle | open | close)
        (($# == 0)) || usage_error "settings $sub: too many arguments"
        require_shell
        ipc settings "$sub" >/dev/null || exit 1
        ;;
    page)
        (($# == 1)) || usage_error "usage: isleap settings page <id>"
        in_list "$1" "${SETTINGS_PAGES[@]}" ||
            die "unknown settings page '$1' (valid: ${SETTINGS_PAGES[*]})"
        require_shell
        ipc settings showPage "$1" >/dev/null || exit 1
        ;;
    *)
        usage_error "unknown settings command: $sub"
        ;;
    esac
}

cmd_files() {
    local sub=${1:-launch}
    if (($# > 0)); then shift; fi
    case "$sub" in
    launch)
        (($# == 0)) || usage_error "files launch: too many arguments"
        require_shell
        ipc files launch >/dev/null || exit 1
        ;;
    open)
        (($# == 1)) || usage_error "usage: isleap files open <path>"
        require_shell
        ipc files launchPath "$1" >/dev/null || exit 1
        ;;
    toggle)
        (($# == 0)) || usage_error "files toggle: too many arguments"
        require_shell
        ipc files toggle >/dev/null || exit 1
        ;;
    close)
        (($# == 0)) || usage_error "files close: too many arguments"
        require_shell
        ipc files close >/dev/null || exit 1
        ;;
    count)
        (($# == 0)) || usage_error "files count: too many arguments"
        require_shell
        ipc files count || exit 1
        ;;
    *)
        usage_error "unknown files command: $sub"
        ;;
    esac
}

cmd_lock() {
    (($# == 0)) || usage_error "lock: too many arguments"
    command -v hyprlock >/dev/null 2>&1 || die "hyprlock is not installed"
    if command -v setsid >/dev/null 2>&1; then
        setsid -f hyprlock >/dev/null 2>&1 </dev/null
    else
        hyprlock >/dev/null 2>&1 </dev/null &
    fi
}

cmd_brightness() {
    local dir=${1:-}
    if (($# > 0)); then shift; fi
    [[ $dir == up || $dir == down ]] ||
        usage_error "usage: isleap brightness up|down [pct]"
    (($# <= 1)) || usage_error "brightness: too many arguments"
    local step=${1:-5}
    [[ $step =~ ^[0-9]+$ ]] || die "brightness step must be a positive integer percentage"
    step=$((10#$step))
    ((step > 0)) || die "brightness step must be a positive integer percentage"
    command -v brightnessctl >/dev/null 2>&1 || die "brightnessctl is not installed"
    local sign=+
    [[ $dir == down ]] && sign=-
    brightnessctl set "${step}%${sign}" >/dev/null || die "brightnessctl failed"
}

cmd_media() {
    local action=${1:-}
    if (($# > 0)); then shift; fi
    case "$action" in
    play-pause | next | prev | stop) ;;
    *) usage_error "usage: isleap media play-pause|next|prev|stop" ;;
    esac
    (($# == 0)) || usage_error "media: too many arguments"
    command -v playerctl >/dev/null 2>&1 || die "playerctl is not installed"
    local cmd=$action
    [[ $action == prev ]] && cmd=previous
    playerctl "$cmd" || exit 1
}
