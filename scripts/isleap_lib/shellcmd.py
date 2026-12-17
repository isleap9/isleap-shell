"""`isleap shell ...` lifecycle and isleap IPC extension commands."""

from __future__ import annotations

import json
import os
import signal
import subprocess
import sys
import time

from . import core

SHELL_EXTENSIONS = ("drawers", "mpris", "wallpaper", "notifs", "settings", "dashboard", "files", "status")


def _print_ipc(*message: str) -> None:
    if len(message) < 2:
        core.die("usage: isleap shell <target> <function> [args...]")
    output = core.ipc_call(message[0], message[1], *message[2:])
    if output:
        print(output)


def _shell_command(*args: str) -> str:
    proc = core.run_quiet(["qs", *args])
    return (proc.stdout or "") + (proc.stderr or "")


def stop_instances() -> None:
    instances = core.shell_instances()
    pids = [int(inst["pid"]) for inst in instances if isinstance(inst.get("pid"), (int, float))]
    if not pids:
        return
    for pid in pids:
        proc = core.run_quiet(["qs", "kill", "--pid", str(pid)])
        if proc.returncode != 0:
            try:
                os.kill(pid, signal.SIGTERM)
            except ProcessLookupError:
                pass
    deadline = time.monotonic() + 5
    while time.monotonic() < deadline:
        remaining = {int(i["pid"]) for i in core.shell_instances() if isinstance(i.get("pid"), (int, float))}
        if not remaining:
            return
        time.sleep(0.1)
    for inst in core.shell_instances():
        try:
            os.kill(int(inst["pid"]), signal.SIGKILL)
        except (ProcessLookupError, ValueError, KeyError):
            pass
    deadline = time.monotonic() + 2
    while time.monotonic() < deadline:
        if not core.shell_instances():
            return
        time.sleep(0.1)
    core.die("an instance of the shell is still running")


