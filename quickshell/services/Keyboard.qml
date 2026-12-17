pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import "KbLayoutParse.js" as Parse

// Keyboard lock-key, layout list and switching state for the bar status
// capsule and keyboard-layout popout. Polls hyprctl devices at a low rate
// (Hyprland has no lock-key event on the IPC socket); XKB rule names load
// from base.lst with an evdev.lst fallback.
Singleton {
    id: root

    property bool capsLock: false
    property bool numLock: false
    property string layout: ""
    property var layouts: []
    property int activeLayoutIndex: -1
    property string activeLayoutLabel: ""
    property bool _seeded: false
    property var _tokens: []
    property var _xkbMap: ({})
    property string _rulesPath: "/usr/share/X11/xkb/rules/base.lst"

    function rebuildLayouts(): void {
        root.layouts = Parse.buildLayouts(root._tokens, root._xkbMap);
        const active = root.layouts.find(entry => entry.layoutIndex === root.activeLayoutIndex);
        root.activeLayoutLabel = active ? active.label : "";
    }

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
                const layoutTokens = String(kb.layout ?? "").split(",").map(value => value.trim());
                const index = Number(kb.active_layout_index ?? 0);
                const code = layoutTokens[index] || layoutTokens[0] || "";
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

            const info = Parse.parseDevicesLayout(text);
            root._tokens = info.tokens;
            root.activeLayoutIndex = info.activeIndex;
            root.rebuildLayouts();
            root._seeded = true;
        } catch (error) {
            // hyprctl unavailable or unexpected output; keep the last state.
        }
    }

    function refreshLayouts(): void {
        if (!pollProc.running)
            pollProc.running = true;
    }

    function switchToLayout(index: int): void {
        if (index < 0 || index > 3 || switchProc.running)
            return;
        switchProc.command = ["hyprctl", "switchxkblayout", "all", String(index)];
        switchProc.running = true;
    }

    FileView {
        id: rulesFile

        path: root._rulesPath
        onLoaded: {
            root._xkbMap = Parse.parseRuleList(text());
            root.rebuildLayouts();
        }
        onLoadFailed: {
            if (root._rulesPath.endsWith("base.lst"))
                root._rulesPath = "/usr/share/X11/xkb/rules/evdev.lst";
        }
    }

    Process {
        id: pollProc
        command: ["hyprctl", "-j", "devices"]
        stdout: StdioCollector {
            onStreamFinished: root.parse(this.text)
        }
    }

    Process {
        id: switchProc
        onExited: (exitCode, exitStatus) => {
            if (!pollProc.running)
                pollProc.running = true;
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
