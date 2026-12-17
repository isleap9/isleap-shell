pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Keyboard lock-key and layout state for the bar status capsule. Polls
// hyprctl devices (the main keyboard entry) at a low rate; Hyprland has no
// lock-key event on the IPC socket.
Singleton {
    id: root

    property bool capsLock: false
    property bool numLock: false
    property string layout: ""

    function parse(text: string): void {
        try {
            const data = JSON.parse(text || "{}");
            const keyboards = data.keyboards ?? [];
            if (keyboards.length === 0) {
                root.capsLock = false;
                root.numLock = false;
                root.layout = "";
                return;
            }
            const kb = keyboards.find(entry => entry.main) ?? keyboards[0];
            root.capsLock = !!kb.capsLock;
            root.numLock = !!kb.numLock;

            const layouts = String(kb.layout ?? "").split(",").map(value => value.trim());
            const index = Number(kb.active_layout_index ?? 0);
            const code = layouts[index] || layouts[0] || "";
            if (code.length > 0) {
                root.layout = code.toUpperCase();
            } else {
                const keymap = String(kb.active_keymap ?? "").trim();
                root.layout = keymap.length > 0 ? keymap.slice(0, 2).toUpperCase() : "";
            }
        } catch (error) {
            // hyprctl unavailable or unexpected output; keep the last state.
        }
    }

    Process {
        id: pollProc
        command: ["hyprctl", "-j", "devices"]
        stdout: StdioCollector {
            onStreamFinished: root.parse(this.text)
        }
    }

    Timer {
        interval: 1500
        repeat: true
        running: true
        triggeredOnStart: true
        onTriggered: {
            if (!pollProc.running)
                pollProc.running = true;
        }
    }
}
