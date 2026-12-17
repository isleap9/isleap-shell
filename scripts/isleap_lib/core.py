"""Shared helpers for the isleap CLI: paths, config files, IPC and Hyprland."""

from __future__ import annotations

import copy
import json
import os
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parents[2]
SCRIPT_DIR = REPO_ROOT / "scripts"
HOME = Path(os.environ.get("HOME") or str(Path.home()))
CONFIG_DIR = Path(os.environ.get("XDG_CONFIG_HOME", HOME / ".config")) / "isleap-shell"
CONFIG_PATH = CONFIG_DIR / "config.json"
CLI_CONFIG_PATH = CONFIG_DIR / "cli.json"
STATE_DIR = Path(os.environ.get("XDG_STATE_HOME", HOME / ".local/state")) / "isleap-shell"
DATA_DIR = Path(os.environ.get("XDG_DATA_HOME", HOME / ".local/share")) / "isleap-shell"
THEME_HOOK = SCRIPT_DIR / "theme-hook.sh"
MATUGEN_RUN = SCRIPT_DIR / "matugen-run.sh"
USER_TEMPLATES_DIR = CONFIG_DIR / "templates"
THEME_OUT_DIR = STATE_DIR / "theme"

DRAWERS = [
    "launcher",
    "dashboard",
    "controlcenter",
    "power",
    "audio",
    "network",
    "bluetooth",
    "battery",
]
DASHBOARD_TABS = ["dashboard", "media", "performance", "weather"]
SETTINGS_PAGES = [
    "appearance",
    "bar",
    "monitors",
    "drawers",
    "dashboard",
    "launcher",
    "files",
    "notifications",
    "wallpaper",
    "animations",
    "keybinds",
    "cli",
    "services",
    "about",
]
IMAGE_EXTENSIONS = [".jpg", ".jpeg", ".png", ".webp", ".bmp", ".gif", ".jfif", ".avif"]
VIDEO_EXTENSIONS = [".mp4", ".mkv", ".webm", ".mov", ".avi"]

# Matugen scheme type <-> Caelestia variant name.
MATUGEN_VARIANTS = [
    "tonalspot",
    "vibrant",
    "expressive",
    "fidelity",
    "fruitsalad",
    "monochrome",
    "neutral",
    "rainbow",
    "content",
    "smart",
]
MATUGEN_TO_VARIANT = {
    "scheme-tonal-spot": "tonalspot",
    "scheme-vibrant": "vibrant",
    "scheme-expressive": "expressive",
    "scheme-fidelity": "fidelity",
    "scheme-content": "content",
    "scheme-neutral": "neutral",
    "scheme-monochrome": "monochrome",
    "scheme-rainbow": "rainbow",
    "scheme-fruit-salad": "fruitsalad",
    "scheme-smart": "smart",
}
VARIANT_TO_MATUGEN = {v: k for k, v in MATUGEN_TO_VARIANT.items()}
# Caelestia variant names accepted by `scheme list/set -v` (no smart).
SCHEME_VARIANTS = MATUGEN_VARIANTS[:-1]

DEFAULT_CLI_CONFIG: dict = {
    "toggles": {
        "communication": {
            "discord": {
                "enable": True,
                "match": [{"class": "discord"}],
                "command": ["discord"],
                "move": True,
            },
            "whatsapp": {
                "enable": True,
                "match": [{"class": "whatsapp"}],
                "move": True,
            },
        },
        "music": {
            "spotify": {
                "enable": True,
                "match": [
                    {"class": "Spotify"},
                    {"initialTitle": "Spotify"},
                    {"initialTitle": "Spotify Free"},
                ],
                "command": ["spicetify", "watch", "-s"],
                "move": True,
            },
            "feishin": {
                "enable": True,
                "match": [{"class": "feishin"}],
                "move": True,
            },
        },
        "sysmon": {
            "btop": {
                "enable": True,
                "match": [{"class": "btop", "title": "btop", "workspace": {"name": "special:sysmon"}}],
                "command": ["foot", "-a", "btop", "-T", "btop", "fish", "-C", "exec btop"],
            },
        },
        "todo": {
            "todoist": {
                "enable": True,
                "match": [{"class": "Todoist"}],
                "command": ["todoist"],
                "move": True,
            },
        },
    },
    "record": {"extraArgs": []},
    "resizer": {"rules": []},
    "wallpaper": {"postHook": ""},
    "theme": {
        "enableTerm": True,
        "enableHypr": True,
        "enableDiscord": True,
        "enableSpicetify": True,
        "enablePandora": True,
        "enableFuzzel": True,
        "enableBtop": True,
        "enableNvtop": True,
        "enableHtop": True,
        "enableGtk": True,
        "enableQt": True,
        "enableWarp": True,
        "enableChromium": True,
        "enableZed": True,
        "enableCava": True,
        "iconTheme": "",
        "iconThemeLight": "",
        "iconThemeDark": "",
        "postHook": "",
    },
}

