"""Template rendering and theme application for the CLI scheme engine."""

from __future__ import annotations

import fcntl
import json
import os
import re
import subprocess
from pathlib import Path

from . import core

# Repo templates keep their Matugen placeholder syntax so existing files work
# unchanged. (key, input, output, Config.theming.apply key, hook app, default)
TEMPLATES = [
    ("quickshell", "matugen/templates/colors.json", core.STATE_DIR / "colors.json", "quickshell", None, True),
    ("kitty", "matugen/templates/kitty.conf", core.HOME / ".config/kitty/themes/isleap.conf", "kitty", "kitty", True),
    ("starship", "matugen/templates/starship.toml", core.CONFIG_DIR / "themes/starship.toml", "starship", "starship", True),
    ("btop", "matugen/templates/btop.theme", core.HOME / ".config/btop/themes/isleap.theme", "btop", "btop", False),
    ("gtk3", "matugen/templates/gtk.css", core.HOME / ".config/gtk-3.0/isleap.css", "gtkqt", None, True),
    ("gtk4", "matugen/templates/gtk.css", core.HOME / ".config/gtk-4.0/isleap.css", "gtkqt", "gtk", True),
    ("kde", "matugen/templates/kde.colors", core.HOME / ".local/share/color-schemes/Isleap.colors", "gtkqt", "kde", True),
    ("hypr", "matugen/templates/hypr-colors.lua", core.HOME / ".config/hypr/modules/themes/isleap.lua", "hyprland", "hypr", True),
]

THEMING_DEFAULTS = {
    "quickshell": True,
    "hyprland": True,
    "kitty": True,
    "starship": True,
    "gtkqt": True,
    "btop": False,
}

TEMPLATE_RE = re.compile(r"\{\{\s*colors\.([a-zA-Z0-9_]+)\.default\.([a-zA-Z0-9_]+)\s*\}\}")
USER_RE = re.compile(r"\{\{\s*([a-zA-Z0-9_]+(?:\.[a-zA-Z0-9_]+)?)\s*\}\}")


def camel_to_snake(name: str) -> str:
    return re.sub(r"(?<!^)(?=[A-Z])", "_", name).lower()


def snake_to_camel(name: str) -> str:
    head, *rest = name.split("_")
    return head + "".join(part[:1].upper() + part[1:] for part in rest)


def format_colour(hex6: str, style: str) -> str:
    value = hex6.lstrip("#").lower()
    if len(value) == 3:
        value = "".join(ch * 2 for ch in value)
    r, g, b = int(value[0:2], 16), int(value[2:4], 16), int(value[4:6], 16)
    if style in ("hex",):
        return "#" + value
    if style in ("hex_stripped", "hexstripped"):
        return value
    if style == "hexalpha":
        return "#" + value + "ff"
    if style == "rgb":
        return f"{r},{g},{b}"
    if style == "rgb_spaced":
        return f"{r}, {g}, {b}"
    if style == "rgba":
        return f"rgba({r},{g},{b},1)"
    if style == "rgbalpha":
        return f"rgba({r},{g},{b},255)"
    if style == "hsl":
        return Colour(value).hsl
    if style in ("red", "green", "blue", "hue", "saturation", "lightness"):
        return str(getattr(Colour(value), style))
    return "#" + value


class Colour:
    """Caelestia-compatible colour formatter for user templates."""

    def __init__(self, hex_value: str):
        value = hex_value.lstrip("#").lower()
        if len(value) == 3:
            value = "".join(ch * 2 for ch in value)
        if len(value) == 6:
            value += "ff"
        value = value.ljust(8, "f")
        self._hex_vals = tuple(value[i : i + 2] for i in range(0, 8, 2))
        self._rgb = tuple(int(part, 16) for part in self._hex_vals)
        hue, sat, light = self._to_hsl(self._rgb[:3])
        self._hsl = (hue, sat, light)

    @property
    def hex(self) -> str:
        return "".join(self._hex_vals[:-1])

    @property
    def hexalpha(self) -> str:
        return "".join(self._hex_vals)

    @property
    def rgb(self) -> str:
        r, g, b = self._rgb[:3]
        return f"rgb({r},{g},{b})"

    @property
    def rgbalpha(self) -> str:
        r, g, b, a = self._rgb
        return f"rgba({r},{g},{b},{a})"

    @property
    def red(self) -> int:
        return self._rgb[0]

    @property
    def green(self) -> int:
        return self._rgb[1]

    @property
    def blue(self) -> int:
        return self._rgb[2]

    @property
    def hsl(self) -> str:
        return f"hsl({self._hsl[0]},{self._hsl[1]}%,{self._hsl[2]}%)"

    @property
    def hue(self) -> int:
        return self._hsl[0]

    @property
    def saturation(self) -> int:
        return self._hsl[1]

    @property
    def lightness(self) -> int:
        return self._hsl[2]

    @staticmethod
    def _to_hsl(rgb):
        r, g, b = (channel / 255 for channel in rgb)
        cmax, cmin = max(r, g, b), min(r, g, b)
        delta = cmax - cmin
        lightness = (cmax + cmin) / 2
        saturation = 0 if delta == 0 else delta / (1 - abs(2 * lightness - 1)) if lightness not in (0, 1) else 0
        if delta == 0:
            hue = 0.0
        elif cmax == r:
            hue = 60 * (((g - b) / delta) % 6)
        elif cmax == g:
            hue = 60 * (((b - r) / delta) + 2)
        else:
            hue = 60 * (((r - g) / delta) + 4)
        return round(hue), round(saturation * 100), round(lightness * 100)


