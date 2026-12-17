"""Clipboard history picker (cliphist + dmenu picker)."""

from __future__ import annotations

import subprocess

from . import core, picker


def cmd_clipboard(args) -> None:
    core.require_command("cliphist", "cliphist")
    proc = core.run_quiet(["cliphist", "list"])
    lines = proc.stdout or ""
    if not lines.strip():
        core.die("clipboard history is empty")
    if args.delete:
        prompt, placeholder = "del >", "Delete from clipboard"
    else:
        prompt, placeholder = ">", "Type to search clipboard"
    chosen = picker.pick(lines, prompt, placeholder)
    if chosen is None:
        return
    if args.delete:
        subprocess.run(["cliphist", "delete"], input=chosen.encode())
        return
    core.require_command("wl-copy", "wl-clipboard")
    decoded = subprocess.run(["cliphist", "decode"], input=chosen.encode(), capture_output=True)
    if decoded.returncode != 0:
        core.die("could not decode clipboard entry")
    subprocess.run(["wl-copy"], input=decoded.stdout)
