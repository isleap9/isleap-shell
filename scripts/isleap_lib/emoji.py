"""Emoji and Nerd Font glyph utilities, following Caelestia's emoji command."""

from __future__ import annotations

import json
import subprocess
from pathlib import Path
from urllib.request import urlopen

from . import core, picker

BUNDLED = Path(__file__).resolve().parent / "emoji_data" / "emojis.txt"
LOCAL = core.DATA_DIR / "emojis.txt"

EXTRA_LINES = [
    "¿? question upside down reversed spanish",
    "← left arrow",
    "↑ up arrow",
    "→ right arrow",
    "↓ down arrow",
    "←↑→↓ all directions up down left right arrows",
    "• dot circle separator",
    "「」 japanese quote square bracket",
    "¯\\_(ツ)_/¯ shrug idk i dont know",
    "↵ enter key return",
    "° degrees",
    "™ tm trademark",
    "® registered trademark",
    "© copyright",
    "— em dash",
    "󰖳 windows super key",
]


def data_path() -> Path:
    return LOCAL if LOCAL.exists() else BUNDLED


def fetch_emojis() -> None:
    data = list(EXTRA_LINES)
    try:
        with urlopen(
            "https://raw.githubusercontent.com/milesj/emojibase/refs/heads/master/packages/data/en/compact.raw.json",
            timeout=60,
        ) as handle:
            emojis = json.load(handle)
        for emoji in emojis:
            line = [emoji["unicode"]]
            if "emoticon" in emoji:
                emoticon = emoji["emoticon"]
                line.extend([emoticon] if isinstance(emoticon, str) else emoticon)
            line.append(emoji.get("label", ""))
            line.extend(emoji.get("tags", []))
            data.append(" ".join(part for part in line if part))
        with urlopen(
            "https://raw.githubusercontent.com/ryanoasis/nerd-fonts/refs/heads/master/glyphnames.json",
            timeout=60,
        ) as handle:
            glyphs = json.load(handle)
        buckets: dict[str, list[str]] = {}
        for name, glyph in glyphs.items():
            if name == "METADATA":
                continue
            char = glyph.get("char")
            if char:
                buckets.setdefault(char, []).append(f"nf-{name}")
        for char, names in buckets.items():
            data.append(f"{char}  {' '.join(names)}")
    except Exception as error:  # urllib/json errors
        core.die(f"failed to fetch emoji data: {error}")
    core.write_text_atomic(LOCAL, "\n".join(data) + "\n")


def cmd_emoji(args) -> None:
    if args.fetch:
        fetch_emojis()
        return
    path = data_path()
    if not path.exists():
        core.die("emoji data not found; run `isleap emoji --fetch`")
    text = path.read_text()
    if args.picker:
        chosen = picker.pick(text, ">", "Type to search emojis")
        if chosen is None:
            return
        core.require_command("wl-copy", "wl-clipboard")
        token = chosen.split()[0]
        subprocess.run(["wl-copy"], input=token, text=True)
        return
    print(text, end="")
