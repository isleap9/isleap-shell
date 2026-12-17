pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

// Editable shell keybinds. Stores action overrides and custom bindings in
// Config.keybinds and generates ~/.config/isleap-shell/keybinds.lua for the
// user to include from their own Hyprland Lua config. The main Hyprland config
// is never modified.
Singleton {
    id: root

    readonly property string outputPath: Config.configDir + "/keybinds.lua"

    // Each action runs the isleap CLI; `args` is appended to the binary path.
    readonly property var actions: [
        {
            id: "launcher",
            label: "Open launcher",
            description: "Toggle the launcher drawer.",
            defaultKey: "SUPER + Space",
            args: "shell drawers toggle launcher"
        },
        {
            id: "dashboard",
            label: "Open dashboard",
            description: "Toggle the top-edge dashboard drawer.",
            defaultKey: "SUPER + X",
            args: "shell drawers toggle dashboard"
        },
        {
            id: "files",
            label: "Open file manager",
            description: "Open a new file manager window (opens another window on each press).",
            defaultKey: "SUPER + E",
            args: "shell files launch"
        },
        {
            id: "sidebar",
            label: "Notifications sidebar",
            description: "Toggle the notification sidebar drawer.",
            defaultKey: "SUPER + N",
            args: "shell drawers toggle sidebar"
        },
        {
            id: "utilities",
            label: "Utilities",
            description: "Toggle the utilities panel.",
            defaultKey: "",
            args: "shell drawers toggle utilities"
        },
        {
            id: "settings",
            label: "Open settings",
            description: "Toggle the floating settings window.",
            defaultKey: "SUPER + P",
            args: "shell settings toggle"
        },
        {
            id: "showall",
            label: "Show all panels",
            description: "Open the control center overview.",
            defaultKey: "SUPER + K",
            args: "shell drawers toggle controlcenter"
        },
        {
            id: "clearNotifs",
            label: "Clear notifications",
            description: "Dismiss all active notifications.",
            defaultKey: "CTRL + ALT + C",
            args: "shell notifs clear",
            options: "{ locked = true }"
        },
        {
            id: "lock",
            label: "Lock screen",
            description: "Lock the session with hyprlock.",
            defaultKey: "SUPER + L",
            args: "lock"
        },
        {
            id: "brightnessUp",
            label: "Brightness up",
            description: "Increase screen brightness by 5%.",
            defaultKey: "XF86MonBrightnessUp",
            args: "brightness up",
            options: "{ locked = true, repeating = true }"
        },
        {
            id: "brightnessDown",
            label: "Brightness down",
            description: "Decrease screen brightness by 5%.",
            defaultKey: "XF86MonBrightnessDown",
            args: "brightness down",
            options: "{ locked = true, repeating = true }"
        },
        {
            id: "mediaToggle",
            label: "Play / pause media",
            description: "Toggle playback of the active media player.",
            defaultKey: "XF86AudioPlay",
            args: "shell mpris playPause",
            options: "{ locked = true }"
        },
        {
            id: "mediaNext",
            label: "Next track",
            description: "Skip to the next media track.",
            defaultKey: "XF86AudioNext",
            args: "shell mpris next",
            options: "{ locked = true }"
        },
        {
            id: "mediaPrev",
            label: "Previous track",
            description: "Go back to the previous media track.",
            defaultKey: "XF86AudioPrev",
            args: "shell mpris previous",
            options: "{ locked = true }"
        },
        {
            id: "mediaStop",
            label: "Stop media",
            description: "Stop the active media player.",
            defaultKey: "XF86AudioStop",
            args: "shell mpris stop",
            options: "{ locked = true }"
        }
    ]

    // Keep a local copy so several edits in one event turn build on each other;
    // writing to Config and reading it back in the same turn can lag a step.
    property var modelBindings: Config.keybinds || ({})
    readonly property var bindings: root.modelBindings
    readonly property var observedBindings: Config.keybinds || ({})
    readonly property var customKeybinds: root.readCustom()
    readonly property string luaText: root.buildLua()
    property bool saved: false
    property int savedCount: 0

    onModelBindingsChanged: root.scheduleWrite()
    onObservedBindingsChanged: root.absorbConfig()

    function absorbConfig(): void {
        if (configCommit.running || configSettle.running)
            return;
        const incoming = root.observedBindings || ({});
        if (JSON.stringify(incoming) === JSON.stringify(root.modelBindings))
            return;
        root.modelBindings = incoming;
        root.scheduleWrite();
    }

    function applyBindings(next: var): void {
        root.modelBindings = next;
        configSettle.stop();
        configCommit.restart();
        root.scheduleWrite();
    }

    function commitModel(): void {
        Config.keybinds = root.modelBindings;
        configSettle.restart();
    }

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
        const map = root.modelBindings || ({});
        if (map && Object.prototype.hasOwnProperty.call(map, id))
            return String(map[id] ?? "");
        return fallback;
    }

    function setKey(id: string, key: string): void {
        const next = Object.assign({}, root.modelBindings || ({}));
        next[id] = String(key ?? "").trim();
        root.applyBindings(next);
    }

    function readCustom(): var {
        const raw = (root.modelBindings || ({})).custom;
        const list = [];
        if (!Array.isArray(raw))
            return list;
        for (let i = 0; i < raw.length; i++) {
            const item = raw[i] || {};
            list.push({
                key: String(item.key ?? ""),
                command: String(item.command ?? "")
            });
        }
        return list;
    }

    function writeCustom(list: var): void {
        const next = Object.assign({}, root.modelBindings || ({}));
        if (list.length > 0)
            next.custom = list;
        else
            delete next.custom;
        root.applyBindings(next);
    }

    function addCustom(): void {
        const list = root.readCustom();
        list.push({ key: "", command: "" });
        root.writeCustom(list);
    }

    function setCustomKey(index: int, key: string): void {
        const list = root.readCustom();
        if (index < 0 || index >= list.length)
            return;
        list[index].key = String(key ?? "").trim();
        root.writeCustom(list);
    }

    function setCustomCommand(index: int, command: string): void {
        const list = root.readCustom();
        if (index < 0 || index >= list.length)
            return;
        list[index].command = String(command ?? "").trim();
        root.writeCustom(list);
    }

    function removeCustom(index: int): void {
        const list = root.readCustom();
        if (index < 0 || index >= list.length)
            return;
        list.splice(index, 1);
        root.writeCustom(list);
    }

    function resetPage(): void {
        root.applyBindings({});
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
            "-- The isleap CLI is installed at ~/.local/bin/isleap (run install.sh).",
            "local isleap = os.getenv(\"HOME\") .. \"/.local/bin/isleap\"",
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
            lines.push("hl.bind(" + keyLiteral + ", hl.dsp.exec_cmd(isleap .. " + root.luaQuote(" " + action.args) + ")" + options + ")");
        }
        let customHeader = false;
        const custom = root.readCustom();
        for (let i = 0; i < custom.length; i++) {
            const key = custom[i].key.trim();
            const command = custom[i].command.trim();
            if (key.length === 0 || command.length === 0)
                continue;
            if (!customHeader) {
                lines.push("");
                lines.push("-- Custom keybinds");
                customHeader = true;
            }
            lines.push("hl.bind(" + root.luaQuote(key) + ", hl.dsp.exec_cmd(" + root.luaQuote(command) + "))");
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

    Timer {
        id: configCommit
        interval: 40
        repeat: false
        onTriggered: root.commitModel()
    }

    Timer {
        id: configSettle
        interval: 200
        repeat: false
        onTriggered: root.absorbConfig()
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
