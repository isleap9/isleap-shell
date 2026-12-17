"""Image helpers: thumbnails, smart scheme selection and sizes."""

from __future__ import annotations

import hashlib
from pathlib import Path

from . import core

try:
    from PIL import Image
except ImportError:  # pragma: no cover - Pillow is a documented dependency
    Image = None


def is_image(path: Path) -> bool:
    return path.is_file() and path.suffix.lower() in core.IMAGE_EXTENSIONS


def is_video(path: Path) -> bool:
    return path.is_file() and path.suffix.lower() in core.VIDEO_EXTENSIONS


def is_valid_wallpaper(path: Path) -> bool:
    return is_image(path) or is_video(path)


def is_animated(path: Path) -> bool:
    suffix = str(path).lower()
    return suffix.endswith(tuple(core.VIDEO_EXTENSIONS)) or suffix.endswith(".gif")


def image_size(path: Path):
    source = path
    if is_video(path):
        source = _first_frame(path)
    if Image is not None:
        try:
            with Image.open(source) as img:
                return img.size
        except OSError:
            return None
    if core.have("identify"):
        proc = core.run_quiet(["identify", "-format", "%w %h", str(source) + "[0]"])
        parts = (proc.stdout or "").split()
        if len(parts) == 2 and all(p.isdigit() for p in parts):
            return int(parts[0]), int(parts[1])
    return None


def cache_dir_for(path: Path) -> Path:
    digest = hashlib.sha1(str(path).encode()).hexdigest()[:16]
    return core.STATE_DIR / "wallpapers" / digest


def _first_frame(path: Path) -> Path:
    """Extract and cache the first frame of a video with ffmpeg."""
    core.require_command("ffmpeg", "ffmpeg")
    cache = cache_dir_for(path)
    frame = cache / "first_frame.png"
    if frame.exists() and frame.stat().st_mtime >= path.stat().st_mtime:
        return frame
    cache.mkdir(parents=True, exist_ok=True)
    proc = core.run_quiet(
        ["ffmpeg", "-y", "-loglevel", "error", "-i", str(path), "-frames:v", "1", str(frame)],
        timeout=30,
    )
    if proc.returncode != 0 or not frame.exists():
        core.die(f"could not extract a frame from {path}: {(proc.stderr or '').strip()}")
    return frame


def thumbnail(path: Path) -> Path:
    """Return a cached 128px JPEG thumbnail for an image, GIF or video."""
    source = _first_frame(path) if is_video(path) else path
    cache = cache_dir_for(path)
    thumb = cache / "thumbnail.jpg"
    if thumb.exists() and thumb.stat().st_mtime >= source.stat().st_mtime:
        return thumb
    if Image is None:
        core.require_command("magick", "imagemagick")
        cache.mkdir(parents=True, exist_ok=True)
        proc = core.run_quiet(["magick", str(source) + "[0]", "-thumbnail", "128x128", str(thumb)])
        if proc.returncode != 0:
            core.die(f"could not create thumbnail for {path}")
        return thumb
    try:
        cache.mkdir(parents=True, exist_ok=True)
        with Image.open(source) as img:
            img = img.convert("RGB")
            img.thumbnail((128, 128), Image.Resampling.LANCZOS)
            img.save(thumb, "JPEG")
    except OSError as error:
        core.die(f"could not read image {path}: {error}")
    return thumb


def _perceptual_lightness(path: Path) -> float:
    """CIELAB L* tone (0-100) used by Caelestia's smart light/dark choice."""
    if Image is None:
        return 0.0
    try:
        with Image.open(path) as img:
            pixel = img.convert("RGB").resize((1, 1), Image.Resampling.LANCZOS).getpixel((0, 0))
    except OSError:
        return 0.0
    r, g, b = (channel / 255.0 for channel in pixel)

    def linear(channel: float) -> float:
        return channel / 12.92 if channel <= 0.04045 else ((channel + 0.055) / 1.055) ** 2.4

    luminance = 0.2126 * linear(r) + 0.7152 * linear(g) + 0.0722 * linear(b)
    if luminance > 0.008856:
        return 116 * (luminance ** (1 / 3)) - 16
    return 903.3 * luminance


def _colourfulness(path: Path) -> float:
    """Hasler-Süsstrunk colourfulness metric, matching Caelestia's picker."""
    if Image is None:
        return 20.0
    try:
        with Image.open(path) as img:
            rgb = img.convert("RGB")
            rgb.thumbnail((128, 128), Image.Resampling.LANCZOS)
            pixels = list(rgb.getdata())
    except OSError:
        return 20.0
    if not pixels:
        return 20.0
    rg_diffs = []
    yb_diffs = []
    for r, g, b in pixels:
        rg_diffs.append(abs(r - g))
        yb_diffs.append(abs(0.5 * (r + g) - b))
    count = len(pixels)
    mean_rg = sum(rg_diffs) / count
    mean_yb = sum(yb_diffs) / count
    std_rg = (sum((x - mean_rg) ** 2 for x in rg_diffs) / count) ** 0.5
    std_yb = (sum((x - mean_yb) ** 2 for x in yb_diffs) / count) ** 0.5
    return (std_rg**2 + std_yb**2) ** 0.5 + 0.3 * (mean_rg**2 + mean_yb**2) ** 0.5


def smart_opts(path: Path) -> dict:
    """Pick mode and variant from the wallpaper like Caelestia's smart mode."""
    lightness = _perceptual_lightness(path)
    colourfulness = _colourfulness(path)
    mode = "light" if lightness > 60 else "dark"
    if colourfulness < 10:
        variant = "neutral"
    elif colourfulness < 20:
        variant = "content"
    else:
        variant = "tonalspot"
    return {"mode": mode, "variant": variant}
