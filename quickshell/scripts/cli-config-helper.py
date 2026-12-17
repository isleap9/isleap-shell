#!/usr/bin/env python3
"""Safe updates for ~/.config/isleap-shell/cli.json from the settings window.

Only the keys exposed by the CLI settings page are changed; other entries such
as workspace toggles and resizer rules are preserved. Writes are atomic so the
CLI never reads a partially written file.
"""

from __future__ import annotations

import json
import os
import shlex
import sys
import tempfile
from pathlib import Path

HOME = Path(os.environ.get("HOME") or str(Path.home()))
CONFIG_DIR = Path(os.environ.get("XDG_CONFIG_HOME", HOME / ".config")) / "isleap-shell"
CONFIG_PATH = CONFIG_DIR / "cli.json"


def load() -> dict:
    try:
        data = json.loads(CONFIG_PATH.read_text())
    except (OSError, ValueError):
        return {}
    return data if isinstance(data, dict) else {}


def save(data: dict) -> None:
    CONFIG_DIR.mkdir(parents=True, exist_ok=True)
    fd, tmp = tempfile.mkstemp(prefix=".cli.json.", dir=str(CONFIG_DIR))
    try:
        with os.fdopen(fd, "w") as handle:
            json.dump(data, handle, indent=2)
            handle.write("\n")
        os.chmod(tmp, 0o644)
        os.replace(tmp, CONFIG_PATH)
    finally:
        if os.path.exists(tmp):
            os.unlink(tmp)


def set_value(data: dict, section: str, key: str, value) -> None:
    if value in ("", [], None):
        node = data.get(section)
        if isinstance(node, dict):
            node.pop(key, None)
            if not node:
                data.pop(section, None)
        return
    node = data.get(section)
    if not isinstance(node, dict):
        node = {}
        data[section] = node
    node[key] = value


def main(argv: list[str]) -> int:
    if not argv:
        print("usage: cli-config-helper.py set-post-hook theme|wallpaper VALUE", file=sys.stderr)
        print("       cli-config-helper.py set-record-args ARGS", file=sys.stderr)
        print("       cli-config-helper.py reset", file=sys.stderr)
        return 2

    op = argv[0]
    data = load()
    if op == "set-post-hook":
        if len(argv) != 3 or argv[1] not in ("theme", "wallpaper"):
            print("usage: cli-config-helper.py set-post-hook theme|wallpaper VALUE", file=sys.stderr)
            return 2
        set_value(data, argv[1], "postHook", argv[2].strip())
    elif op == "set-record-args":
        if len(argv) != 2:
            print("usage: cli-config-helper.py set-record-args ARGS", file=sys.stderr)
            return 2
        try:
            args = shlex.split(argv[1])
        except ValueError as error:
            print(f"invalid arguments: {error}", file=sys.stderr)
            return 2
        set_value(data, "record", "extraArgs", args)
    elif op == "reset":
        if len(argv) != 1:
            print("usage: cli-config-helper.py reset", file=sys.stderr)
            return 2
        set_value(data, "theme", "postHook", "")
        set_value(data, "wallpaper", "postHook", "")
        set_value(data, "record", "extraArgs", [])
    else:
        print(f"unknown operation: {op}", file=sys.stderr)
        return 2

    save(data)
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv[1:]))
