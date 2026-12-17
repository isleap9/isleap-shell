"""Wallpaper management: selection, caching, smart mode and post hooks."""

from __future__ import annotations

import json
import os
import random
import subprocess
from pathlib import Path

from . import core, imaging, scheme as scheme_mod

WALLPAPER_PATH_FILE = core.STATE_DIR / "wallpaper.path"
WALLPAPER_LINK = core.STATE_DIR / "wallpaper"
WALLPAPER_THUMB = core.STATE_DIR / "wallpaper-thumbnail"


def get_wallpaper() -> str | None:
    configured = core.config_appearance("wallpaper", "") or ""
    if configured:
        return configured
    if WALLPAPER_PATH_FILE.exists():
        value = WALLPAPER_PATH_FILE.read_text().strip()
        if value:
            return value
    return None


def _ensure_state_links(wall: Path, thumb: Path) -> None:
    core.STATE_DIR.mkdir(parents=True, exist_ok=True)
    WALLPAPER_PATH_FILE.write_text(str(wall) + "\n")
    for link, target in ((WALLPAPER_LINK, wall), (WALLPAPER_THUMB, thumb)):
        try:
            if link.is_symlink() or link.exists():
                link.unlink()
            link.symlink_to(target)
        except OSError:
            pass


def apply_with_awww(path: Path) -> None:
    if not core.have("awww"):
        return
    if core.run_quiet(["awww", "query"]).returncode != 0:
        if core.have("setsid"):
            subprocess.Popen(["setsid", "-f", "awww-daemon"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, stdin=subprocess.DEVNULL)
        else:
            subprocess.Popen(["awww-daemon"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, stdin=subprocess.DEVNULL)
        import time

        for _ in range(10):
            if core.run_quiet(["awww", "query"]).returncode == 0:
                break
            time.sleep(0.2)
    core.run_quiet(["awww", "img", str(path)])


def _run_post_hook(scheme, wall: Path, thumb: Path) -> None:
    post_hook = core.read_cli_config().get("wallpaper", {}).get("postHook") or ""
    if not post_hook:
        return
    env = dict(os.environ)
    env.update(
        {
            "WALLPAPER_PATH": str(wall),
            "SCHEME_NAME": scheme.name,
            "SCHEME_FLAVOUR": scheme.flavour,
            "SCHEME_MODE": scheme.mode,
            "SCHEME_VARIANT": scheme.variant,
            "SCHEME_COLOURS": json.dumps(scheme.colours),
            "THUMBNAIL_PATH": str(thumb),
        }
    )
    try:
        subprocess.run(post_hook, shell=True, env=env, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=30)
    except (OSError, subprocess.SubprocessError):
        pass


def set_wallpaper(raw_path: str, no_smart: bool = False) -> Path:
    path = core.expand_tilde(str(raw_path)).resolve()
    if not imaging.is_valid_wallpaper(path):
        core.die(f'"{path}" is not a valid image or video')
    thumb = imaging.thumbnail(path)
    _ensure_state_links(path, thumb)

    # Keep the shell config in sync: Wallpaper.qml watches this and applies awww
    # (or shows the video/animated background window for videos/GIFs).
    core.set_appearance(wallpaper=str(path))
    if not core.shell_running() and not imaging.is_animated(path):
        apply_with_awww(path)

    scheme = scheme_mod.load_scheme()
    if scheme.name == "dynamic" and not no_smart:
        opts = imaging.smart_opts(thumb)
        scheme.mode = opts["mode"]
        scheme.variant = opts["variant"]
        core.set_appearance(mode=scheme.mode, schemeType=core.VARIANT_TO_MATUGEN.get(scheme.variant, "scheme-tonal-spot"))
    scheme.update_colours(save=True)
    if scheme.name == "dynamic":
        scheme.sync_config()
    from . import theme

    theme.apply_colours(scheme.colours, scheme.name, scheme.flavour, scheme.mode, scheme.variant)
    _run_post_hook(scheme, path, thumb)
    return path


def _candidate_images(directory: Path) -> list[Path]:
    if not directory.is_dir():
        return []
    extensions = core.IMAGE_EXTENSIONS + core.VIDEO_EXTENSIONS
    images = [
        entry
        for entry in directory.rglob("*")
        if entry.is_file() and entry.suffix.lower() in extensions
    ]
    return sorted(images)


def _monitor_filter_size():
    monitors = core.hypr_json("monitors")
    if not isinstance(monitors, list) or not monitors:
        return None
    widths = [m.get("width") for m in monitors if isinstance(m.get("width"), (int, float))]
    heights = [m.get("height") for m in monitors if isinstance(m.get("height"), (int, float))]
    if not widths or not heights:
        return None
    return min(widths), min(heights)


def random_wallpaper(directory: str | None = None, no_filter: bool = False, threshold: float = 0.8, no_smart: bool = False) -> Path:
    if directory:
        folder = core.expand_tilde(directory)
    else:
        configured = core.config_appearance("wallpaperDir", "") or ""
        folder = core.expand_tilde(configured) if configured else core.HOME / "Pictures/Wallpapers"
    walls = _candidate_images(folder)
    if not walls:
        core.die("No valid wallpapers found")
    if not no_filter:
        limits = _monitor_filter_size()
        if limits:
            min_w, min_h = limits
            filtered = []
            for wall in walls:
                size = imaging.image_size(wall)
                if size and size[0] >= min_w * threshold and size[1] >= min_h * threshold:
                    filtered.append(wall)
            walls = filtered
        if not walls:
            core.die("No valid wallpapers found")
    current = get_wallpaper()
    if current:
        try:
            walls = [w for w in walls if str(w) != str(Path(current).resolve())]
        except OSError:
            pass
        if not walls:
            core.die("Only valid wallpaper is current")
    return set_wallpaper(str(random.choice(walls)), no_smart=no_smart)


def list_wallpapers(directory: str | None = None) -> list[str]:
    if directory:
        folder = core.expand_tilde(directory)
    else:
        configured = core.config_appearance("wallpaperDir", "") or ""
        folder = core.expand_tilde(configured) if configured else core.HOME / "Pictures/Wallpapers"
    return [str(path) for path in _candidate_images(folder)]


def colours_for_wallpaper(raw_path: str | None, no_smart: bool = False) -> dict:
    path_value = raw_path or get_wallpaper()
    if not path_value:
        core.die("No wallpaper set")
    path = Path(path_value)
    if not imaging.is_valid_wallpaper(path):
        core.die(f"wallpaper not found: {path}")
    scheme = scheme_mod.load_scheme()
    thumb = imaging.thumbnail(path)
    mode = scheme.mode
    variant = scheme.variant
    if not no_smart:
        opts = imaging.smart_opts(thumb)
        mode, variant = opts["mode"], opts["variant"]
    contrast = scheme._contrast()
    colours = scheme_mod.generate_dynamic(thumb, mode, variant, contrast)
    return {
        "name": "dynamic",
        "flavour": scheme.flavour,
        "mode": mode,
        "variant": variant,
        "colours": colours,
    }


def cmd_wallpaper(args) -> None:
    if args.print is not None:
        target = args.print or get_wallpaper()
        if not target:
            core.die("No wallpaper set")
        print(json.dumps(colours_for_wallpaper(target, args.no_smart)))
    elif args.file:
        print(set_wallpaper(args.file, args.no_smart))
    elif args.random is not None:
        print(random_wallpaper(args.random or None, args.no_filter, args.threshold, args.no_smart))
    else:
        print(get_wallpaper() or "No wallpaper set")
