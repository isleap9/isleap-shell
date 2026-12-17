"""MPRIS control via the shell IPC handler with a playerctl fallback."""

from __future__ import annotations

import json

from . import core

FIELDS = {
    "trackTitle": "title",
    "trackArtist": "artist",
    "trackAlbum": "album",
    "position": "position",
    "length": "length",
    "identity": "identity",
    "status": "status",
}

PLAYERCTL_FIELDS = {
    "trackTitle": "{{title}}",
    "trackArtist": "{{artist}}",
    "trackAlbum": "{{album}}",
    "length": "{{mpris:length}}",
    "identity": "{{playerName}}",
    "status": "{{status}}",
}


def _playerctl(*args: str) -> str:
    core.require_command("playerctl", "playerctl")
    proc = core.run_quiet(["playerctl", *args])
    if proc.returncode != 0:
        core.die((proc.stderr or proc.stdout or "playerctl failed").strip())
    return (proc.stdout or "").strip()


def _fallback_value(field: str) -> str:
    if field == "position":
        value = _playerctl("position")
    elif field == "identity":
        value = _playerctl("metadata", "--format", "{{playerName}}")
        if not value:
            players = _playerctl("-l").splitlines()
            value = players[0] if players else ""
    elif field in PLAYERCTL_FIELDS:
        value = _playerctl("metadata", "--format", PLAYERCTL_FIELDS[field])
    else:
        core.die(f"unknown mpris field: {field}")
    if field in ("length",):
        try:
            return f"{int(float(value)) / 1_000_000:.0f}"
        except ValueError:
            return value
    return value


def cmd_shell_mpris(argv: list[str]) -> None:
    action = argv[0] if argv else ""
    rest = argv[1:]
    if not action:
        core.die("usage: isleap shell mpris <play|pause|playPause|stop|next|previous|list|getActive <field>>")
    simple = {"play", "pause", "playPause", "stop", "next", "previous"}
    if action in simple:
        if rest:
            core.die(f"mpris {action}: too many arguments")
        if core.shell_running():
            core.ipc_call("mpris", action)
        else:
            mapping = {"playPause": "play-pause", "previous": "previous"}
            _playerctl(mapping.get(action, action))
        return
    if action == "list":
        if rest:
            core.die("mpris list: too many arguments")
        if core.shell_running():
            output = core.ipc_call("mpris", "list")
            if output:
                print(output)
        else:
            output = _playerctl("-l")
            if output:
                print(output)
        return
    if action == "getActive":
        if len(rest) != 1:
            core.die("usage: isleap shell mpris getActive <trackTitle|trackArtist|trackAlbum|position|length|identity>")
        field = rest[0]
        if field not in FIELDS:
            core.die(f"unknown mpris field: {field}")
        if core.shell_running():
            print(core.ipc_call("mpris", "getActive", field))
        else:
            print(_fallback_value(field))
        return
    if action == "info":
        if core.shell_running():
            output = core.ipc_call("mpris", "info")
            try:
                print(json.dumps(json.loads(output)))
            except ValueError:
                print(output)
        else:
            info = {field: _fallback_value(field) for field in FIELDS}
            print(json.dumps(info))
        return
    core.die(f"unknown mpris command: {action}")
