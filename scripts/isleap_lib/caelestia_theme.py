"""Caelestia-parity theme targets: extra app templates and reload hooks."""

from __future__ import annotations

import colorsys
import re
import subprocess
from pathlib import Path

from . import core, theme

TEMPLATE_DIR = Path(__file__).resolve().parent / "caelestia_templates"
CONFIG_ROOT = core.CONFIG_DIR.parent
DATA_ROOT = core.DATA_DIR.parent

VAR_RE = re.compile(r"\{\{\s*\$([A-Za-z0-9_]+)\s*\}\}")


def _cfg() -> dict:
    value = core.read_cli_config().get("theme", {})
    return value if isinstance(value, dict) else {}


def _enabled(cfg: dict, key: str) -> bool:
    return bool(cfg.get(key, True))


def _template(name: str) -> str:
    return (TEMPLATE_DIR / name).read_text()


def gen_replace(colours: dict, text: str, hash_hash: bool = False) -> str:
    def replace(match: re.Match) -> str:
        name = match.group(1)
        value = colours.get(name)
        if value is None:
            return match.group(0)
        value = value.lstrip("#")
        return ("#" + value) if hash_hash else value

    return VAR_RE.sub(replace, text)


def gen_conf(colours: dict) -> str:
    return "".join(f"${name} = {value.lstrip('#')}\n" for name, value in colours.items())


def gen_lua(colours: dict) -> str:
    body = "".join(f'  {name} = "{value.lstrip("#")}",\n' for name, value in colours.items())
    return "return {\n" + body + "}"


def gen_scss(colours: dict) -> str:
    return "".join(f"${name}: #{value.lstrip('#')};\n" for name, value in colours.items())


def hex_to_ansi(colour: str, *indices: int) -> str:
    c = colour.lstrip("#")
    return f"\x1b]{';'.join(map(str, indices))};rgb:{c[0:2]}/{c[2:4]}/{c[4:6]}\x1b\\"


def gen_sequences(colours: dict) -> str:
    def get(name: str) -> str:
        return colours.get(name, "#000000").lstrip("#")

    out = [
        hex_to_ansi(get("onSurface"), 10),
        hex_to_ansi(get("surface"), 11),
        hex_to_ansi(get("secondary"), 12),
        hex_to_ansi(get("secondary"), 17),
    ]
    for index in range(16):
        out.append(hex_to_ansi(get(f"term{index}"), 4, index))
    out.append(hex_to_ansi(get("primary"), 4, 16))
    out.append(hex_to_ansi(get("secondary"), 4, 17))
    out.append(hex_to_ansi(get("tertiary"), 4, 18))
    return "".join(out)


def apply_terms(colours: dict) -> None:
    sequences = gen_sequences(colours)
    path = core.STATE_DIR / "sequences.txt"
    core.write_text_atomic(path, sequences)
    pts = Path("/dev/pts")
    if not pts.is_dir():
        return
    import os

    for entry in pts.iterdir():
        if not entry.name.isdigit():
            continue
        try:
            fd = os.open(str(entry), os.O_WRONLY | os.O_NONBLOCK | os.O_NOCTTY)
            try:
                os.write(fd, sequences.encode())
            finally:
                os.close(fd)
        except (PermissionError, OSError, BlockingIOError):
            continue


def apply_hypr(colours: dict) -> None:
    lua = core.is_lua_hyprland()
    ext = "lua" if lua else "conf"
    content = gen_lua(colours) if lua else gen_conf(colours)
    core.write_text_atomic(CONFIG_ROOT / f"hypr/scheme/current.{ext}", content)


def _discord_css(colours: dict) -> str:
    text = _template("discord.scss")
    text = re.sub(r'@use\s+"[^"]+"\s+as\s+\w+;\s*', "", text)
    text = re.sub(r'@use\s+"[^"]+";\s*', "", text)

    def parse(colour: str):
        c = colour.lstrip("#")
        return int(c[0:2], 16), int(c[2:4], 16), int(c[4:6], 16)

    def with_alpha(match: re.Match) -> str:
        name, alpha = match.group(1), float(match.group(2))
        r, g, b = parse(colours.get(name, "#000000"))
        return f"rgba({r}, {g}, {b}, {alpha})"

    def scaled(match: re.Match) -> str:
        name, pct = match.group(1), float(match.group(2))
        r, g, b = parse(colours.get(name, "#000000"))
        h, lightness, sat = colorsys.rgb_to_hls(r / 255, g / 255, b / 255)
        if pct >= 0:
            lightness = lightness + (1 - lightness) * (pct / 100)
        else:
            lightness = lightness * (1 + pct / 100)
        lightness = max(0.0, min(1.0, lightness))
        nr, ng, nb = colorsys.hls_to_rgb(h, lightness, sat)
        return f"#{round(nr * 255):02x}{round(ng * 255):02x}{round(nb * 255):02x}"

    text = re.sub(r"#\{\s*color\.change\(c\.\$([A-Za-z0-9_]+),\s*\$alpha:\s*([0-9.]+)\)\s*\}", with_alpha, text)
    text = re.sub(
        r"#\{\s*color\.scale\(c\.\$([A-Za-z0-9_]+),\s*\$lightness:\s*(-?[0-9.]+)%\)\s*\}",
        scaled,
        text,
    )
    text = re.sub(r"c\.\$([A-Za-z0-9_]+)", lambda m: "#" + colours.get(m.group(1), "000000").lstrip("#"), text)
    text = re.sub(r"#\{\s*(#[0-9a-fA-F]{3,8})\s*\}", r"\1", text)
    return text


