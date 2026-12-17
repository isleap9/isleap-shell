"""Scheme engine: named presets, dynamic Matugen schemes and `scheme` commands."""

from __future__ import annotations

import json
import random
import re
import subprocess
from pathlib import Path

from . import core, imaging, theme

SCHEME_PATH = core.STATE_DIR / "scheme.json"
SCHEME_DATA_DIR = Path(__file__).resolve().parent / "scheme_data"


# ── scheme data files ────────────────────────────────────────────────────────
def get_scheme_names() -> list[str]:
    if not SCHEME_DATA_DIR.is_dir():
        return ["dynamic"]
    names = sorted(entry.name for entry in SCHEME_DATA_DIR.iterdir() if entry.is_dir())
    return [*names, "dynamic"]


def get_scheme_flavours(name: str | None = None) -> list[str]:
    if name is None:
        name = load_scheme().name
    if name == "dynamic":
        return ["default", "hard"]
    directory = SCHEME_DATA_DIR / name
    if not directory.is_dir():
        return []
    return sorted(entry.name for entry in directory.iterdir() if entry.is_dir())


def get_scheme_modes(name: str | None = None, flavour: str | None = None) -> list[str]:
    if name is None or flavour is None:
        current = load_scheme()
        name = name or current.name
        flavour = flavour or current.flavour
    if name == "dynamic":
        return ["light", "dark"]
    directory = SCHEME_DATA_DIR / name / flavour
    if not directory.is_dir():
        return []
    return sorted(entry.stem for entry in directory.iterdir() if entry.is_file() and entry.suffix == ".txt")


def read_colours_file(path: Path) -> dict[str, str]:
    colours: dict[str, str] = {}
    for line in path.read_text().splitlines():
        if not line.strip():
            continue
        parts = line.split(" ", 1)
        if len(parts) == 2:
            colours[parts[0].strip()] = parts[1].strip().lstrip("#")
    return colours


# ── dynamic colours from Matugen dry-run ─────────────────────────────────────
def _current_wallpaper() -> str:
    path = core.config_appearance("wallpaper", "") or ""
    if not path:
        stored = core.STATE_DIR / "wallpaper.path"
        if stored.exists():
            path = stored.read_text().strip()
    return path


def _extras_from_base(base: dict[str, str]) -> dict[str, str]:
    """Fill roles Matugen doesn't emit but Caelestia schemes/templates use."""
    colours = dict(base)

    def get(*names, fallback="#000000"):
        for name in names:
            value = colours.get(name)
            if value:
                return value
        return fallback

    surface = get("surface", "background")
    on_surface = get("onSurface", "onBackground")
    on_variant = get("onSurfaceVariant", fallback=get("outline"))
    outline = get("outline", fallback=on_variant)
    outline_variant = get("outlineVariant", fallback=get("surfaceVariant", fallback=outline))
    primary = get("primary")
    on_primary = get("onPrimary")
    primary_container = get("primaryContainer")
    on_primary_container = get("onPrimaryContainer")
    secondary = get("secondary")
    on_secondary = get("onSecondary")
    secondary_container = get("secondaryContainer")
    on_secondary_container = get("onSecondaryContainer")
    tertiary = get("tertiary")
    on_tertiary = get("onTertiary")
    tertiary_container = get("tertiaryContainer")
    on_tertiary_container = get("onTertiaryContainer")
    error = get("error")
    on_error = get("onError")
    error_container = get("errorContainer")
    on_error_container = get("onErrorContainer")
    sc = get("surfaceContainer")
    sch = get("surfaceContainerHigh")
    schh = get("surfaceContainerHighest")
    scl = get("surfaceContainerLow")
    scll = get("surfaceContainerLowest")
    surface_dim = get("surfaceDim")
    source = colours.get("source_color") or primary

    extras = {
        "primary_paletteKeyColor": source,
        "secondary_paletteKeyColor": secondary,
        "tertiary_paletteKeyColor": tertiary,
        "neutral_paletteKeyColor": get("surfaceVariant", fallback=surface_dim),
        "neutral_variant_paletteKeyColor": outline_variant,
        "term0": schh,
        "term1": error,
        "term2": tertiary,
        "term3": primary,
        "term4": secondary,
        "term5": primary,
        "term6": tertiary,
        "term7": on_surface,
        "term8": outline,
        "term9": error,
        "term10": tertiary_container,
        "term11": primary_container,
        "term12": secondary_container,
        "term13": on_primary_container,
        "term14": on_tertiary_container,
        "term15": get("surfaceBright", fallback=on_surface),
        "rosewater": primary,
        "flamingo": secondary,
        "pink": tertiary,
        "mauve": primary,
        "red": error,
        "maroon": error_container,
        "peach": tertiary_container,
        "yellow": get("primaryFixed", fallback=primary),
        "green": tertiary,
        "teal": tertiary,
        "sky": secondary,
        "sapphire": primary_container,
        "blue": primary,
        "lavender": secondary_container,
        "klink": primary,
        "klinkSelection": primary_container,
        "kvisited": secondary,
        "kvisitedSelection": secondary_container,
        "knegative": error,
        "knegativeSelection": error_container,
        "kneutral": outline,
        "kneutralSelection": outline_variant,
        "kpositive": tertiary,
        "kpositiveSelection": tertiary_container,
        "text": on_surface,
        "subtext1": on_variant,
        "subtext0": outline,
        "overlay2": outline_variant,
        "overlay1": outline,
        "overlay0": outline_variant,
        "surface2": schh,
        "surface1": sch,
        "surface0": sc,
        "base": surface,
        "mantle": surface_dim,
        "crust": scll,
        "success": tertiary,
        "onSuccess": on_tertiary,
        "successContainer": tertiary_container,
        "onSuccessContainer": on_tertiary_container,
        "selection": primary_container,
        "onSelection": on_primary_container,
        "inactive": outline_variant,
        "onInactive": outline,
        "onActive": on_primary,
    }
    for key, value in extras.items():
        colours.setdefault(key, value)
    return colours


