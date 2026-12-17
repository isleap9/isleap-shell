"""dmenu-style picker detection used by clipboard and emoji."""

from __future__ import annotations

import subprocess

from . import core


def picker_command(prompt: str, placeholder: str):
    if core.have("fuzzel"):
        return ["fuzzel", "--dmenu", f"--prompt={prompt} ", f"--placeholder={placeholder}"]
    if core.have("wofi"):
        return ["wofi", "--dmenu", "--prompt", prompt]
    if core.have("rofi"):
        return ["rofi", "-dmenu", "-p", prompt]
    if core.have("bemenu"):
        return ["bemenu", "--prompt", prompt]
    core.die("no dmenu picker found (install fuzzel: package 'fuzzel')")


def pick(lines: str, prompt: str, placeholder: str) -> str | None:
    command = picker_command(prompt, placeholder)
    try:
        proc = subprocess.run(command, input=lines, capture_output=True, text=True)
    except FileNotFoundError:
        core.die(f"picker not found: {command[0]}")
    if proc.returncode != 0:
        return None
    chosen = proc.stdout
    return chosen if chosen.strip() else None
