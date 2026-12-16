#!/usr/bin/env bash
# shell-switch.sh — switch between the Caelestia shell and the isleap shell.
#
# Both shells are Quickshell configs ("caelestia" is installed system-wide,
# "isleap" is this repo symlinked into ~/.config/quickshell/isleap).
# Only one may run at a time: they would fight over layer surfaces, exclusive
# zones and the notification server.
#
# The chosen shell is stored in ~/.local/state/isleap-shell/active-shell so
# Hyprland's autostart (`shell-switch.sh start`) relaunches it on next login.

set -uo pipefail

STATE_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/isleap-shell"
STATE_FILE="$STATE_DIR/active-shell"
SHELLS=(caelestia isleap)
DEFAULT_SHELL="caelestia"

say() { printf 'shell-switch: %s\n' "$*"; }
die() { printf 'shell-switch: error: %s\n' "$*" >&2; exit 1; }

require_qs() {
    command -v qs >/dev/null 2>&1 || die "qs (quickshell) is not installed or not in PATH"
    command -v jq >/dev/null 2>&1 || die "jq is not installed or not in PATH"
}

valid_shell() {
    case "${1:-}" in
        caelestia|isleap) return 0 ;;
        *) return 1 ;;
    esac
}

read_state() {
    local s=""
    if [[ -r "$STATE_FILE" ]]; then
        IFS= read -r s <"$STATE_FILE" || true
    fi
    if valid_shell "$s"; then
        printf '%s\n' "$s"
    else
        printf '%s\n' "$DEFAULT_SHELL"
    fi
}

write_state() {
    mkdir -p "$STATE_DIR"
    printf '%s\n' "$1" >"$STATE_FILE.tmp"
    mv -f "$STATE_FILE.tmp" "$STATE_FILE"
}