def generate_dynamic(wallpaper: str | Path, mode: str, variant: str, contrast: float = 0.0) -> dict[str, str]:
    """Generate a full Caelestia-style colour map via Matugen's dry-run JSON."""
    core.require_command("matugen", "matugen")
    path = Path(wallpaper)
    if not path.is_file():
        core.die(f"wallpaper not found: {wallpaper}")
    matugen_type = core.VARIANT_TO_MATUGEN.get(variant, "scheme-tonal-spot")
    try:
        value = max(-1.0, min(1.0, float(contrast)))
    except (TypeError, ValueError):
        value = 0.0
    command = [
        "matugen",
        "image",
        str(path),
        "--dry-run",
        "--json",
        "hex",
        "--mode",
        mode if mode in ("dark", "light") else "dark",
        "--type",
        matugen_type,
        "--contrast",
        f"{value:.2f}",
        "--source-color-index",
        "0",
        "--quiet",
    ]
    proc = core.run_quiet(command, timeout=30)
    if proc.returncode != 0:
        core.die(f"matugen failed: {(proc.stderr or proc.stdout or '').strip()}")
    try:
        payload = json.loads(proc.stdout)
        raw = payload["colors"]
    except (ValueError, KeyError, TypeError) as error:
        core.die(f"could not parse matugen output: {error}")
    base: dict[str, str] = {}
    for role, entry in raw.items():
        if isinstance(entry, dict):
            colour = entry.get("default", {}).get("color") or entry.get("dark", {}).get("color") or ""
        else:
            colour = str(entry)
        if colour:
            base[theme.snake_to_camel(role)] = colour.lstrip("#")
    # Matugen's `background` aliases match Caelestia's background/onBackground.
    if "surface" in base:
        base.setdefault("background", base["surface"])
        base.setdefault("onBackground", base.get("onSurface", base.get("on_surface", "#000000")))
    return _extras_from_base(base)


