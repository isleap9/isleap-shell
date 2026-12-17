pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

// Registry of open file manager windows plus the cross-window file clipboard.
// Each window owns its own navigation state (see filemanager/FileManagerController.qml);
// this singleton only creates/destroys windows and implements the IPC target
// used by the SUPER + E bind (`qs ipc call files launch`).
Singleton {
    id: root

    readonly property string home: Quickshell.env("HOME") || "/"
    readonly property string helperPath: Quickshell.shellPath("scripts/fm-helper.py")

    // [{ key, path }] consumed by Variants in shell.qml; every entry becomes
    // one FileManagerWindow instance. A new entry is appended for each launch.
    property var windows: []
    property int nextKey: 1

    readonly property bool opened: root.windows.length > 0
    readonly property int count: root.windows.length

    // Shared copy/cut clipboard: paths plus whether the next paste moves them.
    property var clipboardPaths: []
    property bool clipboardCut: false

    function expandPath(input: string): string {
        let value = String(input ?? "").trim();
        if (value.length === 0 || value === "~")
            return root.home;
        if (value.startsWith("~/"))
            return root.home + value.slice(1);
        if (!value.startsWith("/"))
            return root.home + "/" + value;
        return value;
    }

    function startFolder(): string {
        const dir = Config.fileManager.startDir;
        return root.expandPath(dir && dir.length > 0 ? dir : "~");
    }

    // Always opens a fresh window, even when one or more are already open.
    function launch(path: string): void {
        const target = (path && String(path).trim().length > 0)
            ? root.expandPath(path)
            : root.startFolder();
        const next = root.windows.slice();
        next.push({ key: root.nextKey, path: target });
        root.nextKey += 1;
        root.windows = next;
    }

    function toggle(): void {
        if (root.windows.length > 0)
            root.closeAll();
        else
            root.launch("");
    }

    function closeAll(): void {
        if (root.windows.length > 0)
            root.windows = [];
    }

    function closeWindow(key: int): void {
        const next = root.windows.filter(item => item.key !== key);
        if (next.length !== root.windows.length)
            root.windows = next;
    }

    function setClipboard(paths: var, cut: bool): void {
        root.clipboardPaths = (paths ?? []).slice();
        root.clipboardCut = !!cut;
    }

    function clearClipboard(): void {
        root.clipboardPaths = [];
        root.clipboardCut = false;
    }

    function isCut(path: string): bool {
        return root.clipboardCut && root.clipboardPaths.indexOf(path) !== -1;
    }

    IpcHandler {
        target: "files"

        // SUPER + E: one new window per call.
        function launch(): void {
            root.launch("");
        }

        function launchPath(path: string): void {
            root.launch(path);
        }

        function openPath(path: string): void {
            root.launch(path);
        }

        function toggle(): void {
            root.toggle();
        }

        function close(): void {
            root.closeAll();
        }

        function isOpen(): bool {
            return root.opened;
        }

        function count(): int {
            return root.count;
        }
    }
}