def apply_discord(colours: dict) -> None:
    css = _discord_css(colours)
    for client in ("Equicord", "Vencord", "BetterDiscord", "equibop", "vesktop", "legcord"):
        core.write_text_atomic(CONFIG_ROOT / client / "themes/caelestia.theme.css", css)


def apply_pandora(colours: dict, mode: str) -> None:
    content = gen_replace(colours, _template("pandora.json"), hash_hash=True)
    content = content.replace("{{ $mode }}", mode)
    core.write_text_atomic(DATA_ROOT / "PandoraLauncher/themes/caelestia.json", content)


def apply_spicetify(colours: dict, mode: str) -> None:
    content = gen_replace(colours, _template(f"spicetify-{mode}.ini"))
    core.write_text_atomic(CONFIG_ROOT / "spicetify/Themes/caelestia/color.ini", content)


def apply_fuzzel(colours: dict) -> None:
    content = gen_replace(colours, _template("fuzzel.ini"))
    core.write_text_atomic(CONFIG_ROOT / "fuzzel/fuzzel.ini", content)


def _signal_app(signal_name: str, app: str) -> None:
    if core.have("killall"):
        cmd = ["killall", signal_name, app]
    elif core.have("pkill"):
        cmd = ["pkill", signal_name, "-x", app]
    else:
        return
    try:
        subprocess.run(cmd, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=5)
    except (OSError, subprocess.SubprocessError):
        pass


def apply_btop(colours: dict) -> None:
    content = gen_replace(colours, _template("btop.theme"), hash_hash=True)
    core.write_text_atomic(CONFIG_ROOT / "btop/themes/caelestia.theme", content)
    _signal_app("-USR2", "btop")


def apply_nvtop(colours: dict) -> None:
    content = gen_replace(colours, _template("nvtop.colors"), hash_hash=True)
    core.write_text_atomic(CONFIG_ROOT / "nvtop/nvtop.colors", content)


def apply_htop(colours: dict) -> None:
    content = gen_replace(colours, _template("htop.theme"), hash_hash=True)
    core.write_text_atomic(CONFIG_ROOT / "htop/htoprc", content)
    _signal_app("-USR2", "htop")


def _sync_papirus_colours(hex_colour: str) -> None:
    if not core.have("papirus-folders"):
        return
    value = hex_colour.lstrip("#")
    if len(value) != 6:
        return
    try:
        r, g, b = int(value[0:2], 16), int(value[2:4], 16), int(value[4:6], 16)
    except ValueError:
        return
    h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
    hue = h * 360
    if s < 0.18:
        colour = "black" if v < 0.33 else ("grey" if v < 0.66 else "white")
    elif v > 0.85 and s < 0.45:
        if hue < 20 or hue >= 340:
            colour = "pink"
        elif hue < 45:
            colour = "palebrown"
        elif hue < 70:
            colour = "paleorange"
        elif hue < 160:
            colour = "green"
        elif hue < 200:
            colour = "cyan"
        elif hue < 260:
            colour = "blue"
        else:
            colour = "violet"
    elif hue < 15 or hue >= 345:
        colour = "red"
    elif hue < 40:
        colour = "orange"
    elif hue < 70:
        colour = "yellow"
    elif hue < 160:
        colour = "green"
    elif hue < 200:
        colour = "cyan"
    elif hue < 255:
        colour = "blue"
    elif hue < 290:
        colour = "violet"
    else:
        colour = "pink"
    try:
        subprocess.Popen(
            ["sudo", "-n", "papirus-folders", "-C", colour, "-u"],
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
            start_new_session=True,
        )
    except OSError:
        pass


def apply_gtk(colours: dict, mode: str, cfg: dict) -> None:
    gtk_template = gen_replace(colours, _template("gtk.css"), hash_hash=True)
    thunar_template = gen_replace(colours, _template("thunar.css"), hash_hash=True)
    for version in ("gtk-3.0", "gtk-4.0"):
        core.write_text_atomic(CONFIG_ROOT / version / "gtk.css", gtk_template)
        core.write_text_atomic(CONFIG_ROOT / version / "thunar.css", thunar_template)
    if core.have("dconf"):
        subprocess.run(["dconf", "write", "/org/gnome/desktop/interface/gtk-theme", "'adw-gtk3-dark'"], stderr=subprocess.DEVNULL)
        subprocess.run(
            ["dconf", "write", "/org/gnome/desktop/interface/color-scheme", f"'prefer-{mode}'"], stderr=subprocess.DEVNULL
        )
        icon_theme = cfg.get(f"iconTheme{mode.capitalize()}") or cfg.get("iconTheme") or f"Papirus-{mode.capitalize()}"
        subprocess.run(
            ["dconf", "write", "/org/gnome/desktop/interface/icon-theme", f"'{icon_theme}'"], stderr=subprocess.DEVNULL
        )
    _sync_papirus_colours(colours.get("primary", ""))


