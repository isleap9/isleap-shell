pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import qs.config
import "PopoutHelpers.js" as Helpers
// Shared state for the floating bar popouts: one popout at a time, anchored
// to a bar cell, with hover/pin/keyboard focus rules and IPC access.
Singleton {
    id: root
    property string currentName: ""
    property string detachedMode: ""
    property string screenName: ""
    property real anchorX: 0
    property real anchorY: 0
    property bool pinned: false
    property bool keyboardActive: false
    property int trayDepth: 0
    property var trayItem: null
    property var passwordNetwork: null
    property var barAnchors: ({})
    readonly property bool hasCurrent: currentName !== "" || detachedMode !== ""
    readonly property bool needsKeyboard: detachedMode === "winfo" || keyboardActive || pinned
        || (currentName === "traymenu" && trayDepth > 1)
    readonly property bool needsFocusGrab: needsKeyboard
    function setBarAnchor(screen, x, y): void {
        const key = String(screen ?? "");
        if (key.length === 0)
            return;
        const current = root.barAnchors[key];
        if (current && current.x === x && current.y === y)
            return;
        const next = Object.assign({}, root.barAnchors);
        next[key] = { x: Number(x) || 0, y: Number(y) || 0 };
        root.barAnchors = next;
    }
    function focusedScreenName(): string {
        if (Config.monitors.popups === "main") {
            const screens = Quickshell.screens;
            const chosen = screens.find(screen => screen.name === Config.monitors.main);
            if (chosen)
                return chosen.name;
            const biggest = [...screens].sort((a, b) => b.width * b.height - a.width * a.height)[0];
            if (biggest)
                return biggest.name;
        }
        const monitor = Hyprland.focusedMonitor;
        if (monitor && monitor.name)
            return monitor.name;
        return Quickshell.screens.length > 0 ? Quickshell.screens[0].name : "";
    }
    function anchorFor(screen: string): var {
        const stored = root.barAnchors[screen];
        if (stored)
            return stored;
        const info = (Quickshell.screens || []).find(screenInfo => screenInfo.name === screen);
        return Helpers.fallbackAnchor(Config.forScreen(String(screen ?? "")).bar.edge,
            info ? info.width : 0, info ? info.height : 0);
    }
    function show(name: string, screen: string, x: real, y: real): void {
        if (!Helpers.isValidPopoutName(name))
            return;
        if (name === "traymenu" && !root.trayItem)
            return;
        root.screenName = String(screen ?? "");
        root.anchorX = Number(x) || 0;
        root.anchorY = Number(y) || 0;
        root.detachedMode = "";
        if (name !== "traymenu") {
            root.trayItem = null;
            root.trayDepth = 0;
        }
        if (name !== "wirelesspassword")
            root.passwordNetwork = null;
        root.currentName = name;
    }
    function hoverEnter(name: string, screen: string, x: real, y: real): void {
        if (Drawers.anyOpen || root.keyboardActive || root.detachedMode !== "" || root.pinned || root.currentName === "wirelesspassword")
            return;
        if (!Helpers.isValidPopoutName(name))
            return;
        if (name === "traymenu" && !root.trayItem)
            return;
        closeTimer.stop();
        root.pinned = false;
        root.keyboardActive = false;
        root.show(name, screen, x, y);
    }
    function hoverTrayEnter(screen: string, x: real, y: real, item): void {
        if (Drawers.anyOpen || root.keyboardActive || root.detachedMode !== "" || root.pinned)
            return;
        if (!item || !item.hasMenu)
            return;
        closeTimer.stop();
        if (root.currentName === "traymenu" && root.trayItem === item) {
            root.screenName = String(screen ?? "");
            root.anchorX = Number(x) || 0;
            root.anchorY = Number(y) || 0;
            return;
        }
        root.trayItem = item;
        root.trayDepth = 0;
        root.pinned = false;
        root.keyboardActive = false;
        root.show("traymenu", screen, x, y);
    }
    function hoverLeave(): void {
        if (!root.hasCurrent)
            return;
        if (Helpers.shouldCloseOnLeave({ pinned: root.pinned, keyboardActive: root.keyboardActive, detached: root.detachedMode !== "", trayDepth: root.trayDepth }))
            closeTimer.restart();
        else
            closeTimer.stop();
    }
    function cardHovered(hovered: bool): void {
        if (hovered) {
            closeTimer.stop();
            return;
        }
        if (!root.hasCurrent)
            return;
        if (Helpers.shouldCloseOnLeave({ pinned: root.pinned, keyboardActive: root.keyboardActive, detached: root.detachedMode !== "", trayDepth: root.trayDepth }))
            closeTimer.restart();
        else
            closeTimer.stop();
    }
    function togglePinned(name: string, screen: string, x: real, y: real): void {
        if (!Helpers.isValidPopoutName(name))
            return;
        if (name === "traymenu" && !root.trayItem)
            return;
        if (root.currentName === name && root.pinned && root.detachedMode === "") {
            root.close();
            return;
        }
        Drawers.close();
        closeTimer.stop();
        root.show(name, screen, x, y);
        root.pinned = true;
        root.keyboardActive = name === "wirelesspassword";
    }
    function togglePinnedTray(screen: string, x: real, y: real, item): void {
        if (!item || !item.hasMenu)
            return;
        if (root.currentName === "traymenu" && root.pinned && root.trayItem === item && root.detachedMode === "") {
            root.close();
            return;
        }
        Drawers.close();
        closeTimer.stop();
        root.trayItem = item;
        root.trayDepth = 0;
        root.show("traymenu", screen, x, y);
        root.pinned = true;
        root.keyboardActive = false;
    }
    function openPassword(network): void {
        closeTimer.stop();
        root.passwordNetwork = network;
        root.detachedMode = "";
        root.trayItem = null;
        root.trayDepth = 0;
        root.currentName = "wirelesspassword";
        root.keyboardActive = true;
    }
    function backToNetwork(): void {
        root.passwordNetwork = null;
        root.keyboardActive = false;
        root.trayItem = null;
        root.trayDepth = 0;
        root.detachedMode = "";
        root.currentName = "network";
    }
    function detach(mode: string): void {
        if (mode !== "winfo" || root.currentName === "")
            return;
        root.detachedMode = "winfo";
        root.pinned = true;
        root.keyboardActive = true;
        closeTimer.stop();
    }
    function close(): void {
        closeTimer.stop();
        root.currentName = "";
        root.detachedMode = "";
        root.pinned = false;
        root.keyboardActive = false;
        root.trayItem = null;
        root.trayDepth = 0;
        root.passwordNetwork = null;
    }
    function setTrayDepth(depth: int): void {
        const next = Math.max(0, Math.floor(Number(depth) || 0));
        if (next !== root.trayDepth)
            root.trayDepth = next;
    }
    function openPinned(name: string): void {
        if (!Helpers.isValidPopoutName(name))
            return;
        if (name === "traymenu" && !root.trayItem)
            return;
        const screen = root.focusedScreenName();
        const anchor = root.anchorFor(screen);
        Drawers.close();
        closeTimer.stop();
        if (root.currentName === name && root.pinned && root.detachedMode === "") {
            root.screenName = screen;
            root.anchorX = anchor.x;
            root.anchorY = anchor.y;
            return;
        }
        if (name === "wirelesspassword" && root.currentName !== "wirelesspassword")
            root.passwordNetwork = null;
        root.show(name, screen, anchor.x, anchor.y);
        root.pinned = true;
        root.keyboardActive = name === "wirelesspassword";
    }
    Timer {
        id: closeTimer
        interval: 140
        repeat: false
        onTriggered: {
            if (root.hasCurrent && Helpers.shouldCloseOnLeave({
                pinned: root.pinned,
                keyboardActive: root.keyboardActive,
                detached: root.detachedMode !== "",
                trayDepth: root.trayDepth
            }))
                root.close();
        }
    }
    Connections {
        target: Drawers
        function onCurrentChanged() {
            if (Drawers.anyOpen && root.hasCurrent)
                root.close();
        }
    }
    Connections {
        target: Quickshell
        function onScreensChanged() {
            if (root.hasCurrent && root.screenName !== ""
                && !Quickshell.screens.some(screen => screen.name === root.screenName))
                root.close();
        }
    }
    IpcHandler {
        target: "popouts"
        function open(name: string): void {
            root.openPinned(name);
        }
        function toggle(name: string): void {
            if (root.currentName === name && root.pinned && root.detachedMode === "")
                root.close();
            else
                root.openPinned(name);
        }
        function close(): void {
            root.close();
        }
        function detach(mode: string): void {
            root.detach(mode);
        }
        function current(): string {
            return root.detachedMode === "winfo" ? "winfo" : root.currentName;
        }
        function list(): string {
            return "activewindow,audio,network,wirelesspassword,bluetooth,battery,kblayout,lockstatus,traymenu";
        }
    }
}