# ── Scheme object ────────────────────────────────────────────────────────────
class Scheme:
    def __init__(self, data: dict | None = None):
        self.notify = False
        if data is None:
            data = self._defaults_from_config()
        self.name: str = str(data.get("name") or "dynamic")
        if self.name not in get_scheme_names():
            self.name = "dynamic"
        flavours = get_scheme_flavours(self.name) or ["default"]
        self.flavour: str = str(data.get("flavour") or flavours[0])
        if self.flavour not in flavours:
            self.flavour = flavours[0]
        modes = get_scheme_modes(self.name, self.flavour) or ["dark"]
        self.mode: str = str(data.get("mode") or modes[0])
        if self.mode not in modes:
            self.mode = modes[0]
        self.variant: str = str(data.get("variant") or "tonalspot")
        colours = data.get("colours")
        self.colours: dict[str, str] = dict(colours) if isinstance(colours, dict) else {}
        if not self.colours:
            self.update_colours(save=False)

    @staticmethod
    def _defaults_from_config() -> dict:
        appearance = core.config_get("appearance", default={})
        if not isinstance(appearance, dict):
            appearance = {}
        name = appearance.get("schemeName") or "dynamic"
        variant = core.MATUGEN_TO_VARIANT.get(appearance.get("schemeType") or "scheme-tonal-spot", "tonalspot")
        return {
            "name": name,
            "flavour": appearance.get("schemeFlavour") or ("default" if name == "dynamic" else ""),
            "mode": appearance.get("mode") or "dark",
            "variant": variant,
        }

    def _colours_path(self) -> Path:
        return (SCHEME_DATA_DIR / self.name / self.flavour / self.mode).with_suffix(".txt")

    def _contrast(self) -> float:
        try:
            return float(core.config_appearance("contrast", 0.0) or 0.0)
        except (TypeError, ValueError):
            return 0.0

    def update_colours(self, save: bool = True, no_smart: bool = False) -> None:
        if self.name == "dynamic":
            wallpaper = _current_wallpaper()
            if not wallpaper:
                core.die(
                    "No wallpaper set. Please set a wallpaper via `isleap wallpaper --file <path>` "
                    "before using the dynamic scheme."
                )
            mode = self.mode
            variant = self.variant
            # `smart` here is the Matugen scheme-smart variant chosen in the
            # shell settings; CLI wallpaper changes resolve Caelestia-style
            # smart mode/variant before calling update_colours. Matugen works
            # on the cached thumbnail, which also handles video wallpapers.
            thumb = imaging.thumbnail(Path(wallpaper))
            self.colours = generate_dynamic(thumb, mode, variant, self._contrast())
        else:
            self.colours = read_colours_file(self._colours_path())
        if save:
            self.save()

    def save(self) -> None:
        core.write_json_atomic(
            SCHEME_PATH,
            {
                "name": self.name,
                "flavour": self.flavour,
                "mode": self.mode,
                "variant": self.variant,
                "colours": self.colours,
            },
        )

    def sync_config(self) -> None:
        scheme_type = core.VARIANT_TO_MATUGEN.get(self.variant, "scheme-tonal-spot")
        core.set_appearance(
            schemeName=self.name,
            schemeFlavour=self.flavour,
            mode=self.mode,
            schemeType=scheme_type,
        )

    def describe(self) -> str:
        lines = [
            "Current scheme:",
            f"    Name: {self.name}",
            f"    Flavour: {self.flavour}",
            f"    Mode: {self.mode}",
            f"    Variant: {self.variant}",
            "    Colours:",
        ]
        for name, colour in self.colours.items():
            hex6 = colour.lstrip("#")
            try:
                r, g, b = int(hex6[0:2], 16), int(hex6[2:4], 16), int(hex6[4:6], 16)
                ansi = f"\x1b[38;2;{r};{g};{b}m{hex6}\x1b[0m"
            except (ValueError, IndexError):
                ansi = hex6
            lines.append(f"        {name}: {ansi}")
        return "\n".join(lines)

    def apply(self, no_smart: bool = False) -> None:
        self.update_colours(save=True, no_smart=no_smart)
        theme.apply_colours(self.colours, self.name, self.flavour, self.mode, self.variant)


def load_scheme(force_config: bool = False) -> Scheme:
    if not force_config:
        data = core.read_json(SCHEME_PATH, None)
        if isinstance(data, dict):
            return Scheme(data)
    return Scheme(None)


def apply_from_config() -> Scheme:
    """Generate colours from config.json and apply all themes (called by shell)."""
    scheme = Scheme(Scheme._defaults_from_config())
    scheme.apply()
    return scheme


# ── CLI commands ─────────────────────────────────────────────────────────────
def _fail(message: str, notify: bool) -> None:
    if notify:
        core.notify("Unable to set scheme", message, urgency="critical")
    core.die(message)


