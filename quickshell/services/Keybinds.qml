pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

// Editable shell keybinds. Stores overrides in Config.keybinds and generates
// ~/.config/isleap-shell/keybinds.lua for the user to include from their own
// Hyprland Lua config. The main Hyprland config is never modified.
Singleton {
    id: root

    readonly property string outputPath: Config.configDir + "/keybinds.lua"

    readonly property var actions: [
        {
            id: "launcher",
            label: "Open launcher",
            description: "Toggle the launcher drawer.",
            defaultKey: "SUPER + Space",
            action: "launcher"
        },
        {
            id: "dashboard",
            label: "Open dashboard",
            description: "Toggle the top-edge dashboard drawer.",
            defaultKey: "SUPER + X",
            action: "dashboard"
        },
        {
            id: "sidebar",
            label: "Control center",
            description: "Toggle the control center drawer.",
            defaultKey: "SUPER + N",
            action: "sidebar"
        },
        {
            id: "settings",
            label: "Open settings",
            description: "Toggle the floating settings window.",
            defaultKey: "SUPER + P",
            command: "qs ipc call settings toggle"
        },
        {
            id: "showall",
            label: "Show all panels",
            description: "Open the control center overview.",
            defaultKey: "SUPER + K",
            action: "showall"
        },
        {
            id: "clearNotifs",
            label: "Clear notifications",
            description: "Dismiss all active notifications.",
            defaultKey: "CTRL + ALT + C",
            action: "clearNotifs",
            options: "{ locked = true }"
        },
        {
            id: "lock",
            label: "Lock screen",
            description: "Lock the session with hyprlock.",
            defaultKey: "SUPER + L",
            action: "lock"
        },
        {
            id: "brightnessUp",
            label: "Brightness up",
            description: "Increase screen brightness by 5%.",
            defaultKey: "XF86MonBrightnessUp",
            action: "brightnessUp",
            options: "{ locked = true, repeating = true }"
        },
        {
            id: "brightnessDown",
            label: "Brightness down",
            description: "Decrease screen brightness by 5%.",
            defaultKey: "XF86MonBrightnessDown",
            action: "brightnessDown",
            options: "{ locked = true, repeating = true }"
        },
        {
            id: "mediaToggle",
            label: "Play / pause media",
            description: "Toggle playback of the active media player.",
            defaultKey: "XF86AudioPlay",
            action: "mediaToggle",
            options: "{ locked = true }"
        },
        {
            id: "mediaNext",
            label: "Next track",
            description: "Skip to the next media track.",
            defaultKey: "XF86AudioNext",
            action: "mediaNext",
            options: "{ locked = true }"
        },
        {
            id: "mediaPrev",
            label: "Previous track",
            description: "Go back to the previous media track.",
            defaultKey: "XF86AudioPrev",
            action: "mediaPrev",
            options: "{ locked = true }"
        },
        {
            id: "mediaStop",
            label: "Stop media",
            description: "Stop the active media player.",
            defaultKey: "XF86AudioStop",
            action: "mediaStop",
            options: "{ locked = true }"
        }
    ]

    readonly property var bindings: Config.keybinds || ({})
    readonly property string luaText: root.buildLua()
    property bool saved: false
    property int savedCount: 0

    onBindingsChanged: root.scheduleWrite()

    function actionFor(id: string): var {
        for (let i = 0; i < root.actions.length; i++) {
            if (root.actions[i].id === id)
                return root.actions[i];
        }
        return null;
    }

    function keyFor(id: string): string {
        const action = root.actionFor(id);
        const fallback = action ? action.defaultKey : "";
        const map = root.bindings;
        if (map && Object.prototype.hasOwnProperty.call(map, id))
            return String(map[id] ?? "");
        return fallback;
    }

    function setKey(id: string, key: string): void {
        const next = Object.assign({}, root.bindings);
        next[id] = String(key ?? "").trim();
        Config.keybinds = next;
        root.scheduleWrite();
    }

    function resetPage(): void {
        Config.keybinds = ({});
        root.scheduleWrite();
    }

    function luaQuote(value: string): string {
        return "\"" + String(value)
            .replace(/\\/g, "\\\\")
            .replace(/"/g, "\\\"")
            .replace(/\n/g, "\\n") + "\"";
    }

    function buildLua(): string {
        const lines = [
            "-- Generated by isleap-shell (Settings -> Keybinds). Do not edit by hand.",
            "-- Include from your Hyprland Lua config, e.g. ~/.config/hypr/hypr-user.lua:",
            "--   dofile(os.getenv(\"HOME\") .. \"/.config/isleap-shell/keybinds.lua\")",
            "-- Your main Hyprland config is never modified by isleap-shell.",
            "",
            "-- Adjust this path if the repo is not at ~/Documents/GitHub/isleap-shell.",
            "local shellAction = os.getenv(\"HOME\") .. \"/Documents/GitHub/isleap-shell/scripts/shell-action.sh\"",
            "local function run(action)",
            "    return hl.dsp.exec_cmd(shellAction .. \" \" .. action)",
            "end",
            ""
        ];
        const map = root.bindings;
        for (const action of root.actions) {
            const hasOverride = map && Object.prototype.hasOwnProperty.call(map, action.id);
            const key = hasOverride ? String(map[action.id] ?? "").trim() : action.defaultKey;
            if (key.length === 0) {
                lines.push("-- " + action.id + " disabled");
                continue;
            }
            const keyLiteral = root.luaQuote(key);
            const options = action.options ? ", " + action.options : "";
            if (action.command) {
                lines.push("hl.bind(" + keyLiteral + ", hl.dsp.exec_cmd(" + root.luaQuote(action.command) + ")" + options + ")");
            } else {
                lines.push("hl.bind(" + keyLiteral + ", run(" + root.luaQuote(action.action) + ")" + options + ")");
            }
        }
        lines.push("");
        return lines.join("\n");
    }

    function scheduleWrite(): void {
        writeDebounce.restart();
    }

    function writeNow(): void {
        keybindsFile.setText(root.luaText);
    }

    Component.onCompleted: root.scheduleWrite()

    Timer {
        id: writeDebounce
        interval: 120
        repeat: false
        onTriggered: root.writeNow()
    }

    FileView {
        id: keybindsFile
        path: root.outputPath
        blockLoading: true
        printErrors: false
        onSaved: {
            root.saved = true;
            root.savedCount++;
        }
    }
}
