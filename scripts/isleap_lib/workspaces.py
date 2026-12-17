"""Special-workspace toggles (`isleap toggle <workspace>`)."""

from __future__ import annotations

import shlex

from . import core


def _is_subset(superset, subset) -> bool:
    if not isinstance(superset, dict) or not isinstance(subset, dict):
        return False
    for key, value in subset.items():
        if key not in superset:
            return False
        actual = superset[key]
        if isinstance(value, dict):
            if not _is_subset(actual, value):
                return False
        elif isinstance(value, str):
            if not isinstance(actual, str) or value not in actual:
                return False
        elif isinstance(value, list):
            if not isinstance(actual, list) or not set(value) <= set(actual):
                return False
        elif value != actual:
            return False
    return True


def _client_matches(client: dict, matches: list) -> bool:
    for match in matches or []:
        if _is_subset(client, match):
            return True
    return False


def _clients() -> list:
    data = core.hypr_json("clients")
    return data if isinstance(data, list) else []


def _monitors() -> list:
    data = core.hypr_json("monitors")
    return data if isinstance(data, list) else []


def toggle_special(name: str) -> None:
    if name == "specialws":
        focused = next((m for m in _monitors() if m.get("focused")), None)
        if focused:
            special = (focused.get("specialWorkspace") or {}).get("name", "")
            special = special[8:] if special.startswith("special:") else "special"
            core.hypr_dispatch("togglespecialworkspace", special)
        return

    toggles = core.read_cli_config().get("toggles", {})
    clients = _clients()
    spawned = False
    entries = toggles.get(name) if isinstance(toggles, dict) else None
    if isinstance(entries, dict):
        for client_cfg in entries.values():
            if not isinstance(client_cfg, dict) or not client_cfg.get("enable", True):
                continue
            matches = client_cfg.get("match") or []

            def selector(client, matches=matches):
                return _client_matches(client, matches)

            command = client_cfg.get("command") or []
            if command:
                running = any(selector(client) for client in clients)
                first = str(command[0])
                available = first.endswith(".desktop") or core.have(first)
                if not running and available:
                    prefix = f"[workspace special:{name}] "
                    core.hypr_dispatch("exec", prefix + shlex.join([str(part) for part in command]))
                    spawned = True
            if client_cfg.get("move"):
                for client in clients:
                    if not selector(client):
                        continue
                    workspace = client.get("workspace") or {}
                    if workspace.get("name") == f"special:{name}":
                        continue
                    address = client.get("address", "")
                    if address:
                        core.hypr_dispatch("movetoworkspacesilent", f"special:{name},address:{address}")
    if not spawned:
        core.hypr_dispatch("togglespecialworkspace", name)


def cmd_toggle(args) -> None:
    toggle_special(args.workspace)
