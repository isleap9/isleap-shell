pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import "WallpaperOwnership.js" as WallpaperOwnership

// Wallpaper library for the launcher's wallpaper grid. Lists images in
// Config.launcher.wallpapers.dir, applies a chosen image through Wallpaper.qml
// (in-shell renderer/fallback + CLI scheme palette) and asks Matugen for a
// cheap dry-run 4-color preview that is cached per image.
Singleton {
    id: root

    readonly property string home: Quickshell.env("HOME")
    readonly property string folder: {
        const dir = Config.launcher.wallpapers.dir || "~/Pictures/walls";
        if (dir === "~")
            return root.home;
        if (dir.startsWith("~/"))
            return root.home + dir.slice(1);
        return dir;
    }
    readonly property string folderUrl: WallpaperOwnership.pathToUrl(root.folder)

    property var images: []
    property bool listing: false
    property bool listPending: false
    property bool ready: false

    property var paletteCache: ({})
    property string previewPath: ""
    property var previewColors: []
    property bool previewLoading: false
    property string previewWanted: ""
    property string previewRunning: ""

    function urlFor(path: string): string {
        return WallpaperOwnership.pathToUrl(path);
    }

    function baseName(path: string): string {
        const parts = String(path || "").split("/");
        const file = parts[parts.length - 1] || String(path || "");
        return file.replace(/\.[^.]+$/, "");
    }

    function toLocalPath(input): string {
        let value = String(input ?? "").trim();
        if (value.startsWith("file://")) {
            value = value.slice(7);
            try {
                value = decodeURIComponent(value);
            } catch (error) {
                // keep the raw path when it is not valid percent-encoding
            }
        }
        return value;
    }

    function refresh(): void {
        if (listProc.running) {
            root.listPending = true;
            return;
        }
        root.listing = true;
        listProc.command = ["find", root.folder, "-maxdepth", "1", "-type", "f", "-print"];
        listProc.running = true;
    }

    function apply(path: string): void {
        if (!path || path.length === 0)
            return;
        Wallpaper.setWallpaper(path);
    }

    function applyRandom(): void {
        const count = root.images.length;
        if (count === 0)
            return;
        root.apply(root.images[Math.floor(Math.random() * count)]);
    }

    function requestPalette(path: string): void {
        if (!path || path.length === 0) {
            root.previewPath = "";
            root.previewColors = [];
            root.previewLoading = false;
            root.previewWanted = "";
            return;
        }
        if (root.previewPath === path && (root.previewColors.length > 0 || root.previewLoading))
            return;
        root.previewPath = path;
        const cached = root.paletteCache[path];
        if (cached && cached.length === 4) {
            root.previewColors = cached;
            root.previewLoading = false;
            root.previewWanted = "";
            return;
        }
        root.previewColors = [];
        root.previewLoading = true;
        root.previewWanted = path;
        previewDebounce.restart();
    }

    function runPreview(): void {
        const path = root.previewWanted;
        if (!path)
            return;
        if (previewProc.running)
            return;
        root.previewWanted = "";
        const cached = root.paletteCache[path];
        if (cached && cached.length === 4) {
            if (root.previewPath === path) {
                root.previewColors = cached;
                root.previewLoading = false;
            }
            return;
        }
        root.previewRunning = path;
        previewProc.command = [
            "matugen", "image", path,
            "--dry-run", "--json", "hex",
            "--mode", Config.appearance.mode || "dark",
            "--type", Config.appearance.schemeType || "scheme-tonal-spot",
            "--contrast", Number(Config.appearance.contrast ?? 0).toFixed(2),
            "--source-color-index", "0",
            "--quiet"
        ];
        previewProc.running = true;
    }

    function parsePreview(text: string): var {
        try {
            const parsed = JSON.parse(text);
            const colors = parsed && parsed.colors ? parsed.colors : null;
            if (!colors)
                return [];
            const roles = ["primary", "secondary", "tertiary", "primary_container"];
            const list = [];
            for (const role of roles) {
                const entry = colors[role];
                if (!entry)
                    continue;
                const value = entry.default?.color ?? entry.dark?.color ?? entry.light?.color ?? "";
                if (typeof value === "string" && value.length > 0)
                    list.push(value);
            }
            return list.length === 4 ? list : [];
        } catch (error) {
            return [];
        }
    }

    function clearPreviewCache(): void {
        root.paletteCache = ({});
        root.previewPath = "";
        root.previewColors = [];
        root.previewLoading = false;
        root.previewWanted = "";
    }

    Component.onCompleted: root.refresh()

    Connections {
        target: Config.launcher.wallpapers
        function onDirChanged() { root.refresh(); }
    }

    Connections {
        target: Config.appearance
        function onModeChanged() { root.clearPreviewCache(); }
        function onSchemeTypeChanged() { root.clearPreviewCache(); }
        function onContrastChanged() { root.clearPreviewCache(); }
    }

    Timer {
        id: previewDebounce
        interval: 120
        repeat: false
        onTriggered: root.runPreview()
    }

    Process {
        id: listProc
        command: []
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = String(this.text || "").split("\n");
                const found = lines
                    .map(line => line.trim())
                    .filter(line => line.length > 0)
                    .filter(line => /\.(png|jpe?g|webp|bmp|gif|jfif|avif)$/i.test(line));
                found.sort((a, b) => root.baseName(a).localeCompare(root.baseName(b)));
                root.images = found;
            }
        }
        onExited: (exitCode, exitStatus) => {
            root.listing = false;
            root.ready = true;
            if (root.listPending) {
                root.listPending = false;
                root.refresh();
            }
        }
    }

    Process {
        id: previewProc
        command: []
        property string lastOutput: ""
        stdout: StdioCollector {
            onStreamFinished: previewProc.lastOutput = String(this.text || "")
        }
        onExited: (exitCode, exitStatus) => {
            const requested = root.previewRunning;
            root.previewRunning = "";
            if (exitCode === 0) {
                const colors = root.parsePreview(previewProc.lastOutput);
                if (colors.length === 4 && requested.length > 0) {
                    const cache = Object.assign({}, root.paletteCache);
                    cache[requested] = colors;
                    root.paletteCache = cache;
                    if (root.previewPath === requested) {
                        root.previewColors = colors;
                        root.previewLoading = false;
                    }
                } else if (root.previewPath === requested) {
                    root.previewLoading = false;
                }
            } else if (root.previewPath === requested) {
                root.previewLoading = false;
            }
            previewProc.lastOutput = "";
            if (root.previewWanted.length > 0)
                root.runPreview();
        }
    }
}