# Print the PIDs of running instances for a Quickshell config (one per line).
# Returns success with no output if the config directory does not exist yet.
pids_of() {
    local cfg=$1 out
    out=$(qs -c "$cfg" list -j 2>/dev/null) || return 0
    [[ $out == \[* ]] || return 0
    printf '%s\n' "$out" | jq -r '.[].pid' 2>/dev/null || true
}

stop_shell() {
    local cfg=$1 waited=0 pid
    local -a pids=()
    mapfile -t pids < <(pids_of "$cfg")
    ((${#pids[@]})) || return 0

    say "stopping $cfg (pid ${pids[*]})"
    for pid in "${pids[@]}"; do
        qs -c "$cfg" kill --pid "$pid" >/dev/null 2>&1 || true
    done

    while ((waited < 50)); do
        mapfile -t pids < <(pids_of "$cfg")
        ((${#pids[@]})) || return 0
        sleep 0.1
        waited=$((waited + 1))
    done

    say "warning: $cfg did not exit gracefully, sending SIGKILL"
    for pid in "${pids[@]}"; do
        kill -9 "$pid" 2>/dev/null || true
    done

    waited=0
    while ((waited < 20)); do
        mapfile -t pids < <(pids_of "$cfg")
        ((${#pids[@]})) || return 0
        sleep 0.1
        waited=$((waited + 1))
    done
    die "$cfg is still running after SIGKILL"
}

check_config() {
    local cfg=$1 config_home="${XDG_CONFIG_HOME:-$HOME/.config}"
    if [[ $cfg == isleap && ! -f "$config_home/quickshell/isleap/shell.qml" ]]; then
        printf 'shell-switch: error: isleap config not found at %s (link ~/Documents/GitHub/isleap-shell/quickshell/isleap there or run scripts/install.sh)\n' \
            "$config_home/quickshell/isleap/shell.qml" >&2
        return 1
    fi
    return 0
}

start_shell() {
    local cfg=$1 waited=0 log
    local -a pids=()

    check_config "$cfg" || return 1

    mapfile -t pids < <(pids_of "$cfg")
    if ((${#pids[@]})); then
        say "$cfg is already running (pid ${pids[*]})"
        return 0
    fi

    mkdir -p "$STATE_DIR"
    log="$STATE_DIR/start-$cfg.log"
    # Close the flock fd (9) in the long-lived child, otherwise the shell
    # process inherits the lock and every later switch blocks forever.
    if ! qs -c "$cfg" -n -d >"$log" 2>&1 9>&-; then
        printf 'shell-switch: error: failed to launch %s:\n' "$cfg" >&2
        tail -n 5 "$log" >&2 || true
        return 1
    fi

    while ((waited < 50)); do
        mapfile -t pids < <(pids_of "$cfg")
        if ((${#pids[@]})); then
            say "started $cfg (pid ${pids[*]})"
            return 0
        fi
        sleep 0.1
        waited=$((waited + 1))
    done
    printf 'shell-switch: error: %s did not start within 5s (check: qs -c %s log)\n' "$cfg" "$cfg" >&2
    return 1
}

stop_others() {
    local keep=$1 cfg
    for cfg in "${SHELLS[@]}"; do
        [[ $cfg == "$keep" ]] || stop_shell "$cfg"
    done
}

acquire_lock() {
    mkdir -p "$STATE_DIR"
    command -v flock >/dev/null 2>&1 || return 0
    exec 9>"$STATE_DIR/switch.lock"
    flock 9
}

cmd_start() {
    local active
    active=$(read_state)
    check_config "$active" || exit 1
    stop_others "$active"
    start_shell "$active" || exit 1
}

cmd_switch() {
    local target=${1:-} current
    valid_shell "$target" || die "usage: shell-switch.sh switch <caelestia|isleap>"
    check_config "$target" || exit 1
    current=$(read_state)
    if [[ $target == "$current" ]]; then
        # Same shell selected: make sure it is the one running.
        local -a pids=()
        mapfile -t pids < <(pids_of "$target")
        if ((${#pids[@]})); then
            stop_others "$target"
            say "$target is already the active shell (pid ${pids[*]})"
            return 0
        fi
    fi
    stop_others "$target"
    stop_shell "$target"
    if ! start_shell "$target"; then
        say "could not start $target; restoring $current"
        write_state "$current"
        start_shell "$current" || true
        exit 1
    fi
    write_state "$target"
}

cmd_stop() {
    local cfg
    for cfg in "${SHELLS[@]}"; do
        stop_shell "$cfg"
    done
    say "stopped (active selection stays: $(read_state))"
}

cmd_restart() {
    local active
    active=$(read_state)
    check_config "$active" || exit 1
    stop_others "$active"
    stop_shell "$active"
    start_shell "$active" || exit 1
}

cmd_status() {
    local active cfg
    local -a pids=()
    active=$(read_state)
    printf 'active: %s\n' "$active"
    for cfg in "${SHELLS[@]}"; do
        mapfile -t pids < <(pids_of "$cfg")
        if ((${#pids[@]})); then
            printf '%-10s running (pid %s)\n' "$cfg" "${pids[*]}"
        else
            printf '%-10s stopped\n' "$cfg"
        fi
    done
}

usage() {
    cat <<'EOF'
Usage: shell-switch.sh <command> [arg]

Commands:
  start                 Start the saved active shell (used by Hyprland autostart)
  switch <shell>        Stop the running shell, save <shell> as active, start it
                        <shell>: caelestia | isleap
  stop                  Stop the running shell (saved active shell is kept)
  restart               Restart the active shell
  status                Show the saved active shell and running instances
  active                Print the saved active shell (caelestia | isleap)
  help                  Show this help

State file: ~/.local/state/isleap-shell/active-shell (default: caelestia)
EOF
}

main() {
    local cmd=${1:-help}
    shift || true
    case "$cmd" in
        start)
            require_qs; acquire_lock; cmd_start
            ;;
        switch)
            require_qs; acquire_lock; cmd_switch "${1:-}"
            ;;
        stop)
            require_qs; acquire_lock; cmd_stop
            ;;
        restart)
            require_qs; acquire_lock; cmd_restart
            ;;
        status)
            require_qs; cmd_status
            ;;
        active)
            read_state
            ;;
        help|-h|--help)
            usage
            ;;
        *)
            usage >&2
            exit 2
            ;;
    esac
}

main "$@"
