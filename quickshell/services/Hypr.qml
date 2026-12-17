pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import qs.config
import "HyprOptions.js" as HyprOptions
import "HyprDispatch.js" as Dispatch
import "IconRules.js" as IconRules
import "WorkspaceFormat.js" as WsFormat

// Hyprland workspaces, monitors and the active window.
Singleton {
    id: root

    signal configReloaded()

    // Initial seed for the active window: Quickshell's activeToplevel stays
    // null until the first activewindow event after startup.
    property string activeAddress: ""

    // Mirrors Hyprland's decoration:rounding so shell windows match tiled
    // window corners. Falls back to the setup's value until hyprctl answers.
    property int windowRounding: 15

    readonly property HyprlandWorkspace focusedWorkspace: Hyprland.focusedWorkspace
    readonly property HyprlandMonitor focusedMonitor: Hyprland.focusedMonitor
    readonly property var workspaces: Hyprland.workspaces
    readonly property var monitors: Hyprland.monitors
    readonly property var toplevels: Hyprland.toplevels
    readonly property int activeWsNumber: Math.max(0, Number(focusedWorkspace?.address ?? focusedWorkspace?.id ?? 0) || 0)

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
        return Dispatch.normalizeAddress(address);
    }

    function isSpecialWorkspace(ws): bool {
        return !!(ws && ws.lastIpcObject && ws.lastIpcObject.type === "special");
    }

    function trimWsName(name): string {
        const value = String(name ?? "");
        return value.startsWith("special:") ? value.slice("special:".length) : value;
    }

    function isToplevelIgnored(toplevel, ignoredTags): bool {
        if (!toplevel)
            return true;
        return WsFormat.isIgnoredToplevel(toplevel.lastIpcObject, ignoredTags ?? []);
    }

    function toplevelsForWs(address, ignoredTags): var {
        if (!address)
            return [];
        const list = Hyprland.toplevels?.values ?? [];
        return list.filter(toplevel => toplevel && toplevel.workspace?.address === address
            && !root.isToplevelIgnored(toplevel, ignoredTags ?? []));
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

    function workspaceByAddress(address: string): var {
        if (!address)
            return null;
        const workspaces = Hyprland.workspaces?.values ?? [];
        return workspaces.find(workspace => workspace && workspace.address === address) ?? null;
    }

    function specialWorkspaceFor(monitor): var {
        return workspaceByAddress(monitor?.lastIpcObject?.specialWorkspace?.address ?? "");
    }

    function toplevelsForWorkspace(id: int): var {
        const workspace = workspaceById(id);
        if (!workspace)
            return [];
        return workspace.toplevels?.values ?? [];
    }

    function hasFullscreenWindowOnWs(workspace): bool {
        return (workspace?.toplevels?.values ?? []).some(toplevel => (toplevel?.lastIpcObject?.fullscreen ?? 0) > 1);
    }

    function hasFullscreenWindow(monitor): bool {
        const special = specialWorkspaceFor(monitor);
        return special
            ? hasFullscreenWindowOnWs(special)
            : hasFullscreenWindowOnWs(monitor?.activeWorkspace);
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

    function appCategoryIcon(appId: string): string {
        // Touch the desktop entry model so bindings update once it loads.
        const count = DesktopEntries.applications.values.length;
        const entry = count > 0
            ? (DesktopEntries.heuristicLookup(appId) || DesktopEntries.byId(appId) || null)
            : null;
        return IconRules.categoryIcon(appId, entry?.categories ?? [], Config.bar.workspaces.windowIcons ?? [], "terminal");
    }

    function workspaceIdFor(screen): int {
        const monitor = monitorFor(screen);
        return monitor?.activeWorkspace?.id ?? focusedWorkspace?.id ?? 1;
    }

    function focusWorkspace(ws): void {
        Hyprland.dispatch(Dispatch.focusWorkspace(ws));
    }

    function toggleSpecial(name): void {
        Hyprland.dispatch(Dispatch.toggleSpecial(name));
    }

    function moveWindowToWorkspace(address, ws, follow): void {
        Hyprland.dispatch(Dispatch.moveWindowToWorkspace(address, ws, follow === undefined ? true : follow));
    }

    function toggleWindowFloat(address): void {
        Hyprland.dispatch(Dispatch.toggleWindowFloat(address));
    }

    function toggleWindowPin(address): void {
        Hyprland.dispatch(Dispatch.toggleWindowPin(address));
    }

    function killWindow(address): void {
        Hyprland.dispatch(Dispatch.killWindow(address));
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

    function applyOptions(options): void {
        const batch = HyprOptions.buildBatch(options);
        if (batch.length > 0)
            Quickshell.execDetached(["hyprctl", "--batch", batch]);
    }

    function reloadConfig(): void {
        Quickshell.execDetached(["hyprctl", "reload"]);
    }

    function refreshWindowRounding(): void {
        if (roundingProbe.running)
            return;
        roundingProbe.running = true;
    }

    Component.onCompleted: refreshWindowRounding()

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name === "activewindowv2")
                root.activeAddress = root.normalizeAddress(event.data);
            else if (event.name === "configreloaded") {
                root.configReloaded();
                root.refreshWindowRounding();
            }
        }
    }

    Process {
        id: roundingProbe
        command: ["hyprctl", "getoption", "decoration:rounding", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const data = JSON.parse(this.text || "{}");
                    if (typeof data.int === "number" && Number.isFinite(data.int))
                        root.windowRounding = Math.max(0, Math.round(data.int));
                } catch (error) {
                    // hyprctl unavailable or unexpected output; keep fallback.
                }
            }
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