def _snake_lookup(colours: dict) -> dict:
    snake = {}
    for key, value in colours.items():
        snake[camel_to_snake(key)] = value
        snake.setdefault(key, value)
    # Matugen templates often use snake-case names that map to camelCase roles.
    for key, value in list(colours.items()):
        snake.setdefault(camel_to_snake(key), value)
    return snake


def render_repo_template(text: str, colours: dict) -> str:
    snake = _snake_lookup(colours)

    def replace(match: re.Match) -> str:
        role, style = match.group(1), match.group(2)
        value = snake.get(role)
        if value is None:
            value = snake.get(role.replace("_", "").lower())
        if value is None:
            return match.group(0)
        return format_colour(value, style)

    return TEMPLATE_RE.sub(replace, text)


def render_user_template(text: str, colours: dict, mode: str) -> str:
    def replace(match: re.Match) -> str:
        expr = match.group(1)
        if expr == "mode":
            return mode
        if "." not in expr:
            return match.group(0)
        role, fmt = expr.split(".", 1)
        if fmt == "hex" and role == "mode":
            return mode
        value = colours.get(role)
        if value is None:
            lowered = {k.lower(): v for k, v in colours.items()}
            value = lowered.get(role.lower())
        if value is None:
            return match.group(0)
        colour = Colour(value)
        prop = getattr(colour, fmt, None)
        if prop is None:
            return match.group(0)
        return str(prop)

    return USER_RE.sub(replace, text)


def _theming_apply() -> dict:
    apply = core.config_get("theming", "apply", default={})
    if not isinstance(apply, dict):
        apply = {}
    merged = dict(THEMING_DEFAULTS)
    merged.update({key: bool(value) for key, value in apply.items()})
    return merged


def run_hook(app: str) -> None:
    if not core.THEME_HOOK.exists():
        return
    try:
        subprocess.run(["bash", str(core.THEME_HOOK), app], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=20)
    except (OSError, subprocess.SubprocessError):
        pass


def apply_colours(colours: dict, scheme_name: str, flavour: str, mode: str, variant: str) -> None:
    """Render every enabled template and user template, then reload apps."""
    lock_path = core.STATE_DIR / "theme.lock"
    lock_path.parent.mkdir(parents=True, exist_ok=True)
    lock_file = open(lock_path, "w")
    try:
        try:
            fcntl.flock(lock_file.fileno(), fcntl.LOCK_EX | fcntl.LOCK_NB)
        except BlockingIOError:
            return

        apply = _theming_apply()
        hooks = []
        for key, rel_input, output, apply_key, hook, default in TEMPLATES:
            enabled = apply.get(apply_key, default)
            if not enabled:
                continue
            input_path = core.REPO_ROOT / rel_input
            if not input_path.exists():
                continue
            rendered = render_repo_template(input_path.read_text(), colours)
            core.write_text_atomic(output, rendered)
            if hook and hook not in hooks:
                hooks.append(hook)

        # User templates use Caelestia's {{ role.format }} syntax.
        if core.USER_TEMPLATES_DIR.is_dir():
            core.THEME_OUT_DIR.mkdir(parents=True, exist_ok=True)
            for template in sorted(core.USER_TEMPLATES_DIR.iterdir()):
                if not template.is_file():
                    continue
                try:
                    content = render_user_template(template.read_text(), colours, mode)
                    core.write_text_atomic(core.THEME_OUT_DIR / template.name, content)
                except OSError:
                    continue

        for hook in hooks:
            run_hook(hook)

        # Caelestia-parity targets (terminals, Discord, Spicetify, fuzzel,
        # htop/nvtop, GTK/Qt, Warp, Chromium, Zed, Cava, ...).
        from . import caelestia_theme

        caelestia_theme.apply_all(colours, mode)

        post_hook = core.read_cli_config().get("theme", {}).get("postHook") or ""
        if post_hook:
            env = dict(os.environ)
            env.update(
                {
                    "SCHEME_NAME": scheme_name,
                    "SCHEME_FLAVOUR": flavour,
                    "SCHEME_MODE": mode,
                    "SCHEME_VARIANT": variant,
                    "SCHEME_COLOURS": json.dumps(colours),
                }
            )
            try:
                subprocess.run(post_hook, shell=True, env=env, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=30)
            except (OSError, subprocess.SubprocessError):
                pass
    finally:
        try:
            fcntl.flock(lock_file.fileno(), fcntl.LOCK_UN)
        except OSError:
            pass
        lock_file.close()
