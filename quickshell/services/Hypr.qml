pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

// Hyprland workspaces, monitors and the active window.
Singleton {
    id: root

    // Initial seed for the active window: Quickshell's activeToplevel stays
    // null until the first activewindow event after startup.
    property string activeAddress: ""

    readonly property HyprlandWorkspace focusedWorkspace: Hyprland.focusedWorkspace
    readonly property HyprlandMonitor focusedMonitor: Hyprland.focusedMonitor
    readonly property var workspaces: Hyprland.workspaces
    readonly property var monitors: Hyprland.monitors

    readonly property HyprlandToplevel activeToplevel: {
        if (activeAddress) {
            const match = Hyprland.toplevels.values.find(toplevel => toplevel.address === activeAddress);
            if (match)
                return match;
        }
        return Hyprland.activeToplevel;
    }

    readonly property string activeAppId: {
        const toplevel = activeToplevel;
        if (!toplevel)
            return "";
        return toplevel.wayland?.appId || toplevel.lastIpcObject?.class || "";
    }

    readonly property string activeTitle: activeToplevel?.title ?? ""

    readonly property var activeEntry: {
        // Desktop entries load asynchronously; touch the model so this binding
        // re-evaluates once the index is populated.
        const loadedCount = DesktopEntries.applications.values.length;
        const id = activeAppId;
        if (!id || loadedCount === 0)
            return null;
        return DesktopEntries.heuristicLookup(id) || DesktopEntries.byId(id) || null;
    }

    readonly property string activeAppName: activeEntry?.name || activeAppId
    readonly property string activeIcon: activeEntry?.icon || ""

    function normalizeAddress(address): string {
        const value = String(address ?? "").trim();
        return value.startsWith("0x") ? value.slice(2) : value;
    }

    function monitorFor(screen): HyprlandMonitor {
        return screen ? Hyprland.monitorFor(screen) : null;
    }

    function workspaceById(id: int): var {
        const workspaces = Hyprland.workspaces?.values ?? [];
        for (const workspace of workspaces) {
            if (workspace && workspace.id === id)
                return workspace;
        }
        return null;
    }

    function toplevelsForWorkspace(id: int): var {
        const workspace = workspaceById(id);
        if (!workspace)
            return [];
        return workspace.toplevels?.values ?? [];
    }

    function isWorkspaceOccupied(id: int): bool {
        return toplevelsForWorkspace(id).length > 0;
    }

    function toplevelAppId(toplevel): string {
        if (!toplevel)
            return "";
        return toplevel.wayland?.appId || toplevel.lastIpcObject?.class || "";
    }

    function appIconForId(appId: string): string {
        if (!appId)
            return "";
        // Accessing the model keeps bindings live while desktop entries load.
        const count = DesktopEntries.applications.values.length;
        if (count === 0)
            return "";
        const entry = DesktopEntries.heuristicLookup(appId) || DesktopEntries.byId(appId) || null;
        return entry?.icon || "";
    }

    function workspaceIdFor(screen): int {
        const monitor = monitorFor(screen);
        return monitor?.activeWorkspace?.id ?? focusedWorkspace?.id ?? 1;
    }

    function focusWorkspace(ws): void {
        Hyprland.dispatch(`hl.dsp.focus({ workspace = "${String(ws)}" })`);
    }

    function cycleWorkspace(delta: int, count: int, screen): void {
        const total = Math.max(1, count);
        const current = workspaceIdFor(screen);
        const next = ((current - 1 + delta) % total + total) % total + 1;
        focusWorkspace(next);
    }

    function dispatch(request: string): void {
        Hyprland.dispatch(request);
    }

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name === "activewindowv2")
                root.activeAddress = root.normalizeAddress(event.data);
        }
    }

    Process {
        id: activeWindowProbe
        running: true
        command: ["hyprctl", "activewindow", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const data = JSON.parse(this.text || "{}");
                    root.activeAddress = root.normalizeAddress(data.address);
                } catch (error) {
                    // hyprctl unavailable or unexpected output; keep listening.
                }
            }
        }
    }
}
