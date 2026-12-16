pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Game mode toggles Hyprland's global animation switch (animations:enabled)
// and polls the option so changes made with hyprctl/hyprlang are reflected.
Singleton {
    id: root

    property bool enabled: false
    property bool available: true
    property bool writing: false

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
        root.enabled = next;
        root.writing = true;
        writeProc.command = [
            "hyprctl",
            "eval",
            next
                ? "hl.config({ animations = { enabled = false } })"
                : "hl.config({ animations = { enabled = true } })"
        ];
        writeProc.running = true;
    }

    function toggle(): void {
        root.setEnabled(!root.enabled);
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
                    if (typeof data.bool === "boolean")
                        root.enabled = !data.bool;
                } catch (error) {
                    // hyprctl unavailable or unexpected output.
                }
            }
        }
    }

    Process {
        id: writeProc
        command: []
        onExited: (exitCode, exitStatus) => {
            root.writing = false;
            if (exitCode !== 0)
                root.available = false;
            pollProc.running = false;
            root.poll();
        }
    }
}