def cmd_list(args) -> None:
    multiple = sum(bool(v) for v in (args.names, args.flavours, args.modes, args.variants)) > 1
    if args.names or args.flavours or args.modes or args.variants:
        if args.names:
            names = get_scheme_names()
            print(("Names: " + " ".join(names)) if multiple else "\n".join(names))
        if args.flavours:
            flavours = get_scheme_flavours()
            print(("Flavours: " + " ".join(flavours)) if multiple else "\n".join(flavours))
        if args.modes:
            modes = ["dark", "light"]
            print(("Modes: " + " ".join(modes)) if multiple else "\n".join(modes))
        if args.variants:
            print(("Variants: " + " ".join(core.SCHEME_VARIANTS)) if multiple else "\n".join(core.SCHEME_VARIANTS))
        return

    current = load_scheme()
    schemes = {}
    for name in get_scheme_names():
        schemes[name] = {}
        for flavour in get_scheme_flavours(name):
            modes = get_scheme_modes(name, flavour)
            mode = current.mode if current.mode in modes else (modes[0] if modes else "dark")
            try:
                if name == "dynamic":
                    if not _current_wallpaper():
                        continue
                    s = Scheme({"name": name, "flavour": flavour, "mode": mode, "variant": current.variant})
                    s.update_colours(save=False)
                elif current.variant == "smart" and current.name == name and current.flavour == flavour:
                    s = Scheme({"name": name, "flavour": flavour, "mode": mode, "variant": current.variant})
                else:
                    colors = read_colours_file((SCHEME_DATA_DIR / name / flavour / mode).with_suffix(".txt"))
                    schemes[name][flavour] = {k: v for k, v in colors.items()}
                    continue
                schemes[name][flavour] = s.colours
            except (core.IsleapError, OSError):
                continue
            if not schemes[name]:
                del schemes[name]
    print(json.dumps(schemes))


def cmd_get(args) -> None:
    scheme = load_scheme()
    if args.name or args.flavour or args.mode or args.variant:
        if args.name:
            print(scheme.name)
        if args.flavour:
            print(scheme.flavour)
        if args.mode:
            print(scheme.mode)
        if args.variant:
            print(scheme.variant)
    else:
        print(scheme.describe())


def cmd_set(args) -> None:
    if args.random:
        scheme = load_scheme()
        scheme.name = random.choice(get_scheme_names())
        scheme.flavour = random.choice(get_scheme_flavours(scheme.name))
        scheme.mode = random.choice(get_scheme_modes(scheme.name, scheme.flavour))
        scheme.update_colours(save=True)
        scheme.sync_config()
        theme.apply_colours(scheme.colours, scheme.name, scheme.flavour, scheme.mode, scheme.variant)
        return
    if not any((args.name, args.flavour, args.mode, args.variant)):
        print("No args given. Use --name, --flavour, --mode, --variant or --random to set a scheme")
        return

    scheme = load_scheme()
    if args.name:
        if args.name not in get_scheme_names():
            _fail(f'"{args.name}" is not a valid scheme. Valid schemes are: {get_scheme_names()}', args.notify)
        scheme.name = args.name
        flavours = get_scheme_flavours(scheme.name)
        if scheme.flavour not in flavours:
            scheme.flavour = flavours[0]
    if args.flavour:
        flavours = get_scheme_flavours(scheme.name)
        if args.flavour not in flavours:
            _fail(f'Invalid scheme flavour: "{args.flavour}". Valid flavours: {flavours}', args.notify)
        scheme.flavour = args.flavour
        modes = get_scheme_modes(scheme.name, scheme.flavour)
        if scheme.mode not in modes:
            scheme.mode = modes[0]
    if args.mode:
        modes = get_scheme_modes(scheme.name, scheme.flavour)
        if args.mode not in modes:
            _fail(
                f'Scheme "{scheme.name} {scheme.flavour}" does not have a {args.mode} mode. Valid modes: {modes}',
                args.notify,
            )
        scheme.mode = args.mode
    if args.variant:
        if args.variant not in core.SCHEME_VARIANTS:
            _fail(f'Invalid variant: "{args.variant}". Valid variants: {core.SCHEME_VARIANTS}', args.notify)
        scheme.variant = args.variant
    try:
        scheme.update_colours(save=True)
    except core.IsleapError as error:
        _fail(str(error), args.notify)
    scheme.sync_config()
    theme.apply_colours(scheme.colours, scheme.name, scheme.flavour, scheme.mode, scheme.variant)


def cmd_catalog(_args) -> None:
    schemes = []
    for name in get_scheme_names():
        flavours = []
        for flavour in get_scheme_flavours(name):
            modes = get_scheme_modes(name, flavour)
            if modes:
                flavours.append({"name": flavour, "modes": modes})
        if flavours:
            schemes.append({"name": name, "flavours": flavours})
    print(json.dumps({"schemes": schemes, "variants": core.MATUGEN_VARIANTS}))


def cmd_apply(_args) -> None:
    apply_from_config()
