#!/usr/bin/env python3
"""Seed and verify isolated config/tokens fixtures for the settings reset probe."""

import json
import os
import sys

HOME = os.environ.get("HOME", "/tmp")

SEED_CONFIG = {
    "general": {
        "logo": os.path.join(HOME, "seed-logo.png"),
        "apps": {
            "terminal": ["kitty"],
            "audio": ["pavucontrol"],
            "playback": ["vlc"],
            "explorer": ["dolphin"],
        },
        "sessionGifSpeed": 1.5,
    },
    "lock": {},
    "utilities": {},
    "appearance": {
        "mode": "light",
        "schemeType": "scheme-fidelity",
        "schemeName": "catppuccin",
        "schemeFlavour": "latte",
        "contrast": 0.5,
        "avatar": os.path.join(HOME, "seed-avatar.png"),
        "wallpaper": "",
        "wallpaperDir": "/tmp/seed-walls",
        "animScale": 2.0,
        "curvePreset": "snappy",
        "fontUi": "Inter",
        "fontMono": "Fira Code",
    },
    "theming": {
        "apply": {
            "quickshell": False,
            "hyprland": False,
            "kitty": False,
            "starship": False,
            "gtkqt": False,
            "btop": True,
        },
    },
    "background": {
        "enabled": False,
        "wallpaperEnabled": False,
        "wallpaperTransition": "fade",
        "desktopClock": {
            "enabled": True,
            "scale": 2.0,
            "position": "top-left",
            "invertColors": True,
            "background": {"enabled": True, "opacity": 0.3},
            "shadow": {"enabled": False, "opacity": 0.2, "blur": 1.0},
        },
        "visualiser": {
            "enabled": True,
            "autoHide": False,
            "rounding": 2,
            "spacing": 2,
            "centerGap": 0.4,
        },
    },
    "sidebar": {
        "enabled": False,
        "showOnHover": True,
        "minHoverThreshold": 400,
        "dragThreshold": 120,
    },
    "osd": {
        "enabled": False,
        "hideDelay": 5000,
        "enableBrightness": False,
        "enableMicrophone": True,
        "showOnHover": False,
    },
    "session": {
        "enabled": False,
        "dragThreshold": 90,
        "vimKeybinds": True,
        "icons": {
            "logout": "exit_to_app",
            "shutdown": "power",
            "hibernate": "bedtime",
            "reboot": "restart_alt",
        },
        "commands": {
            "logout": ["loginctl", "terminate-session"],
            "shutdown": ["systemctl", "poweroff"],
            "hibernate": ["systemctl", "hibernate"],
            "reboot": ["systemctl", "reboot"],
        },
    },
    "paths": {
        "noNotifsPic": "/tmp/seed-empty.png",
        "sessionGif": "/tmp/seed-session.gif",
    },
    "services": {
        "weatherUnits": "fahrenheit",
        "dataUnits": "decimal",
        "clockFormat": "twelveHour",
    },
    "fileManager": {
        "startDir": "/tmp",
        "view": "grid",
        "showHidden": True,
        "showPreview": False,
        "sortBy": "modified",
        "sortDescending": True,
    },
}

SEED_TOKENS = {
    "radii": {"card": 40, "small": 20},
    "spacing": {"md": 20, "lg": 24},
    "fonts": {"body": 20},
    "anim": {"small": 500},
}

