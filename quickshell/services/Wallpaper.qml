pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

// Wallpaper + scheme pipeline. Sets the wallpaper with awww (starting the
// daemon if it is not running) and regenerates ~/.local/state/isleap-shell/colors.json
// and app themes through the isleap CLI scheme engine whenever the wallpaper,
// mode, scheme, variant or contrast changes. Debounced so sliders don't spawn a
// process per pixel, and serialized so runs never overlap.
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
    readonly property string folderUrl: "file://" + encodeURI(folder)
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
    property string appliedWallpaper: ""
    property string queuedWallpaper: ""
    property int daemonAttempts: 0

    property var folderImages: []
    property bool listing: false
    property bool listPending: false
    property bool folderReady: false

    function urlFor(path: string): string {
        return "file://" + encodeURI(path);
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
        applyWallpaper(path, true);
        schedule();
    }

    function applyWallpaper(path, force): void {
        if (!path || path.length === 0)
            return;
        if (!force && path === root.appliedWallpaper)
            return;
        root.appliedWallpaper = path;
        if (/\.(mp4|mkv|webm|mov|avi|gif)$/i.test(path)) {
            root.queuedWallpaper = "";
            root.daemonAttempts = 0;
            return;
        }
        root.queuedWallpaper = path;
        if (!awwwQuery.running)
            awwwQuery.running = true;
    }

    function schedule(): void {
        if (root.wallpaper.length === 0)
            return;
        debounce.restart();
    }

    // Referenced from shell.qml so the pipeline starts even before the settings
    // window (or any settings page touching Wallpaper) is instantiated.
    function ensureStarted(): void {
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
        if (root.wallpaper.length > 0) {
            root.applyWallpaper(root.wallpaper, true);
            root.schedule();
        }
        root.refreshFolder();
    }

    Connections {
        target: Config.appearance

        function onWallpaperChanged() {
            root.applyWallpaper(root.wallpaper, false);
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

    Timer {
        id: daemonTimer
        interval: 450
        repeat: false
        onTriggered: {
            if (root.queuedWallpaper.length > 0 && !awwwQuery.running)
                awwwQuery.running = true;
        }
    }

    Process {
        id: awwwQuery
        command: ["awww", "query"]
        onExited: (exitCode, exitStatus) => {
            const path = root.queuedWallpaper;
            root.queuedWallpaper = "";
            if (path.length === 0)
                return;
            if (exitCode === 0) {
                root.daemonAttempts = 0;
                Quickshell.execDetached(["awww", "img", path]);
                return;
            }
            if (root.daemonAttempts < 3) {
                if (root.daemonAttempts === 0)
                    Quickshell.execDetached(["awww-daemon"]);
                root.daemonAttempts += 1;
                root.queuedWallpaper = path;
                daemonTimer.restart();
            }
        }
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
}
