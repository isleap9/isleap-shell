pragma Singleton

import QtQuick
import Quickshell
import qs.config
import "LauncherSearch.js" as Search
import "LauncherEmoji.js" as EmojiData

// Launcher data: installed applications with Caelestia-style search rules
// (hidden/favourite regexes, field prefixes, fuzzy toggle, frequency ordering,
// run-in-terminal launches). Legacy non-app result helpers delegate to
// LauncherLegacy until their dedicated services take over.
Singleton {
    id: root

    readonly property var applications: {
        const entries = DesktopEntries.applications.values.slice();
        entries.sort((a, b) => (a.name || a.id || "").localeCompare(b.name || b.id || ""));
        return entries;
    }

    readonly property var emojis: EmojiData.emojis()

    function listText(value): string {
        if (!value)
            return "";
        if (Array.isArray(value))
            return value.join(" ");
        if (typeof value.join === "function")
            return value.join(" ");
        return String(value);
    }

    function appFields(entry, field: string): var {
        const name = entry.name || entry.id || "";
        switch (field) {
        case "id":
            return [{ text: entry.id || "", weight: 0.9 }, { text: name, weight: 0.1 }];
        case "categories":
            return [{ text: root.listText(entry.categories), weight: 0.9 }, { text: name, weight: 0.1 }];
        case "comment":
            return [{ text: entry.comment || "", weight: 0.9 }, { text: name, weight: 0.1 }];
        case "exec":
            return [{ text: entry.execString || "", weight: 0.9 }, { text: name, weight: 0.1 }];
        case "startupClass":
            return [{ text: entry.startupClass || "", weight: 0.9 }, { text: name, weight: 0.1 }];
        case "genericName":
            return [{ text: entry.genericName || "", weight: 0.9 }, { text: name, weight: 0.1 }];
        case "keywords":
            return [{ text: root.listText(entry.keywords), weight: 0.9 }, { text: name, weight: 0.1 }];
        default:
            return [{ text: name, weight: 1 }];
        }
    }

    function search(query: string, field: string, terminalOnly: bool, limit: int): var {
        const max = Math.max(1, limit || 1000);
        const needle = String(query === undefined || query === null ? "" : query);
        const hidden = Config.launcher.hiddenApps ?? [];
        const favourites = Config.launcher.favouriteApps ?? [];
        const fuzzy = !!Config.launcher.useFuzzy.apps;
        const entries = DesktopEntries.applications.values;
        const scored = [];

        for (let i = 0; i < entries.length; i++) {
            const entry = entries[i];
            if (!entry)
                continue;
            if (Search.matchesRegexList(entry.id, hidden))
                continue;
            if (terminalOnly && !entry.runInTerminal)
                continue;
            const score = Search.scoreFields(root.appFields(entry, field || ""), needle, fuzzy);
            if (score < 0)
                continue;
            scored.push({
                entry: entry,
                score: score,
                favourite: Search.matchesRegexList(entry.id, favourites),
                frequency: LauncherState.frequencyOf(entry.id),
                name: entry.name || entry.id
            });
        }

        scored.sort((a, b) => b.score - a.score || Search.compareApps(a, b));

        return scored.slice(0, max).map(item => {
            const entry = item.entry;
            return {
                kind: "app",
                id: "app:" + entry.id,
                appId: entry.id,
                name: item.name,
                description: entry.comment || entry.genericName || entry.id,
                icon: "apps",
                iconImage: Quickshell.iconPath(entry.icon, true),
                emoji: "",
                copyText: "",
                payload: null,
                favourite: item.favourite
            };
        });
    }

    function prefixInfo(query: string): var {
        const parsed = Search.parseQuery(query, Config);
        const mode = parsed.mode === "auto" || parsed.mode === "apps"
            || parsed.mode === "scheme" || parsed.mode === "variant"
            ? "" : parsed.mode;
        return { mode: mode, rest: parsed.query };
    }

    function actionResults(query: string, limit: int): var {
        return LauncherLegacy.actionResults(query, limit);
    }

    function calcResults(expression: string, limit: int): var {
        return LauncherLegacy.calcResults(expression, limit);
    }

    function emojiResults(query: string, limit: int): var {
        return LauncherLegacy.emojiResults(query, limit);
    }

    function wallpaperResults(query: string, limit: int): var {
        return LauncherLegacy.wallpaperResults(query, limit);
    }

    function resultsFor(query: string, category: string, limit: int): var {
        const max = Math.max(1, limit || 4);
        const parsed = Search.parseQuery(query, Config);
        if (parsed.mode === "actions")
            return LauncherLegacy.actionResults(parsed.query, max);
        if (parsed.mode === "calc")
            return LauncherLegacy.calcResults(parsed.query, max);
        if (parsed.mode === "emoji")
            return LauncherLegacy.emojiResults(parsed.query, max);

        switch (category) {
        case "Actions":
            return LauncherLegacy.actionResults(query, max);
        case "Wallpapers":
            return LauncherLegacy.wallpaperResults(query, max);
        case "Clipboard":
            return [];
        default:
            return root.search(query, "", false, max);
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
            LauncherState.increment(entry.id);
            const command = Array.from(entry.command ?? []).map(value => String(value));
            if (entry.runInTerminal && command.length > 0) {
                const terminal = Array.from(Config.general.apps.terminal ?? ["foot"]).map(value => String(value));
                const cmd = Search.terminalCommand(command, terminal);
                const wd = String(entry.workingDirectory || "");
                if (wd !== "")
                    Quickshell.execDetached({ command: cmd, workingDirectory: wd });
                else
                    Quickshell.execDetached(cmd);
            } else {
                entry.execute();
            }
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
