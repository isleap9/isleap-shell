"""Window resizer daemon and one-shot PiP/size rules (Caelestia parity)."""

from __future__ import annotations

import os
import re
import socket
import time
from pathlib import Path

from . import core


class WindowRule:
    def __init__(self, name: str, match_type: str, width: str, height: str, actions: list[str]):
        self.name = name
        self.match_type = match_type
        self.width = width
        self.height = height
        self.actions = actions


def _load_rules() -> list[WindowRule]:
    rules = core.read_cli_config().get("resizer", {}).get("rules") or []
    source = rules if rules else core.DEFAULT_RESIZER_RULES
    parsed = []
    for raw in source:
        try:
            parsed.append(
                WindowRule(
                    str(raw["name"]),
                    str(raw["matchType"]),
                    str(raw.get("width", "")),
                    str(raw.get("height", "")),
                    list(raw.get("actions", [])),
                )
            )
        except (KeyError, TypeError):
            continue
    if parsed:
        return parsed
    return [
        WindowRule(str(raw["name"]), str(raw["matchType"]), str(raw.get("width", "")), str(raw.get("height", "")), list(raw.get("actions", [])))
        for raw in core.DEFAULT_RESIZER_RULES
    ]


def _lua(expr: str, legacy: str) -> bool:
    return core.hypr_dispatch_raw(expr, legacy)


def _resize(width, height, address: str) -> None:
    _lua(
        f'hl.dsp.window.resize({{x = {width}, y = {height}, exact = true, window = "address:{address}"}})',
        f"resizewindowpixel exact {width} {height},address:{address}",
    )


def _move(x, y, address: str) -> None:
    _lua(
        f'hl.dsp.window.move({{x = {int(x)}, y = {int(y)}, window = "address:{address}"}})',
        f"movewindowpixel exact {int(x)} {int(y)},address:{address}",
    )


def _float(address: str) -> None:
    _lua(
        f'hl.dsp.window.float({{action = "toggle", window = "address:{address}"}})',
        f"togglefloating address:{address}",
    )


def _center() -> None:
    _lua("hl.dsp.window.center()", "centerwindow")


def _message(name: str):
    return core.hypr_json(name)


def _clients() -> list:
    data = _message("clients")
    return data if isinstance(data, list) else []


def _get_window_info(window_id: str):
    address = f"0x{window_id}"
    for client in _clients():
        if isinstance(client, dict) and client.get("address") == address:
            return client
    return None


def _apply_pip(window_id: str) -> None:
    client = _get_window_info(window_id)
    if not client or not client.get("floating"):
        return
    address = f"0x{window_id}"
    workspaces = _message("workspaces")
    monitors = _message("monitors")
    if not isinstance(workspaces, list) or not isinstance(monitors, list):
        return
    workspace = next((w for w in workspaces if w.get("name") == (client.get("workspace") or {}).get("name")), None)
    if not workspace:
        return
    monitor = next((m for m in monitors if m.get("id") == workspace.get("monitorID")), None)
    if not monitor:
        return
    try:
        width, height = client["size"][0], client["size"][1]
        mw = monitor["width"] / monitor["scale"]
        mh = monitor["height"] / monitor["scale"]
        scale_factor = mh / 4 / height
        new_w = max(int(width * scale_factor), 200)
        new_h = max(int(height * scale_factor), 150)
        offset = min(mw, mh) * 0.03
        move_x = monitor["x"] + mw - new_w - offset
        move_y = monitor["y"] + mh - new_h - offset
    except (KeyError, TypeError, ZeroDivisionError):
        return
    _resize(new_w, new_h, address)
    _move(int(move_x), int(move_y), address)
    print(f"Applied PiP action to window {address}: {new_w}x{new_h} at ({int(move_x)},{int(move_y)})")


def _resolve_size(client, width: str, height: str):
    """Convert percentage dimensions to pixels (Hyprland's Lua resize wants numbers)."""
    if not client:
        return width, height
    monitors = _message("monitors")
    if not isinstance(monitors, list):
        return width, height
    monitor = next((m for m in monitors if m.get("id") == client.get("monitor")), None)
    if monitor is None:
        monitor = next((m for m in monitors if m.get("focused")), None)
    if not monitor:
        return width, height
    scale = monitor.get("scale") or 1
    try:
        mw = monitor["width"] / scale
        mh = monitor["height"] / scale
    except (KeyError, TypeError):
        return width, height

    def resolve(value, extent):
        text = str(value).strip()
        if text.endswith("%"):
            try:
                return int(round(extent * float(text[:-1]) / 100))
            except ValueError:
                return value
        try:
            return int(round(float(text)))
        except ValueError:
            return value

    return resolve(width, mw), resolve(height, mh)


def _apply_actions(window_id: str, width: str, height: str, actions: list[str]) -> bool:
    if "pip" in actions:
        _apply_pip(window_id)
        return True
    client = _get_window_info(window_id)
    if client and "float" in actions and not client.get("floating"):
        _float(f"0x{window_id}")
    actual_width, actual_height = _resolve_size(client, width, height)
    _resize(actual_width, actual_height, f"0x{window_id}")
    if "center" in actions:
        _center()
    print(
        f"Applied actions to window 0x{window_id}: {actual_width} x {actual_height} ({', '.join(actions)})",
        flush=True,
    )
    return True


