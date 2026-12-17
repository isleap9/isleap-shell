pragma Singleton

import QtQuick
import Quickshell
import qs.config

// Launcher data: installed applications, system actions, calculator results
// and a small built-in emoji list. All results are plain JS objects:
//   { kind, id, name, description, icon, iconImage, emoji, copyText, payload }
Singleton {
    id: root

    readonly property var applications: {
        const entries = DesktopEntries.applications.values.slice();
        entries.sort((a, b) => (a.name || a.id || "").localeCompare(b.name || b.id || ""));
        return entries;
    }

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

    readonly property var emojis: [
        { char: "😀", label: "Grinning face", keywords: "smile happy joy grin face" },
        { char: "😂", label: "Face with tears of joy", keywords: "laugh lol funny tears joy" },
        { char: "😍", label: "Heart eyes", keywords: "love heart eyes crush" },
        { char: "😎", label: "Sunglasses", keywords: "cool sunglasses chill" },
        { char: "🤔", label: "Thinking face", keywords: "think hmm consider" },
        { char: "😭", label: "Loudly crying", keywords: "cry sad sob tears" },
        { char: "😡", label: "Angry face", keywords: "angry mad rage" },
        { char: "👍", label: "Thumbs up", keywords: "yes ok approve like good" },
        { char: "👎", label: "Thumbs down", keywords: "no dislike bad" },
        { char: "👏", label: "Clapping hands", keywords: "clap applause bravo" },
        { char: "🙏", label: "Folded hands", keywords: "please thanks pray" },
        { char: "💪", label: "Flexed biceps", keywords: "strong muscle power" },
        { char: "🔥", label: "Fire", keywords: "hot flame lit" },
        { char: "✨", label: "Sparkles", keywords: "sparkle shiny magic" },
        { char: "🎉", label: "Party popper", keywords: "party celebrate tada" },
        { char: "❤️", label: "Red heart", keywords: "love heart red" },
        { char: "💀", label: "Skull", keywords: "dead skull rip" },
        { char: "✅", label: "Check mark", keywords: "yes done check ok" },
        { char: "❌", label: "Cross mark", keywords: "no wrong cross" },
        { char: "⚡", label: "Lightning", keywords: "bolt fast power" },
        { char: "🚀", label: "Rocket", keywords: "launch space fast" },
        { char: "☕", label: "Coffee", keywords: "coffee tea drink" },
        { char: "🍕", label: "Pizza", keywords: "pizza food" },
        { char: "🎵", label: "Music note", keywords: "music note song" },
        { char: "🐧", label: "Penguin", keywords: "linux penguin tux" },
        { char: "💻", label: "Laptop", keywords: "computer laptop code" }
    ]

    function fuzzyScore(haystack: string, needle: string): real {
        const h = haystack.toLowerCase();
        const n = needle.toLowerCase();
        if (!n)
            return 1;
        if (h === n)
            return 1000;
        if (h.startsWith(n))
            return 800 - Math.min(100, h.length);
        const idx = h.indexOf(n);
        if (idx > 0)
            return 600 - idx * 2 - Math.min(50, h.length * 0.2);

        let hi = 0;
        let ni = 0;
        let score = 0;
        let streak = 0;
        while (hi < h.length && ni < n.length) {
            if (h[hi] === n[ni]) {
                score += 10 + streak * 5;
                streak++;
                ni++;
            } else {
                streak = 0;
                score -= 1;
            }
            hi++;
        }
        return ni === n.length ? Math.max(1, score - hi) : -1;
    }

    function wallpaperPrefix(query: string): var {
        if (query.startsWith(":w") && (query.length === 2 || /\s/.test(query.charAt(2))))
            return query.slice(2).trimStart();
        const lower = query.toLowerCase();
        if (lower === "wall" || lower.startsWith("wall "))
            return query.slice(4).trimStart();
        return null;
    }

    function prefixInfo(query: string): var {
        const wallpaperRest = root.wallpaperPrefix(query);
        if (wallpaperRest !== null)
            return { mode: "wallpaper", rest: wallpaperRest };

        const prefixes = Config.launcher.prefixes;
        const checks = [
            { mode: "actions", prefix: prefixes.actions ?? ">" },
            { mode: "calc", prefix: prefixes.calc ?? "=" },
            { mode: "emoji", prefix: prefixes.emoji ?? ":" }
        ];
        for (const check of checks) {
            if (check.prefix && query.startsWith(check.prefix))
                return { mode: check.mode, rest: query.slice(check.prefix.length) };
        }
        return { mode: "", rest: query };
    }

    function appResults(query: string, limit: int): var {
        const needle = query.trim();
        const entries = root.applications;
        const scored = [];
        for (const entry of entries) {
            const haystack = [
                entry.name || "",
                entry.genericName || "",
                entry.comment || "",
                (entry.keywords || []).join(" "),
                entry.id || ""
            ].join(" ");
            const score = fuzzyScore(haystack, needle);
            if (score > 0)
                scored.push({ entry: entry, score: needle ? score : 0 });
        }
        if (needle)
            scored.sort((a, b) => b.score - a.score || (a.entry.name || "").localeCompare(b.entry.name || ""));
        else
            scored.sort((a, b) => (a.entry.name || "").localeCompare(b.entry.name || ""));

        return scored.slice(0, limit).map(item => {
            const entry = item.entry;
            return {
                kind: "app",
                id: "app:" + entry.id,
                appId: entry.id,
                name: entry.name || entry.id,
                description: entry.genericName || entry.comment || entry.id,
                icon: "apps",
                iconImage: Quickshell.iconPath(entry.icon, true),
                emoji: "",
                copyText: "",
                payload: null
            };
        });
    }

    function actionResults(query: string, limit: int): var {
        const needle = query.trim();
        const scored = [];
        for (const action of root.actions) {
            const haystack = `${action.name} ${action.description} ${action.id}`;
            const score = fuzzyScore(haystack, needle);
            if (score > 0)
                scored.push({ action: action, score: needle ? score : 0 });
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
            const score = fuzzyScore(`${emoji.label} ${emoji.keywords}`, needle);
            if (score > 0)
                scored.push({ emoji: emoji, score: needle ? score : 0 });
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
            const score = root.fuzzyScore(name, needle);
            if (score > 0)
                scored.push({ path: path, name: name, score: needle ? score : 0 });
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

    function resultsFor(query: string, category: string, limit: int): var {
        const max = Math.max(1, limit || 4);
        const prefix = root.prefixInfo(query);
        if (prefix.mode === "actions")
            return root.actionResults(prefix.rest, max);
        if (prefix.mode === "calc")
            return root.calcResults(prefix.rest, max);
        if (prefix.mode === "emoji")
            return root.emojiResults(prefix.rest, max);

        switch (category) {
        case "Actions":
            return root.actionResults(query, max);
        case "Wallpapers":
            return root.wallpaperResults(query, max);
        case "Clipboard":
            return [];
        default:
            return root.appResults(query, max);
        }
    }

    function activate(result): bool {
        if (!result)
            return false;
        switch (result.kind) {
        case "app": {
            const entry = DesktopEntries.byId(result.appId);
            if (!entry)
                return false;
            entry.execute();
            return true;
        }
        case "action":
            if (result.payload?.command?.length) {
                Quickshell.execDetached(result.payload.command);
                return true;
            }
            return false;
        case "wallpaper":
            if (result.payload) {
                Wallpaper.setWallpaper(result.payload);
                return true;
            }
            return false;
        case "calc":
        case "emoji":
            if (result.copyText !== undefined && result.copyText !== "") {
                Quickshell.clipboardText = String(result.copyText);
                return true;
            }
            return false;
        default:
            return false;
        }
    }
}
