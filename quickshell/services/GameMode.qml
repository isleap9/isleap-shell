pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

// Game mode applies Hyprland option overrides from Config.utilities.gameMode
// while enabled and restores the config with a reload when disabled. Polls
// animations:enabled so external changes stay reflected.
Singleton {
    id: root

    property bool enabled: false
    property bool available: true
    property bool writing: false
    property bool applied: false
    property bool _seeded: false

    function poll(): void {
        if (!root.available || root.writing || pollProc.running)
            return;
        pollProc.command = ["hyprctl", "getoption", "animations:enabled", "-j"];
        pollProc.running = true;
    }

    function setEnabled(value: bool): void {
        if (!root.available)
            return;
        const next = !!value;
        if (next === root.enabled && root._seeded)
            return;
        const changed = next !== root.enabled;
        root.enabled = next;
        root.writing = true;
        root.applied = next;
        root._seeded = true;
        if (next)
            Hypr.applyOptions(Config.utilities.gameMode.options);
        else
            Hypr.reloadConfig();
        settleTimer.restart();
        pollProc.running = false;
        if (changed && Config.utilities.toasts.gameModeChanged) {
            if (next)
                Toaster.toast("Game mode enabled", "Disabled Hyprland animations, blur, gaps and shadows", "gamepad");
            else
                Toaster.toast("Game mode disabled", "Hyprland settings restored", "gamepad");
        }
    }

    function toggle(): void {
        root.setEnabled(!root.enabled);
    }

    Timer {
        id: settleTimer
        interval: 600
        repeat: false
        onTriggered: {
            root.writing = false;
            root.poll();
        }
    }

    Timer {
        interval: 2000
        repeat: true
        running: true
        triggeredOnStart: true
        onTriggered: root.poll()
    }

    Process {
        id: pollProc
        command: []
        stdout: StdioCollector {
            onStreamFinished: {
                if (root.writing)
                    return;
                try {
                    const data = JSON.parse(this.text || "{}");
                    if (typeof data.bool === "boolean") {
                        root.enabled = !data.bool;
                        root._seeded = true;
                    }
                } catch (error) {
                    root.available = false;
                }
            }
        }
        onExited: (exitCode, exitStatus) => {
            if (exitCode !== 0)
                root.available = false;
        }
    }

    Connections {
        target: Hypr

        function onConfigReloaded(): void {
            if (root.enabled && root.applied && !root.writing)
                Hypr.applyOptions(Config.utilities.gameMode.options);
        }
    }

    IpcHandler {
        target: "gameMode"

        function isEnabled(): bool {
            return root.enabled;
        }

        function toggle(): void {
            root.toggle();
        }

        function enable(): void {
            root.setEnabled(true);
        }

        function disable(): void {
            root.setEnabled(false);
        }
    }
}