DEFAULT_GROUPS = {
    "appearance": {
        "appearance.mode": "dark",
        "appearance.schemeType": "scheme-tonal-spot",
        "appearance.schemeName": "dynamic",
        "appearance.schemeFlavour": "default",
        "appearance.contrast": 0.0,
        "appearance.avatar": "",
        "theming.apply.quickshell": True,
        "theming.apply.hyprland": True,
        "theming.apply.kitty": True,
        "theming.apply.starship": True,
        "theming.apply.gtkqt": True,
        "theming.apply.btop": False,
    },
    "animations": {
        "appearance.animScale": 1.0,
        "appearance.curvePreset": "material",
    },
    "wallpaper": {
        "appearance.wallpaperDir": "",
        "background.wallpaperEnabled": True,
        "background.wallpaperTransition": "crossfade",
    },
    "background": {
        "background.enabled": True,
        "background.wallpaperEnabled": True,
        "background.wallpaperTransition": "crossfade",
        "background.desktopClock.enabled": False,
        "background.desktopClock.scale": 1.0,
        "background.desktopClock.position": "bottom-right",
        "background.desktopClock.invertColors": False,
        "background.desktopClock.background.enabled": False,
        "background.desktopClock.background.opacity": 0.7,
        "background.desktopClock.shadow.enabled": True,
        "background.desktopClock.shadow.opacity": 0.7,
        "background.desktopClock.shadow.blur": 0.4,
        "background.visualiser.enabled": False,
        "background.visualiser.autoHide": True,
        "background.visualiser.rounding": 1,
        "background.visualiser.spacing": 1,
        "background.visualiser.centerGap": 0.2,
    },
    "sidebar": {
        "sidebar.enabled": True,
        "sidebar.showOnHover": False,
        "sidebar.minHoverThreshold": 200,
        "sidebar.dragThreshold": 80,
        "paths.noNotifsPic": "",
    },
    "osd": {
        "osd.enabled": True,
        "osd.hideDelay": 2000,
        "osd.enableBrightness": True,
        "osd.enableMicrophone": False,
        "osd.showOnHover": True,
    },
    "session": {
        "session.enabled": True,
        "session.dragThreshold": 30,
        "session.vimKeybinds": False,
        "session.icons.logout": "logout",
        "session.icons.shutdown": "power_settings_new",
        "session.icons.hibernate": "downloading",
        "session.icons.reboot": "cached",
        "session.commands.logout": ["logout"],
        "session.commands.shutdown": ["poweroff"],
        "session.commands.hibernate": ["hibernate"],
        "session.commands.reboot": ["reboot"],
        "paths.sessionGif": "",
        "general.sessionGifSpeed": 0.7,
    },
    "apps": {
        "general.apps.terminal": ["foot"],
        "general.apps.audio": ["pwvucontrol"],
        "general.apps.playback": ["mpv"],
        "general.apps.explorer": ["thunar"],
        "general.logo": "",
    },
    "language": {
        "services.weatherUnits": "auto",
        "services.dataUnits": "binary",
        "services.clockFormat": "auto",
    },
    "files": {
        "fileManager.startDir": "~",
        "fileManager.view": "list",
        "fileManager.showHidden": False,
        "fileManager.showPreview": True,
        "fileManager.sortBy": "name",
        "fileManager.sortDescending": False,
    },
    "tokens": {
        "appearance.fontUi": "Rubik",
        "appearance.fontMono": "JetBrains Mono",
    },
}


def get_path(data, dotted):
    current = data
    for part in dotted.split("."):
        if not isinstance(current, dict) or part not in current:
            return ("<missing>",)
        current = current[part]
    return current


def check_config(config_path, group):
    with open(config_path, encoding="utf-8") as handle:
        data = json.load(handle)
    failures = []
    names = list(DEFAULT_GROUPS.keys()) if group == "all" else [group]
    for name in names:
        for dotted, wanted in DEFAULT_GROUPS[name].items():
            actual = get_path(data, dotted)
            if actual != wanted:
                label = dotted if group != "all" else f"{name}/{dotted}"
                failures.append(f"{label}: expected {wanted!r}, got {actual!r}")
    if failures:
        print("\n".join(failures), file=sys.stderr)
        return 1
    return 0


def check_tokens(tokens_path):
    with open(tokens_path, encoding="utf-8") as handle:
        data = json.load(handle)
    if data != {}:
        print(f"tokens.json expected empty object, got {data!r}", file=sys.stderr)
        return 1
    return 0


def main(argv):
    if len(argv) < 3:
        print("usage: checks.py seed CONFIG TOKENS | check-config CONFIG GROUP | check-tokens TOKENS",
              file=sys.stderr)
        return 2
    command = argv[1]
    if command == "seed":
        if len(argv) < 4:
            print("seed requires CONFIG and TOKENS paths", file=sys.stderr)
            return 2
        with open(argv[2], "w", encoding="utf-8") as handle:
            json.dump(SEED_CONFIG, handle, indent=2)
            handle.write("\n")
        with open(argv[3], "w", encoding="utf-8") as handle:
            json.dump(SEED_TOKENS, handle, indent=2)
            handle.write("\n")
        return 0
    if command == "check-config":
        if len(argv) < 4:
            print("check-config requires CONFIG and GROUP", file=sys.stderr)
            return 2
        groups = argv[3].split(",")
        for group in groups:
            if check_config(argv[2], group) != 0:
                return 1
        return 0
    if command == "check-tokens":
        return check_tokens(argv[2])
    print(f"unknown command {command}", file=sys.stderr)
    return 2


if __name__ == "__main__":
    sys.exit(main(sys.argv))
