pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

// Keyboard lock-key and layout state for the bar status capsule. Polls
// hyprctl devices (the main keyboard entry) at a low rate; Hyprland has no
// lock-key event on the IPC socket.
Singleton {
    id: root

    property bool capsLock: false
    property bool numLock: false
    property string layout: ""
    property bool _seeded: false

    function parse(text: string): void {
        try {
            const data = JSON.parse(text || "{}");
            const keyboards = data.keyboards ?? [];
            let nextCaps = false;
            let nextNum = false;
            let nextLayout = "";
            if (keyboards.length > 0) {
                const kb = keyboards.find(entry => entry.main) ?? keyboards[0];
                nextCaps = !!kb.capsLock;
                nextNum = !!kb.numLock;
                const layouts = String(kb.layout ?? "").split(",").map(value => value.trim());
                const index = Number(kb.active_layout_index ?? 0);
                const code = layouts[index] || layouts[0] || "";
                if (code.length > 0) {
                    nextLayout = code.toUpperCase();
                } else {
                    const keymap = String(kb.active_keymap ?? "").trim();
                    nextLayout = keymap.length > 0 ? keymap.slice(0, 2).toUpperCase() : "";
                }
            }
            if (root._seeded) {
                if (root.capsLock !== nextCaps && Config.utilities.toasts.capsLockChanged)
                    Toaster.toast(nextCaps ? "Caps Lock enabled" : "Caps Lock disabled", "", "keyboard_capslock");
                if (root.numLock !== nextNum && Config.utilities.toasts.numLockChanged)
                    Toaster.toast(nextNum ? "Num Lock enabled" : "Num Lock disabled", "", "keyboard");
                if (root.layout !== nextLayout && nextLayout.length > 0 && Config.utilities.toasts.kbLayoutChanged)
                    Toaster.toast("Keyboard layout changed", nextLayout, "keyboard");
            }
            root.capsLock = nextCaps;
            root.numLock = nextNum;
            root.layout = nextLayout;
            root._seeded = true;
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
