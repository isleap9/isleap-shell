pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

// Dark mode: writes GNOME color-scheme + GTK theme (GTK/Qt apps follow the
// portal) and updates Config.appearance.mode, regenerating the matugen palette
// when a wallpaper is configured. Polls gsettings so external toggles show up.
Singleton {
    id: root

    property bool dark: true
    property bool available: true
    property bool writing: false

    readonly property string mode: root.dark ? "dark" : "light"

    function readState(): void {
        if (root.writing || readProc.running)
            return;
        readProc.command = ["gsettings", "get", "org.gnome.desktop.interface", "color-scheme"];
        readProc.running = true;
    }

    function setDark(value: bool): void {
        const next = !!value;
        root.dark = next;
        root.writing = true;
        writeUnlock.restart();

        const modeName = next ? "dark" : "light";
        if (Config.appearance.mode !== modeName)
            Config.appearance.mode = modeName;

        schemeProc.command = [
            "gsettings",
            "set",
            "org.gnome.desktop.interface",
            "color-scheme",
            next ? "prefer-dark" : "default"
        ];
        schemeProc.running = true;

        gtkProc.command = [
            "gsettings",
            "set",
            "org.gnome.desktop.interface",
            "gtk-theme",
            next ? "adw-gtk3-dark" : "adw-gtk3"
        ];
        gtkProc.running = true;

        root.regeneratePalette();
    }

    function applyExternal(value: bool): void {
        if (root.dark === value)
            return;
        root.dark = value;
        const modeName = value ? "dark" : "light";
        if (Config.appearance.mode !== modeName)
            Config.appearance.mode = modeName;
        root.regeneratePalette();
    }

    function regeneratePalette(): void {
        const wallpaper = Config.appearance.wallpaper;
        if (typeof wallpaper !== "string" || wallpaper.length === 0 || matugenProc.running)
            return;
        matugenProc.command = [
            "matugen",
            "image",
            wallpaper,
            "--mode",
            root.mode,
            "--type",
            Config.appearance.schemeType,
            "--contrast",
            String(Config.appearance.contrast)
        ];
        matugenProc.running = true;
    }

    function toggle(): void {
        root.setDark(!root.dark);
    }

    Timer {
        interval: 2000
        repeat: true
        running: true
        triggeredOnStart: true
        onTriggered: root.readState()
    }

    Timer {
        id: writeUnlock
        interval: 500
        repeat: false
        onTriggered: root.writing = false
    }

    Process {
        id: readProc
        command: []
        stdout: StdioCollector {
            onStreamFinished: {
                if (root.writing)
                    return;
                const value = String(this.text || "").trim().toLowerCase();
                if (value.indexOf("prefer-dark") !== -1)
                    root.applyExternal(true);
                else if (value.indexOf("prefer-light") !== -1 || value.indexOf("default") !== -1)
                    root.applyExternal(false);
            }
        }
    }

    Process {
        id: schemeProc
        command: []
        onExited: (exitCode, exitStatus) => {
            if (exitCode !== 0)
                root.available = false;
        }
    }

    Process {
        id: gtkProc
        command: []
    }

    Process {
        id: matugenProc
        command: []
    }
}