DEFAULT_RESIZER_RULES = [
    {
        "name": "(Bitwarden",
        "matchType": "titleContains",
        "width": "20%",
        "height": "54%",
        "actions": ["float", "center"],
    },
    {
        "name": "^[Pp]icture(-| )in(-| )[Pp]icture$",
        "matchType": "titleRegex",
        "width": "",
        "height": "",
        "actions": ["pip"],
    },
]


class IsleapError(Exception):
    """Expected command failure; printed without a traceback."""


def die(message: str, code: int = 1):
    raise IsleapError(message)


def read_json(path: Path, default=None):
    try:
        return json.loads(Path(path).read_text())
    except (OSError, ValueError):
        return copy.deepcopy(default)


def write_text_atomic(path: Path, text: str) -> None:
    path = Path(path)
    path.parent.mkdir(parents=True, exist_ok=True)
    fd, tmp = tempfile.mkstemp(dir=path.parent, prefix=f".{path.name}.")
    try:
        with os.fdopen(fd, "w") as handle:
            handle.write(text)
        os.chmod(tmp, 0o644)
        os.replace(tmp, path)
    except Exception:
        try:
            os.unlink(tmp)
        except OSError:
            pass
        raise


def write_json_atomic(path: Path, data) -> None:
    write_text_atomic(path, json.dumps(data, indent=4) + "\n")


def update_json_file(path: Path, default, mutator) -> None:
    data = read_json(path, default)
    if not isinstance(data, dict):
        data = copy.deepcopy(default)
    mutator(data)
    write_json_atomic(path, data)


# ── shell config.json ────────────────────────────────────────────────────────
def read_config() -> dict:
    data = read_json(CONFIG_PATH, {})
    return data if isinstance(data, dict) else {}


def config_get(*keys, default=None):
    node = read_config()
    for key in keys:
        if not isinstance(node, dict) or key not in node:
            return default
        node = node[key]
    return node


def config_update(mutator) -> None:
    update_json_file(CONFIG_PATH, {}, mutator)


def config_appearance(key: str, default=None):
    value = config_get("appearance", key, default=default)
    return default if value is None else value


def set_appearance(**values) -> None:
    def mutate(data):
        appearance = data.setdefault("appearance", {})
        if not isinstance(appearance, dict):
            appearance = {}
            data["appearance"] = appearance
        for key, value in values.items():
            if value is not None:
                appearance[key] = value

    config_update(mutate)


# ── CLI config cli.json ──────────────────────────────────────────────────────
def _deep_merge(base, override):
    if isinstance(base, dict) and isinstance(override, dict):
        merged = copy.deepcopy(base)
        for key, value in override.items():
            merged[key] = _deep_merge(base[key], value) if key in base else value
        return merged
    return override


def read_cli_config() -> dict:
    data = read_json(CLI_CONFIG_PATH, {})
    if not isinstance(data, dict):
        data = {}
    return _deep_merge(DEFAULT_CLI_CONFIG, data)


def update_cli_config(mutator) -> None:
    def mutate(data):
        merged = _deep_merge(DEFAULT_CLI_CONFIG, data)
        mutator(merged)
        data.clear()
        data.update(merged)

    update_json_file(CLI_CONFIG_PATH, {}, mutate)


# ── subprocess / IPC ─────────────────────────────────────────────────────────
def have(command: str) -> bool:
    return shutil.which(command) is not None


def require_command(command: str, package: str | None = None):
    if not have(command):
        hint = f" (package: {package})" if package else ""
        die(f"'{command}' is not installed{hint}")


def run_quiet(command, **kwargs) -> subprocess.CompletedProcess:
    return subprocess.run(command, capture_output=True, text=True, **kwargs)


IPC_ERROR_PREFIXES = (
    "Target not found.",
    "Function not found.",
    "Not ready to accept queries yet.",
    "Too few arguments",
    "Too many arguments",
    "Invalid argument",
)


