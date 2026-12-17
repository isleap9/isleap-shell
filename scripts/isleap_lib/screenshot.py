"""Screenshot capture matching Caelestia's CLI behaviour."""

from __future__ import annotations

import shutil
import subprocess
from datetime import datetime
from pathlib import Path

from . import core

CACHE_DIR = core.STATE_DIR / "screenshots"
SAVED_DIR = core.HOME / "Pictures/Screenshots"


def _focused_monitor_name() -> str | None:
    monitors = core.hypr_json("monitors")
    if not isinstance(monitors, list):
        return None
    focused = next((m for m in monitors if isinstance(m, dict) and m.get("focused")), None)
    return focused.get("name") if focused else None


def _copy(data: bytes) -> None:
    core.require_command("wl-copy", "wl-clipboard")
    subprocess.run(["wl-copy"], input=data)


def _swappy(data: bytes | None = None, path: Path | None = None) -> bool:
    if not core.have("swappy"):
        return False
    if data is not None:
        proc = subprocess.Popen(["swappy", "-f", "-"], stdin=subprocess.PIPE, start_new_session=True)
        assert proc.stdin is not None
        proc.stdin.write(data)
        proc.stdin.close()
    elif path is not None:
        subprocess.Popen(["swappy", "-f", str(path)], start_new_session=True)
    return True


def _notify_action(title: str, body: str, actions: list[tuple[str, str]], icon: str | None = None) -> str | None:
    if not core.have("notify-send"):
        core.notify(title, body, icon=icon)
        return None
    command = ["notify-send", "-a", "isleap"]
    if icon:
        command += ["-i", icon]
    for key, label in actions:
        command.append(f"--action={key}={label}")
    command += [title, body]
    proc = core.run_quiet(command)
    action = (proc.stdout or "").strip()
    return action or None


def _save_cached(path: Path) -> None:
    dest = SAVED_DIR / path.name
    SAVED_DIR.mkdir(parents=True, exist_ok=True)
    shutil.move(str(path), str(dest))
    core.notify("Screenshot saved", f"Saved to {dest}")


def _store_and_notify(data: bytes) -> None:
    _copy(data)
    CACHE_DIR.mkdir(parents=True, exist_ok=True)
    dest = CACHE_DIR / (datetime.now().strftime("%Y%m%d%H%M%S") + ".png")
    dest.write_bytes(data)
    action = _notify_action(
        "Screenshot taken",
        f"Screenshot stored in {dest} and copied to clipboard",
        [("open", "Open"), ("save", "Save")],
        icon="image-x-generic-symbolic",
    )
    if action == "open":
        if not _swappy(path=dest):
            subprocess.Popen(["xdg-open", str(dest)], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True)
    elif action == "save":
        _save_cached(dest)


def _grim(args: list[str]) -> bytes:
    core.require_command("grim", "grim")
    proc = subprocess.run(["grim", *args, "-"], capture_output=True)
    if proc.returncode != 0 or not proc.stdout:
        core.die((proc.stderr or b"grim failed").decode(errors="replace").strip())
    return proc.stdout


def _region_capture(geometry: str) -> None:
    data = _grim(["-l", "0", "-g", geometry.strip()])
    if _swappy(data=data):
        return
    _store_and_notify(data)


def fullscreen() -> None:
    command = []
    monitor = _focused_monitor_name()
    if monitor:
        command = ["-o", monitor]
    data = _grim(command)
    _copy(data)
    CACHE_DIR.mkdir(parents=True, exist_ok=True)
    dest = CACHE_DIR / datetime.now().strftime("%Y%m%d%H%M%S")
    dest.write_bytes(data)
    action = _notify_action(
        "Screenshot taken",
        f"Screenshot stored in {dest} and copied to clipboard",
        [("open", "Open"), ("save", "Save")],
        icon="image-x-generic-symbolic",
    )
    if action == "open":
        if not _swappy(path=dest):
            subprocess.Popen(["xdg-open", str(dest)], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True)
    elif action == "save":
        SAVED_DIR.mkdir(parents=True, exist_ok=True)
        new_dest = SAVED_DIR / (dest.name + ".png")
        shutil.move(str(dest), str(new_dest))
        core.notify("Screenshot saved", f"Saved to {new_dest}")


def region(selector: str | None, freeze: bool = False) -> None:
    if selector is None or selector == "slurp":
        if core.shell_running():
            core.ipc_call("picker", "openFreeze" if freeze else "open")
            return
        core.require_command("slurp", "slurp")
        proc = subprocess.run(["slurp"], capture_output=True, text=True)
        geometry = (proc.stdout or "").strip()
        if proc.returncode != 0 or not geometry:
            return
        _region_capture(geometry)
        return
    _region_capture(selector)


def cmd_screenshot(args) -> None:
    if args.region is not None:
        region(args.region, args.freeze)
    else:
        fullscreen()