def start_shell(daemon: bool, log_rules: str | None = None) -> None:
    base = ["qs", "-n"]
    if log_rules:
        base += ["--log-rules", log_rules]
    if daemon:
        proc = subprocess.run([*base, "-d"])
        if proc.returncode != 0:
            core.die("failed to start the shell")
        return
    try:
        proc = subprocess.Popen(base, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
    except FileNotFoundError:
        core.die("qs (quickshell) is not installed")
    assert proc.stdout is not None
    for line in proc.stdout:
        if "Cannot open: file://" in line and "/imagecache/" in line:
            continue
        sys.stdout.write(line)
        sys.stdout.flush()
    raise SystemExit(proc.wait())


def _log_noise(line: str) -> bool:
    return "Cannot open: file://" in line and "/imagecache/" in line


def print_log(follow: bool = False, rules: str | None = None, lines: int | None = None) -> None:
    command = ["qs", "log"]
    if follow:
        command.append("-f")
    if lines:
        command += ["-t", str(lines)]
    if rules:
        command += ["-r", rules]
    if follow:
        try:
            proc = subprocess.Popen(command, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
        except FileNotFoundError:
            core.die("qs (quickshell) is not installed")
        assert proc.stdout is not None
        for line in proc.stdout:
            if not _log_noise(line):
                sys.stdout.write(line)
                sys.stdout.flush()
        raise SystemExit(proc.wait())
    proc = core.run_quiet(command)
    if proc.returncode not in (0, None) and not (proc.stdout or proc.stderr):
        core.die("qs (quickshell) is not installed")
    output = (proc.stdout or "") + (proc.stderr or "")
    for line in output.splitlines():
        if not _log_noise(line):
            print(line)
    raise SystemExit(proc.returncode)


def cmd_shell(argv: list[str]) -> None:
    if argv and argv[0] in SHELL_EXTENSIONS:
        extension = argv[0]
        rest = argv[1:]
        if extension == "drawers":
            cmd_shell_drawers(rest)
        elif extension == "mpris":
            from . import media

            media.cmd_shell_mpris(rest)
        elif extension == "wallpaper":
            cmd_shell_wallpaper(rest)
        elif extension == "notifs":
            cmd_shell_notifs(rest)
        elif extension == "settings":
            cmd_shell_settings(rest)
        elif extension == "dashboard":
            cmd_shell_dashboard(rest)
        elif extension == "files":
            cmd_shell_files(rest)
        elif extension == "status":
            cmd_shell_status(rest)
        return

    daemon = restart = kill = show = log = False
    follow = False
    log_rules = None
    lines = None
    message: list[str] = []
    index = 0
    while index < len(argv):
        token = argv[index]
        if token in ("-d", "--daemon"):
            daemon = True
        elif token in ("-r", "--restart"):
            restart = True
        elif token in ("-k", "--kill"):
            kill = True
        elif token in ("-s", "--show"):
            show = True
        elif token in ("-l", "--log"):
            log = True
        elif token in ("-f", "--follow"):
            follow = True
        elif token == "--log-rules":
            index += 1
            if index >= len(argv):
                core.die("--log-rules requires a value")
            log_rules = argv[index]
        elif token in ("-t", "--lines"):
            index += 1
            if index >= len(argv):
                core.die("--lines requires a number")
            try:
                lines = int(argv[index])
            except ValueError:
                core.die("--lines requires a number")
        elif token.startswith("-"):
            core.die(f"unknown shell option: {token}")
        else:
            message.append(token)
        index += 1

    if show:
        sys.stdout.write(_shell_command("ipc", "show"))
    elif log:
        print_log(follow=follow, rules=log_rules, lines=lines)
    elif kill:
        stop_instances()
    elif restart:
        stop_instances()
        start_shell(daemon=True, log_rules=log_rules)
    elif message:
        _print_ipc(*message)
    else:
        start_shell(daemon=daemon, log_rules=log_rules)


def cmd_shell_drawers(argv: list[str]) -> None:
    sub = argv[0] if argv else "list"
    rest = argv[1:]
    if sub == "list":
        core.require_shell()
        print(core.ipc_call("drawers", "list"))
    elif sub in ("toggle", "open", "isOpen"):
        if len(rest) != 1:
            core.die(f"usage: isleap shell drawers {sub} <drawer>")
        name = rest[0]
        if name not in core.DRAWERS:
            core.die(f"unknown drawer '{name}' (valid: {' '.join(core.DRAWERS)})")
        core.require_shell()
        output = core.ipc_call("drawers", sub, name)
        if output:
            print(output)
    elif sub == "close":
        if rest:
            core.die("shell drawers close: too many arguments")
        core.require_shell()
        core.ipc_call("drawers", "close")
    else:
        core.die(f"unknown drawers command: {sub}")


def cmd_shell_dashboard(argv: list[str]) -> None:
    sub = argv[0] if argv else "tab"
    rest = argv[1:]
    if sub != "tab":
        core.die(f"unknown dashboard command: {sub}")
    core.require_shell()
    if not rest:
        print(core.ipc_call("dashboard", "current"))
        return
    if len(rest) != 1:
        core.die("usage: isleap shell dashboard [tab [id]]")
    tab = rest[0]
    if tab not in core.DASHBOARD_TABS:
        core.die(f"unknown dashboard tab '{tab}' (valid: {' '.join(core.DASHBOARD_TABS)})")
    core.ipc_call("dashboard", "tab", tab)


def cmd_shell_settings(argv: list[str]) -> None:
    sub = argv[0] if argv else "toggle"
    rest = argv[1:]
    if sub in ("toggle", "open", "close"):
        if rest:
            core.die(f"settings {sub}: too many arguments")
        core.require_shell()
        core.ipc_call("settings", sub)
    elif sub == "page":
        if len(rest) != 1:
            core.die("usage: isleap shell settings page <id>")
        page = rest[0]
        if page not in core.SETTINGS_PAGES:
            core.die(f"unknown settings page '{page}' (valid: {' '.join(core.SETTINGS_PAGES)})")
        core.require_shell()
        core.ipc_call("settings", "showPage", page)
    elif sub == "isOpen":
        core.require_shell()
        print(core.ipc_call("settings", "isOpen"))
    else:
        core.die(f"unknown settings command: {sub}")


def cmd_shell_files(argv: list[str]) -> None:
    sub = argv[0] if argv else "launch"
    rest = argv[1:]
    core.require_shell()
    if sub == "launch":
        if rest:
            core.die("files launch: too many arguments")
        core.ipc_call("files", "launch")
    elif sub == "open":
        if len(rest) != 1:
            core.die("usage: isleap shell files open <path>")
        core.ipc_call("files", "launchPath", rest[0])
    elif sub == "toggle":
        if rest:
            core.die("files toggle: too many arguments")
        core.ipc_call("files", "toggle")
    elif sub == "close":
        if rest:
            core.die("files close: too many arguments")
        core.ipc_call("files", "close")
    elif sub == "count":
        if rest:
            core.die("files count: too many arguments")
        print(core.ipc_call("files", "count"))
    elif sub == "isOpen":
        print(core.ipc_call("files", "isOpen"))
    else:
        core.die(f"unknown files command: {sub}")


def _dnd_state() -> bool:
    if core.shell_running():
        return core.ipc_call("notifs", "isDnd").strip() == "true"
    value = core.config_get("notifications", "doNotDisturb", default=False)
    return bool(value)


def cmd_shell_notifs(argv: list[str]) -> None:
    sub = argv[0] if argv else "count"
    rest = argv[1:]
    if sub in ("count", "list", "clear"):
        if rest:
            core.die(f"notifs {sub}: too many arguments")
        core.require_shell()
        output = core.ipc_call("notifs", sub)
        if output:
            print(output)
    elif sub == "dnd":
        action = rest[0] if rest else "status"
        if len(rest) > 1:
            core.die("notifs dnd: too many arguments")
        if action not in ("status", "on", "off", "toggle"):
            core.die(f"unknown dnd action: {action} (use on|off|toggle)")
        if action == "status":
            print("on" if _dnd_state() else "off")
            return
        if core.shell_running():
            current = core.ipc_call("notifs", "isDnd").strip() == "true"
            should_toggle = action == "toggle" or (action == "on" and not current) or (action == "off" and current)
            if should_toggle:
                core.ipc_call("notifs", "toggleDnd")
        else:
            def mutate(data):
                notifications = data.setdefault("notifications", {})
                current = bool(notifications.get("doNotDisturb", False))
                if action == "toggle":
                    notifications["doNotDisturb"] = not current
                elif action == "on":
                    notifications["doNotDisturb"] = True
                elif action == "off":
                    notifications["doNotDisturb"] = False

            core.config_update(mutate)
        print("on" if _dnd_state() else "off")
    else:
        core.die(f"unknown notifs command: {sub}")


def cmd_shell_wallpaper(argv: list[str]) -> None:
    from . import wallpaper

    sub = argv[0] if argv else "get"
    rest = argv[1:]
    if sub == "list":
        if rest:
            core.die("usage: isleap shell wallpaper list [dir]")
        for path in wallpaper.list_wallpapers(rest[0] if rest else None):
            print(path)
    elif sub == "get":
        print(wallpaper.get_wallpaper() or "No wallpaper set")
    elif sub == "set":
        if len(rest) != 1:
            core.die("usage: isleap shell wallpaper set <path>")
        print(wallpaper.set_wallpaper(rest[0]))
    else:
        core.die(f"unknown wallpaper command: {sub}")


def cmd_shell_status(argv: list[str]) -> None:
    as_json = False
    for token in argv:
        if token == "--json":
            as_json = True
        else:
            core.die(f"unknown status option: {token}")
    instances = core.shell_instances()
    running = bool(instances)
    pid = instances[0].get("pid") if running and isinstance(instances[0], dict) else None
    ipc_ok = core.ipc_available() if running else False
    wallpaper = core.config_appearance("wallpaper", "") or ""
    appearance = core.config_get("appearance", default={}) or {}
    mode = appearance.get("mode", "dark")
    variant = appearance.get("schemeType", "scheme-tonal-spot")
    contrast = appearance.get("contrast", 0)
    scheme_name = appearance.get("schemeName") or "dynamic"
    flavour = appearance.get("schemeFlavour") or "default"
    data = {
        "running": running,
        "pid": pid,
        "ipc": "ok" if ipc_ok else ("unavailable" if running else "stopped"),
        "config": str(core.CONFIG_PATH),
        "state": str(core.STATE_DIR / "colors.json"),
        "wallpaper": wallpaper or None,
        "theme": {"name": scheme_name, "flavour": flavour, "mode": mode, "scheme": variant, "contrast": contrast},
    }
    if as_json:
        print(json.dumps(data))
        return
    if running:
        print(f"shell: running{f' (pid {pid})' if pid else ''}")
    else:
        print("shell: stopped")
    print(f"ipc: {data['ipc']}")
    print(f"config: {data['config']}")
    print(f"state: {data['state']}")
    print(f"wallpaper: {wallpaper or '(none)'}")
    print(f"theme: {scheme_name}/{flavour}, {mode}, {variant}, contrast {contrast}")


def cmd_lock(_args=None) -> None:
    core.require_command("hyprlock", "hyprlock")
    subprocess.Popen(["hyprlock"], stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True)


def cmd_brightness(args) -> None:
    direction = args.direction
    step = args.step if args.step is not None else 5
    if not isinstance(step, int) or step <= 0:
        core.die("brightness step must be a positive integer percentage")
    core.require_command("brightnessctl", "brightnessctl")
    sign = "+" if direction == "up" else "-"
    proc = core.run_quiet(["brightnessctl", "set", f"{step}%{sign}"])
    if proc.returncode != 0:
        core.die((proc.stderr or proc.stdout or "brightnessctl failed").strip())
