#!/usr/bin/env bash
# apply-kde-colors.sh — apply a KDE color scheme without Plasma installed.
# Normalizes the scheme's rgb(r, g, b) values to KDE's decimal format, merges
# the color groups and [WM] into ~/.config/kdeglobals (preserving unrelated
# keys such as TerminalApplication), and notifies running Qt/KDE apps.

set -euo pipefail

ARG="${1:-}"
if [[ -z "$ARG" ]]; then
    printf 'usage: apply-kde-colors.sh <SchemeName | /path/to/scheme.colors>\n' >&2
    exit 2
fi

if [[ -f "$ARG" ]]; then
    SCHEME_FILE="$ARG"
else
    SCHEME_FILE=""
    for dir in "$HOME/.local/share/color-schemes" "/usr/share/color-schemes"; do
        if [[ -f "$dir/$ARG.colors" ]]; then
            SCHEME_FILE="$dir/$ARG.colors"
            break
        fi
        if [[ -f "$dir/$ARG" ]]; then
            SCHEME_FILE="$dir/$ARG"
            break
        fi
    done
    if [[ -z "$SCHEME_FILE" ]]; then
        printf 'apply-kde-colors.sh: scheme not found: %s\n' "$ARG" >&2
        exit 1
    fi
fi

GLOBALS_FILE="${HOME}/.config/kdeglobals"

python3 - "$SCHEME_FILE" "$GLOBALS_FILE" <<'PY'
import os
import re
import sys
import tempfile
from pathlib import Path

scheme_path = Path(sys.argv[1])
globals_path = Path(sys.argv[2])

rgb_re = re.compile(r"rgb\(\s*(\d+)\s*,\s*(\d+)\s*,\s*(\d+)\s*\)")
raw_scheme = scheme_path.read_text(encoding="utf-8")
normalized = rgb_re.sub(r"\1,\2,\3", raw_scheme)
if normalized != raw_scheme:
    scheme_path.write_text(normalized, encoding="utf-8")

def parse_scheme(text):
    sections = {}
    order = []
    current = None
    for raw in text.splitlines():
        line = raw.rstrip()
        stripped = line.strip()
        if not stripped or stripped.startswith("#") or stripped.startswith(";"):
            continue
        if stripped.startswith("[") and stripped.endswith("]"):
            current = stripped
            if current not in sections:
                sections[current] = []
                order.append(current)
            continue
        if current is not None:
            sections[current].append(line)
    return order, sections

def parse_globals(text):
    blocks = []
    current = [None, []]
    blocks.append(current)
    for raw in text.splitlines():
        line = raw.rstrip()
        stripped = line.strip()
        if stripped.startswith("[") and stripped.endswith("]"):
            current = [stripped, []]
            blocks.append(current)
        else:
            current[1].append(line)
    return blocks

scheme_order, scheme = parse_scheme(normalized)

name = scheme_path.stem
for line in scheme.get("[ColorScheme]", []):
    if line.strip().startswith("Name="):
        name = line.split("=", 1)[1].strip()
        break

existing_text = globals_path.read_text(encoding="utf-8") if globals_path.exists() else ""
blocks = parse_globals(existing_text)

def owned(header):
    return header is not None and (header.startswith("[Colors:") or header == "[WM]")

def merge_section(header, new_lines, drop_name=True, extra=None):
    filtered = []
    for line in new_lines:
        key = line.split("=", 1)[0].strip() if "=" in line else ""
        if drop_name and key == "Name":
            continue
        filtered.append(line)
    if extra:
        filtered.extend(extra)
    keyed = {}
    order = []
    for line in filtered:
        if "=" in line:
            key = line.split("=", 1)[0].strip()
            if key not in keyed:
                order.append(key)
            keyed[key] = line
    for block in blocks:
        if block[0] == header:
            lines = block[1]
            new_section_lines = []
            seen = set()
            for line in lines:
                if "=" in line:
                    key = line.split("=", 1)[0].strip()
                    if key in keyed:
                        if key not in seen:
                            new_section_lines.append(keyed[key])
                            seen.add(key)
                    else:
                        new_section_lines.append(line)
                else:
                    new_section_lines.append(line)
            for key in order:
                if key not in seen:
                    new_section_lines.append(keyed[key])
            block[1] = new_section_lines
            return
    blocks.append([header, [keyed[key] for key in order]])

# Drop old color groups so a previous scheme's sections do not linger.
blocks = [block for block in blocks if not owned(block[0])]

# Append the scheme's color groups and [WM].
for header in scheme_order:
    if owned(header):
        blocks.append([header, scheme[header]])

# Merge [General] and [KDE] from the scheme, then pin ColorScheme to this scheme.
merge_section("[General]", scheme.get("[General]", []), drop_name=True, extra=[f"ColorScheme={name}"])
if "[KDE]" in scheme:
    merge_section("[KDE]", scheme.get("[KDE]", []), drop_name=False)

output = []
for header, lines in blocks:
    if header is not None:
        if output:
            output.append("")
        output.append(header)
    for line in lines:
        if line.strip() == "" and header is None:
            continue
        output.append(line)

result = "\n".join(output).rstrip() + "\n"
globals_path.parent.mkdir(parents=True, exist_ok=True)
fd, tmp_name = tempfile.mkstemp(prefix=".kdeglobals.", dir=str(globals_path.parent))
try:
    with os.fdopen(fd, "w", encoding="utf-8") as handle:
        handle.write(result)
    os.replace(tmp_name, globals_path)
except Exception:
    try:
        os.unlink(tmp_name)
    except OSError:
        pass
    raise
PY

# KGlobalSettings::PaletteChanged is notification 0.
if command -v dbus-send >/dev/null 2>&1; then
    dbus-send --session --type=signal /KGlobalSettings \
        org.kde.KGlobalSettings.notifyChange int32:0 int32:0 \
        >/dev/null 2>&1 || true
fi