def apply_qt(colours: dict, mode: str, cfg: dict) -> None:
    icon_theme = cfg.get(f"iconTheme{mode.capitalize()}") or cfg.get("iconTheme")
    rendered = gen_replace(colours, _template(f"qt{mode}.colors"), hash_hash=True)
    core.write_text_atomic(CONFIG_ROOT / "qtengine/caelestia.colors", rendered)
    config = _template("qtengine.json").replace("{{ $mode }}", mode.capitalize())
    if icon_theme:
        config = config.replace(f'"iconTheme": "Papirus-{mode.capitalize()}"', f'"iconTheme": "{icon_theme}"')
    core.write_text_atomic(CONFIG_ROOT / "qtengine/config.json", config)


def apply_warp(colours: dict, mode: str) -> None:
    warp_mode = "darker" if mode == "dark" else "lighter"
    content = gen_replace(colours, _template("warp.yaml"), hash_hash=True)
    content = content.replace("{{ $warp_mode }}", warp_mode)
    core.write_text_atomic(DATA_ROOT / "warp-terminal/themes/caelestia.yaml", content)


def apply_chromium(colours: dict) -> None:
    import json as json_mod

    theme_color = "#" + colours.get("surface", "000000").lstrip("#")
    browsers = [
        ("chromium", Path("/etc/chromium/policies/managed")),
        ("brave", Path("/etc/brave/policies/managed")),
        ("google-chrome-stable", Path("/etc/opt/chrome/policies/managed")),
    ]
    for command, policy_dir in browsers:
        if not core.have(command):
            continue
        if not policy_dir.is_dir():
            subprocess.run(["sudo", "-n", "mkdir", "-p", str(policy_dir)], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        if not policy_dir.is_dir():
            continue
        payload = json_mod.dumps({"BrowserThemeColor": theme_color, "BrowserColorScheme": "device"})
        subprocess.run(
            ["sudo", "-n", "tee", str(policy_dir / "caelestia.json")],
            input=payload,
            text=True,
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
        )
        try:
            subprocess.run([command, "--refresh-platform-policy", "--no-startup-window"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=10)
        except (OSError, subprocess.SubprocessError):
            pass


def apply_zed(colours: dict, mode: str) -> None:
    path = CONFIG_ROOT / "zed/themes/caelestia.json"
    if path.is_symlink():
        path.unlink()
    content = theme.render_user_template(_template("zed.json"), colours, mode)
    core.write_text_atomic(path, content)


def apply_cava(colours: dict) -> None:
    content = gen_replace(colours, _template("cava.conf"), hash_hash=True)
    core.write_text_atomic(CONFIG_ROOT / "cava/config", content)
    _signal_app("-USR2", "cava")


def apply_all(colours: dict, mode: str) -> None:
    cfg = _cfg()

    def attempt(func, *args) -> None:
        try:
            func(*args)
        except Exception:
            # One unavailable target must not break the theme for the others.
            pass

    if _enabled(cfg, "enableTerm"):
        attempt(apply_terms, colours)
    if _enabled(cfg, "enableHypr"):
        attempt(apply_hypr, colours)
    if _enabled(cfg, "enableDiscord"):
        attempt(apply_discord, colours)
    if _enabled(cfg, "enableSpicetify"):
        attempt(apply_spicetify, colours, mode)
    if _enabled(cfg, "enablePandora"):
        attempt(apply_pandora, colours, mode)
    if _enabled(cfg, "enableFuzzel"):
        attempt(apply_fuzzel, colours)
    if _enabled(cfg, "enableBtop"):
        attempt(apply_btop, colours)
    if _enabled(cfg, "enableNvtop"):
        attempt(apply_nvtop, colours)
    if _enabled(cfg, "enableHtop"):
        attempt(apply_htop, colours)
    if _enabled(cfg, "enableGtk"):
        attempt(apply_gtk, colours, mode, cfg)
    if _enabled(cfg, "enableQt"):
        attempt(apply_qt, colours, mode, cfg)
    if _enabled(cfg, "enableWarp"):
        attempt(apply_warp, colours, mode)
    if _enabled(cfg, "enableChromium"):
        attempt(apply_chromium, colours)
    if _enabled(cfg, "enableZed"):
        attempt(apply_zed, colours, mode)
    if _enabled(cfg, "enableCava"):
        attempt(apply_cava, colours)
