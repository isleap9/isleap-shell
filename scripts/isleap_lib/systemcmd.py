"""Simple install/update wrappers for this repository."""

from __future__ import annotations

import subprocess

from . import core

INSTALL_SCRIPT = core.REPO_ROOT / "install.sh"


def cmd_install(_args) -> None:
    if not INSTALL_SCRIPT.exists():
        core.die(f"install script not found: {INSTALL_SCRIPT}")
    proc = subprocess.run(["bash", str(INSTALL_SCRIPT)])
    raise SystemExit(proc.returncode)


def cmd_update(_args) -> None:
    core.require_command("git")
    proc = subprocess.run(["git", "-C", str(core.REPO_ROOT), "pull", "--ff-only"])
    if proc.returncode != 0:
        core.die("git pull --ff-only failed")
    cmd_install(_args)