def _match(rule: WindowRule, title: str, initial_title: str) -> bool:
    if rule.match_type == "initialTitle":
        return initial_title == rule.name
    if rule.match_type == "titleContains":
        return rule.name in title
    if rule.match_type == "titleExact":
        return title == rule.name
    if rule.match_type == "titleRegex":
        try:
            return bool(re.search(rule.name, title))
        except re.error:
            return False
    return False


class _Daemon:
    def __init__(self):
        self.rules = _load_rules()
        self.timeout_tracker: dict[str, float] = {}

    def _rate_limited(self, key: str) -> bool:
        now = time.time()
        if now < self.timeout_tracker.get(key, 0) + 1:
            return True
        self.timeout_tracker[key] = now
        return False

    def _handle_title_event(self, event: str) -> None:
        try:
            if ">>>" in event:
                window_id = event.split(">>>")[1].split(",")[0]
            else:
                window_id = event.split(">>")[1].split(",")[0]
            window_id = window_id.lstrip(">")
            if not all(c in "0123456789abcdefABCDEF" for c in window_id):
                return
            info = _get_window_info(window_id)
            if not info:
                return
            title = info.get("title", "")
            initial = info.get("initialTitle", "")
            rule = next((r for r in self.rules if _match(r, title, initial)), None)
            if rule and not self._rate_limited(window_id):
                _apply_actions(window_id, rule.width, rule.height, rule.actions)
        except (IndexError, ValueError):
            return

    def _handle_open_event(self, event: str) -> None:
        try:
            if "openwindow>>>" in event:
                data = event[13:]
            else:
                data = event[12:]
            window_id, _workspace, _cls, title = data.split(",", 3)
            window_id = window_id.lstrip(">")
            if not all(c in "0123456789abcdefABCDEF" for c in window_id):
                return
            rule = next((r for r in self.rules if _match(r, title, title)), None)
            if rule and not self._rate_limited(window_id):
                _apply_actions(window_id, rule.width, rule.height, rule.actions)
        except (IndexError, ValueError):
            return

    def run(self) -> None:
        socket_path = Path(os.environ.get("XDG_RUNTIME_DIR", "/run/user/1000")) / "hypr"
        instance = os.environ.get("HYPRLAND_INSTANCE_SIGNATURE", "")
        socket_path = socket_path / instance / ".socket2.sock"
        if not socket_path.exists():
            core.die(f"Hyprland socket not found at {socket_path}")
        print("Hyprland window resizer started")
        try:
            with socket.socket(socket.AF_UNIX, socket.SOCK_STREAM) as sock:
                sock.connect(str(socket_path))
                buffer = ""
                while True:
                    data = sock.recv(4096).decode(errors="ignore")
                    if not data:
                        continue
                    buffer += data
                    while "\n" in buffer:
                        line, buffer = buffer.split("\n", 1)
                        if line.startswith("windowtitle"):
                            self._handle_title_event(line)
                        elif line.startswith("openwindow"):
                            self._handle_open_event(line)
        except KeyboardInterrupt:
            print("Hyprland window resizer stopped")


def _run_pip_mode() -> None:
    active = _message("activewindow")
    if not isinstance(active, dict) or not active.get("address"):
        core.die("no active window found")
    address = active.get("address", "")
    if not address.startswith("0x"):
        core.die("invalid window address")
    if not active.get("floating"):
        print(f"window '{active.get('title', '')}' is not floating; PiP only works on floating windows.")
        return
    _apply_pip(address[2:])


def _find_matching(rule: WindowRule):
    matching = []
    for client in _clients():
        if not isinstance(client, dict):
            continue
        title = client.get("title", "")
        initial = client.get("initialTitle", "")
        if rule.match_type == "initialTitle":
            ok = initial == rule.name
        elif rule.match_type == "titleContains":
            ok = rule.name in title
        elif rule.match_type == "titleExact":
            ok = title == rule.name
        elif rule.match_type == "titleRegex":
            try:
                ok = bool(re.search(rule.name, title))
            except re.error:
                ok = False
        else:
            ok = False
        if ok:
            matching.append(client)
    return matching


def cmd_resizer(args) -> None:
    if args.daemon:
        _Daemon().run()
        return
    if args.pattern == "pip" and not args.match_type:
        _run_pip_mode()
        return
    if args.pattern and args.match_type and args.width and args.height:
        actions = args.actions.split(",") if args.actions else []
        if args.pattern.lower() == "active":
            active = _message("activewindow")
            if not isinstance(active, dict) or not str(active.get("address", "")).startswith("0x"):
                core.die("no active window found")
            _apply_actions(active["address"][2:], args.width, args.height, actions)
            return
        rule = WindowRule(args.pattern, args.match_type, args.width, args.height, actions)
        matches = _find_matching(rule)
        if not matches:
            print(f"no windows found matching pattern '{rule.name}' with match type '{rule.match_type}'")
            return
        for client in matches:
            _apply_actions(client["address"][2:], rule.width, rule.height, rule.actions)
        return
    print(
        "Resizer daemon - use --daemon to start, 'pip' for quick pip mode, or provide "
        "pattern, match_type, width, height, and actions for active mode"
    )
