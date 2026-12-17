"""Image helpers: thumbnails, smart scheme selection and sizes."""

from __future__ import annotations

import hashlib
import colorsys
from pathlib import Path

from . import core

try:
    from PIL import Image
except ImportError:  # pragma: no cover - Pillow is a documented dependency
    Image = None


def is_image(path: Path) -> bool:
    return path.is_file() and path.suffix.lower() in core.IMAGE_EXTENSIONS


def image_size(path: Path):
    if Image is not None:
        try:
            with Image.open(path) as img:
                return img.size
        except OSError:
            return None
    if core.have("identify"):
        proc = core.run_quiet(["identify", "-format", "%w %h", str(path) + "[0]"])
        parts = (proc.stdout or "").split()
        if len(parts) == 2 and all(p.isdigit() for p in parts):
            return int(parts[0]), int(parts[1])
    return None


def cache_dir_for(path: Path) -> Path:
    digest = hashlib.sha1(str(path).encode()).hexdigest()[:16]
    return core.STATE_DIR / "wallpapers" / digest


def thumbnail(path: Path) -> Path:
    """Return a cached 128px JPEG thumbnail for an image."""
    cache = cache_dir_for(path)
    thumb = cache / "thumbnail.jpg"
    if thumb.exists() and thumb.stat().st_mtime >= path.stat().st_mtime:
        return thumb
    if Image is None:
        core.require_command("magick", "imagemagick")
        cache.mkdir(parents=True, exist_ok=True)
        proc = core.run_quiet(["magick", str(path) + "[0]", "-thumbnail", "128x128", str(thumb)])
        if proc.returncode != 0:
            core.die(f"could not create thumbnail for {path}")
        return thumb
    try:
        cache.mkdir(parents=True, exist_ok=True)
        with Image.open(path) as img:
            img = img.convert("RGB")
            img.thumbnail((128, 128), Image.Resampling.LANCZOS)
            img.save(thumb, "JPEG")
    except OSError as error:
        core.die(f"could not read image {path}: {error}")
    return thumb


def _perceptual_lightness(path: Path) -> float:
    """CIELAB L* (0-100) of the image average, used for light/dark smart mode."""
    if Image is None:
        return 0.0
    try:
        with Image.open(path) as img:
            pixel = img.convert("RGB").resize((1, 1), Image.Resampling.BOX).getpixel((0, 0))
    except OSError:
        return 0.0
    r, g, b = (channel / 255.0 for channel in pixel)

    def linear(channel: float) -> float:
        return channel / 12.92 if channel <= 0.04045 else ((channel + 0.055) / 1.055) ** 2.4

    luminance = 0.2126 * linear(r) + 0.7152 * linear(g) + 0.0722 * linear(b)
    if luminance > 0.008856:
        return 116 * (luminance ** (1 / 3)) - 16
    return 903.3 * luminance


def _average_saturation(path: Path) -> float:
    if Image is None:
        return 0.3
    try:
        with Image.open(path) as img:
            small = img.convert("RGB").resize((64, 64), Image.Resampling.BILINEAR)
            pixels = list(small.getdata())
    except OSError:
        return 0.3
    if not pixels:
        return 0.3
    total = 0.0
    for r, g, b in pixels:
        _, _, saturation = colorsys.rgb_to_hsv(r / 255.0, g / 255.0, b / 255.0)
        total += saturation
    return total / len(pixels)


def smart_opts(path: Path) -> dict:
    """Pick mode and variant from the wallpaper, like Caelestia's smart mode."""
    lightness = _perceptual_lightness(path)
    saturation = _average_saturation(path)
    mode = "light" if lightness > 60 else "dark"
    if saturation < 0.08:
        variant = "monochrome"
    elif saturation < 0.17:
        variant = "neutral"
    elif saturation >= 0.55:
        variant = "vibrant"
    else:
        variant = "tonalspot"
    return {"mode": mode, "variant": variant}
