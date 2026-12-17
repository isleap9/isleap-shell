pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import "HyprOptions.js" as HyprOptions

// Hyprland workspaces, monitors and the active window.
Singleton {
    id: root

    signal configReloaded()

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

    // Freedesktop main categories -> Material Symbols ligatures, used for the
    // monochrome window icons on workspaces (Caelestia-style).
    readonly property var categoryIcons: ({
        WebBrowser: "web",
        Printing: "print",
        Security: "security",
        Network: "chat",
        Archiving: "archive",
        Compression: "archive",
        Development: "code",
        IDE: "code",
        TextEditor: "edit_note",
        Audio: "music_note",
        Music: "music_note",
        Player: "music_note",
        Recorder: "mic",
        Game: "sports_esports",
        FileTools: "files",
        FileManager: "files",
        Filesystem: "files",
        FileTransfer: "files",
        Settings: "settings",
        DesktopSettings: "settings",
        HardwareSettings: "settings",
        TerminalEmulator: "terminal",
        ConsoleOnly: "terminal",
        Utility: "build",
        Monitor: "monitor_heart",
        Midi: "graphic_eq",
        Mixer: "graphic_eq",
        AudioVideoEditing: "video_settings",
        AudioVideo: "music_video",
        Video: "videocam",
        Building: "construction",
        Graphics: "photo_library",
        "2DGraphics": "photo_library",
        RasterGraphics: "photo_library",
        TV: "tv",
        System: "host",
        Office: "content_paste"
    })

    readonly property var appIconRules: [
        [["steam"], "sports_esports"],
        [["spotify", "music", "audacious", "rhythmbox", "elisa"], "music_note"],
        [["chrom", "firefox", "brave", "vivaldi", "zen", "edge"], "web"],
        [["code", "codium", "nvim", "neovim", "vim", "emacs", "zed", "sublime"], "code"],
        [["kitty", "alacritty", "wezterm", "foot", "konsole", "terminal", "ghostty"], "terminal"],
        [["nautilus", "dolphin", "thunar", "nemo", "files"], "files"],
        [["discord", "slack", "telegram", "signal", "whatsapp", "element"], "chat"],
        [["obs", "vlc", "mpv", "celluloid", "youtube"], "videocam"],
        [["gimp", "krita", "inkscape", "blender", "krita", "photoshop"], "photo_library"],
        [["libreoffice", "onlyoffice", "writer", "calc", "impress"], "content_paste"],
        [["arch-update", "pamac", "package", "software"], "system_update_alt"],
        [["quickshell", "settings", "control"], "settings"]
    ]

    function appCategoryIcon(appId: string): string {
        const id = String(appId ?? "").toLowerCase();
        // Touch the desktop entry model so bindings update once it loads.
        const count = DesktopEntries.applications.values.length;
        const entry = count > 0
            ? (DesktopEntries.heuristicLookup(appId) || DesktopEntries.byId(appId) || null)
            : null;
        const categories = entry?.categories ?? [];
        for (const key of Object.keys(root.categoryIcons)) {
            if (categories.includes(key))
                return root.categoryIcons[key];
        }
        for (const rule of root.appIconRules) {
            if (rule[0].some(needle => id.includes(needle)))
                return rule[1];
        }
        return "terminal";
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

    function applyOptions(options): void {
        const batch = HyprOptions.buildBatch(options);
        if (batch.length > 0)
            Quickshell.execDetached(["hyprctl", "--batch", batch]);
    }

    function reloadConfig(): void {
        Quickshell.execDetached(["hyprctl", "reload"]);
    }

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name === "activewindowv2")
                root.activeAddress = root.normalizeAddress(event.data);
            else if (event.name === "configreloaded")
                root.configReloaded();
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
