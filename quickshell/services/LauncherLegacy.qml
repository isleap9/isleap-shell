pragma Singleton

import QtQuick
import Quickshell
import qs.config
import "LauncherSearch.js" as Search
import "LauncherEmoji.js" as EmojiData

// Temporary legacy result providers (actions, calculator, emoji, wallpapers)
// kept working while the dedicated launcher services are built. Removed once
// LauncherActions, Qalculate, Schemes, Clipboard and the wallpaper grid own
// all launcher modes.
Singleton {
    id: root

    readonly property var actions: [
        {
            id: "action:controlcenter",
            name: "Open Control Center",
            description: "Toggle the control center drawer",
            icon: "tune",
            command: ["qs", "ipc", "call", "drawers", "toggle", "controlcenter"]
        },
        {
            id: "action:files",
            name: "Open Files",
            description: "Open a new file manager window",
            icon: "folder",
            command: ["qs", "ipc", "call", "files", "launch"]
        },
        {
            id: "action:reload-hyprland",
            name: "Reload Hyprland",
            description: "Reload the Hyprland configuration",
            icon: "refresh",
            command: ["hyprctl", "reload"]
        },
        {
            id: "action:lock",
            name: "Lock",
            description: "Lock the session",
            icon: "lock",
            command: ["hyprlock"]
        },
        {
            id: "action:suspend",
            name: "Suspend",
            description: "Suspend the system",
            icon: "bedtime",
            command: ["systemctl", "suspend"]
        },
        {
            id: "action:logout",
            name: "Log out",
            description: "Exit the Hyprland session",
            icon: "logout",
            command: ["hyprctl", "dispatch", "hl.dsp.exit()"]
        },
        {
            id: "action:reboot",
            name: "Reboot",
            description: "Restart the computer",
            icon: "restart_alt",
            command: ["systemctl", "reboot"]
        },
        {
            id: "action:poweroff",
            name: "Power Off",
            description: "Power off the computer",
            icon: "power_settings_new",
            command: ["systemctl", "poweroff"]
        }
    ]

    readonly property var emojis: EmojiData.emojis()

    function actionResults(query: string, limit: int): var {
        const needle = query.trim();
        const scored = [];
        for (const action of root.actions) {
            const score = Search.scoreText(`${action.name} ${action.description} ${action.id}`, needle, true);
            if (score >= 0)
                scored.push({ action: action, score: score });
        }
        if (needle)
            scored.sort((a, b) => b.score - a.score || a.action.name.localeCompare(b.action.name));
        return scored.slice(0, limit).map(item => ({
            kind: "action",
            id: item.action.id,
            appId: "",
            name: item.action.name,
            description: item.action.description,
            icon: item.action.icon,
            iconImage: "",
            emoji: "",
            copyText: "",
            payload: item.action
        }));
    }

    function calcResults(expression: string, limit: int): var {
        const trimmed = expression.trim();
        if (!trimmed)
            return [];
        const value = Calc.evaluate(trimmed);
        if (value === null)
            return [];
        const formatted = Calc.format(value);
        return [{
            kind: "calc",
            id: "calc:" + trimmed,
            appId: "",
            name: formatted,
            description: trimmed,
            icon: "calculate",
            iconImage: "",
            emoji: "",
            copyText: formatted,
            payload: null
        }].slice(0, limit);
    }

    function emojiResults(query: string, limit: int): var {
        const needle = query.trim();
        const scored = [];
        for (const emoji of root.emojis) {
            const score = Search.scoreText(`${emoji.label} ${emoji.keywords}`, needle, true);
            if (score >= 0)
                scored.push({ emoji: emoji, score: score });
        }
        if (needle)
            scored.sort((a, b) => b.score - a.score || a.emoji.label.localeCompare(b.emoji.label));
        return scored.slice(0, limit).map(item => ({
            kind: "emoji",
            id: "emoji:" + item.emoji.char,
            appId: "",
            name: item.emoji.label,
            description: "Copy " + item.emoji.char,
            icon: "",
            iconImage: "",
            emoji: item.emoji.char,
            copyText: item.emoji.char,
            payload: null
        }));
    }

    function wallpaperName(path: string): string {
        const parts = String(path || "").split("/");
        const file = parts[parts.length - 1] || String(path || "");
        return file.replace(/\.[^.]+$/, "");
    }

    function wallpaperResults(query: string, limit: int): var {
        const needle = query.trim();
        const scored = [];
        for (const path of (Wallpaper.folderImages ?? [])) {
            const name = root.wallpaperName(path);
            const score = Search.scoreText(name, needle, true);
            if (score >= 0)
                scored.push({ path: path, name: name, score: score });
        }
        if (needle)
            scored.sort((a, b) => b.score - a.score || a.name.localeCompare(b.name));
        else
            scored.sort((a, b) => a.name.localeCompare(b.name));

        return scored.slice(0, limit).map(item => ({
            kind: "wallpaper",
            id: "wallpaper:" + item.path,
            appId: "",
            name: item.name,
            description: "Set as wallpaper",
            icon: "wallpaper",
            iconImage: Wallpaper.urlFor(item.path),
            emoji: "",
            copyText: "",
            payload: item.path
        }));
    }
}
