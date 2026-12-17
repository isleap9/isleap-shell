pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import "WallpaperOwnership.js" as WallpaperOwnership

// Wallpaper selection + scheme pipeline. Delegates awww fallback ownership to
// WallpaperAwww for the in-shell renderer and regenerates
// ~/.local/state/isleap-shell/colors.json and app themes through the isleap
// CLI scheme engine whenever the wallpaper, mode, scheme, variant or contrast
// changes. Debounced so sliders don't spawn a process per pixel, and
// serialized so runs never overlap.
Singleton {
    id: root

    readonly property string cliRunner: Quickshell.env("HOME") + "/Documents/GitHub/isleap-shell/scripts/isleap"
    readonly property string wallpaper: Config.appearance.wallpaper || ""
    readonly property string folder: {
        const configured = Config.appearance.wallpaperDir || "";
        if (configured.length > 0)
            return configured;
        return Quickshell.env("HOME") + "/Pictures/Wallpapers";
    }
    readonly property string folderUrl: WallpaperOwnership.pathToUrl(folder)
    readonly property string sourceUrl: {
        if (wallpaper.length === 0)
            return "";
        return urlFor(wallpaper);
    }
    readonly property string fileName: {
        if (wallpaper.length === 0)
            return "";
        const parts = wallpaper.split("/");
        return parts[parts.length - 1] || wallpaper;
    }
    readonly property bool animatedWallpaper: /\.(mp4|mkv|webm|mov|avi|gif)$/i.test(wallpaper)
    // Still image for small previews: static files directly, videos through the
    // CLI's cached thumbnail symlink, GIFs via their first frame.
    readonly property string thumbnailUrl: "file://" + Quickshell.env("HOME") + "/.local/state/isleap-shell/wallpaper-thumbnail"
    readonly property string previewSource: {
        if (wallpaper.length === 0)
            return "";
        if (/\.(mp4|mkv|webm|mov|avi)$/i.test(wallpaper))
            return root.thumbnailUrl;
        return root.sourceUrl;
    }

    property bool busy: false
    property bool pending: false
    property int lastExitCode: 0

    readonly property var screenEntries: {
        const screens = Quickshell.screens || [];
        const entries = [];
        for (let i = 0; i < screens.length; i++) {
            const screenName = String(screens[i].name ?? "");
            if (screenName.length === 0)
                continue;
            const background = Config.forScreen(screenName).background;
            entries.push({ name: screenName, inShell: WallpaperOwnership.inShellActive(background) });
        }
        return entries;
    }
    readonly property var fallbackOutputs: WallpaperOwnership.desiredAwwwOutputs(root.screenEntries, root.wallpaper)

    property var folderImages: []
    property bool listing: false
    property bool listPending: false
    property bool folderReady: false

    function urlFor(path: string): string {
        return WallpaperOwnership.pathToUrl(path);
    }

    function refreshFolder(): void {
        if (listProc.running) {
            root.listPending = true;
            return;
        }
        root.listing = true;
        listProc.command = ["find", root.folder, "-maxdepth", "1", "-type", "f", "-print"];
        listProc.running = true;
    }

    function toLocalPath(input): string {
        let value = String(input ?? "").trim();
        if (value.startsWith("file://")) {
            value = value.slice(7);
            try {
                value = decodeURIComponent(value);
            } catch (error) {
                // keep the raw path if it is not valid percent-encoding
            }
        }
        return value;
    }

    function setWallpaper(input): void {
        const path = toLocalPath(input);
        if (path.length === 0)
            return;
        Config.appearance.wallpaper = path;
        schedule();
    }

    function schedule(): void {
        if (root.wallpaper.length === 0)
            return;
        debounce.restart();
    }

    // Referenced from shell.qml so the pipeline starts even before the settings
    // window (or any settings page touching Wallpaper) is instantiated.
    function ensureStarted(): void {
        awww.requestSync();
        if (root.wallpaper.length > 0)
            root.schedule();
    }

    function regenerate(): void {
        const path = root.wallpaper;
        if (path.length === 0)
            return;
        if (root.busy) {
            root.pending = true;
            return;
        }
        root.pending = false;
        root.busy = true;
        matugenProc.command = [
            root.cliRunner,
            "scheme",
            "apply",
            "--quiet"
        ];
        matugenProc.running = true;
    }

    IpcHandler {
        target: "wallpaper"

        function list(): string {
            return root.folderImages.join("\n");
        }

        function get(): string {
            return root.wallpaper;
        }

        function set(path: string): void {
            root.setWallpaper(path);
        }
    }

    Component.onCompleted: {
        if (root.wallpaper.length > 0)
            root.schedule();
        root.refreshFolder();
    }

    Connections {
        target: Config.appearance

        function onWallpaperChanged() {
            root.schedule();
        }

        function onWallpaperDirChanged() {
            root.refreshFolder();
        }

        function onModeChanged() {
            root.schedule();
        }

        function onSchemeTypeChanged() {
            root.schedule();
        }

        function onSchemeNameChanged() {
            root.schedule();
        }

        function onSchemeFlavourChanged() {
            root.schedule();
        }

        function onContrastChanged() {
            root.schedule();
        }
    }

    Connections {
        target: Config.theming.apply
        function onQuickshellChanged() { root.schedule(); }
        function onHyprlandChanged() { root.schedule(); }
        function onKittyChanged() { root.schedule(); }
        function onStarshipChanged() { root.schedule(); }
        function onGtkqtChanged() { root.schedule(); }
        function onBtopChanged() { root.schedule(); }
    }

    Timer {
        id: debounce
        interval: 250
        repeat: false
        onTriggered: root.regenerate()
    }

    Process {
        id: matugenProc
        command: []
        onExited: (exitCode, exitStatus) => {
            root.lastExitCode = exitCode;
            root.busy = false;
            if (root.pending) {
                root.pending = false;
                root.regenerate();
            }
        }
    }

    Process {
        id: listProc
        command: []
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = String(this.text || "").split("\n");
                const images = lines
                    .map(line => line.trim())
                    .filter(line => line.length > 0)
                    .filter(line => /\.(png|jpe?g|webp|bmp|gif|jfif|avif|mp4|mkv|webm|mov|avi)$/i.test(line));
                images.sort((a, b) => a.localeCompare(b));
                root.folderImages = images;
            }
        }
        onExited: (exitCode, exitStatus) => {
            root.listing = false;
            root.folderReady = true;
            if (root.listPending) {
                root.listPending = false;
                root.refreshFolder();
            }
        }
    }

    WallpaperAwww {
        id: awww
        path: root.wallpaper
        outputs: root.fallbackOutputs
    }

}