def shell_instances() -> list:
    try:
        proc = run_quiet(["qs", "list", "-j"], timeout=4)
    except (OSError, subprocess.SubprocessError):
        return []
    out = (proc.stdout or "").strip()
    if not out.startswith("["):
        return []
    try:
        data = json.loads(out)
    except ValueError:
        return []
    return data if isinstance(data, list) else []


def shell_running() -> bool:
    return bool(shell_instances())


def require_shell() -> None:
    if not shell_running():
        die("the shell is not running (start it with: qs -n -d)")


def ipc_call(target: str, function: str | None = None, *args: str) -> str:
    command = ["qs", "ipc", "call", target]
    if function:
        command.append(function)
        command.extend(str(arg) for arg in args)
    try:
        proc = run_quiet(command, timeout=6)
    except FileNotFoundError:
        die("qs (quickshell) is not installed")
    except subprocess.SubprocessError as error:
        die(f"shell IPC failed: {error}")
    out = (proc.stdout or "") + (proc.stderr or "")
    out = out.strip()
    if proc.returncode != 0:
        die(f"shell IPC error: {out or 'unknown error'}")
    if out.startswith(IPC_ERROR_PREFIXES):
        die(f"shell IPC error: {out}")
    return out


def ipc_available() -> bool:
    if not shell_running():
        return False
    try:
        ipc_call("drawers", "list")
        return True
    except IsleapError:
        return False


# ── Hyprland ─────────────────────────────────────────────────────────────────
def hyprctl(*args: str) -> str:
    proc = run_quiet(["hyprctl", *args], timeout=6)
    return proc.stdout or ""


def hypr_json(*args: str):
    out = hyprctl("-j", *args)
    try:
        return json.loads(out)
    except ValueError:
        return None


def is_lua_hyprland() -> bool:
    status = hypr_json("status")
    return bool(isinstance(status, dict) and status.get("configProvider") == "lua")


def hypr_dispatch(dispatcher: str, *args: str) -> bool:
    """Run a Hyprland dispatcher; legacy names are mapped for Lua configs."""
    lua_map = {
        "togglespecialworkspace": lambda *a: (
            f'hl.dsp.workspace.toggle_special("{a[0]}")'
            if a
            else "hl.dsp.workspace.toggle_special()"
        ),
        "movetoworkspacesilent": lambda *a: (
            'hl.dsp.window.move({window = "address:'
            + a[0].split("address:")[-1]
            + '", workspace = "'
            + a[0].split(",")[0]
            + '", follow = false})'
        ),
        "exec": lambda *a: 'hl.dsp.exec_cmd("' + " ".join(a).replace("\\", "\\\\").replace('"', '\\"') + '")',
    }
    if is_lua_hyprland() and dispatcher in lua_map:
        message = f"dispatch {lua_map[dispatcher](*args)}"
    else:
        message = f"dispatch {dispatcher} {' '.join(str(arg) for arg in args)}".rstrip()
    proc = run_quiet(["hyprctl", *message.split(" ", 1)], timeout=6)
    return proc.returncode == 0 and "ok" in (proc.stdout or "").lower()


def hypr_dispatch_raw(lua_expr: str, legacy: str) -> bool:
    """Run a raw dispatcher expression on Lua configs or a legacy string."""
    target = lua_expr if is_lua_hyprland() else legacy
    proc = run_quiet(["hyprctl", "dispatch", target], timeout=6)
    return proc.returncode == 0 and "ok" in ((proc.stdout or "") + (proc.stderr or "")).lower()


# ── misc helpers ─────────────────────────────────────────────────────────────
def expand_tilde(path: str) -> Path:
    if path == "~":
        return HOME
    if path.startswith("~/"):
        return HOME / path[2:]
    return Path(path)


def notify(title: str, body: str = "", urgency: str = "normal", icon: str | None = None) -> None:
    if not have("notify-send"):
        return
    command = ["notify-send", "-a", "isleap", "-u", urgency]
    if icon:
        command += ["-i", icon]
    command += [title]
    if body:
        command.append(body)
    subprocess.Popen(command, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True)


def harness_notify_error(message: str) -> None:
    notify("isleap error", message, urgency="critical")


def in_list(needle: str, items) -> bool:
    return needle in items


def safe_int(value, default=0) -> int:
    try:
        return int(value)
    except (TypeError, ValueError):
        return default


def eprint(*args) -> None:
    print(*args, file=sys.stderr)
