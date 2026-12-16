#!/usr/bin/env bash
# starship-splice.sh — Starship has no config `include` directive, so this
# splices the generated palette into ~/.config/starship.toml:
#   1. replaces the top-level `palette = ...` with `palette = "isleap"`
#   2. replaces (or appends) the marked `[palettes.isleap]` block
# Everything else in the user's starship.toml is preserved untouched.

set -euo pipefail

SNIPPET="${1:-$HOME/.config/isleap-shell/themes/starship.toml}"
TARGET="${2:-$HOME/.config/starship.toml}"

python3 - "$SNIPPET" "$TARGET" <<'PY'
import os
import re
import sys
import tempfile
from pathlib import Path

snippet_path = Path(sys.argv[1])
target_path = Path(sys.argv[2])

if not snippet_path.exists():
    sys.exit(0)

snippet = snippet_path.read_text().strip()
if not snippet:
    sys.exit(0)

text = target_path.read_text() if target_path.exists() else ""

# Remove the previous managed palette block, if any.
text = re.sub(
    r"\n*# >>> isleap-shell palette >>>.*?# <<< isleap-shell palette <<<\n*",
    "\n",
    text,
    flags=re.S,
)
text = text.rstrip("\n")
lines = text.splitlines() if text else []

# Find the first real table header and top-level palette assignments, while
# skipping over multi-line TOML strings (starship's format string starts with
# '[' on continuation lines, which is not a table header).
first_table = len(lines)
palette_lines = set()
inside_multiline = None

for index, line in enumerate(lines):
    if inside_multiline is not None:
        if inside_multiline in line and line.count(inside_multiline) % 2 == 1:
            inside_multiline = None
        continue

    stripped = line.strip()
    if not stripped or stripped.startswith("#"):
        continue

    if re.match(r"^\s*\[", line):
        first_table = index
        break

    if re.match(r"^\s*palette\s*=", line):
        palette_lines.add(index)

    for quote in ('"""', "'''"):
        if quote in line and line.count(quote) % 2 == 1:
            inside_multiline = quote
            break

new_lines = []
placed_palette = False
for index, line in enumerate(lines):
    if index in palette_lines:
        if not placed_palette:
            new_lines.append('palette = "isleap"')
            placed_palette = True
        continue
    if index == first_table and not placed_palette:
        new_lines.append('palette = "isleap"')
        placed_palette = True
    new_lines.append(line)

if not placed_palette:
    new_lines.append('palette = "isleap"')

result = "\n".join(new_lines).rstrip()
if result:
    result += "\n\n"
result += "# >>> isleap-shell palette >>>\n"
result += snippet + "\n"
result += "# <<< isleap-shell palette <<<\n"

target_path.parent.mkdir(parents=True, exist_ok=True)
fd, tmp_name = tempfile.mkstemp(prefix=".starship.", dir=str(target_path.parent))
try:
    with os.fdopen(fd, "w", encoding="utf-8") as handle:
        handle.write(result)
    os.replace(tmp_name, target_path)
except Exception:
    try:
        os.unlink(tmp_name)
    except OSError:
        pass
    raise
PY
