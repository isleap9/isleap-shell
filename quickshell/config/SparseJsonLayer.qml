import QtQuick
import Quickshell
import Quickshell.Io

// One sparse JSON overlay file (per-monitor config/tokens or global tokens).
// Missing file -> {}, malformed root -> loadError and writes refused; valid
// files watch for changes and carry only explicitly overridden keys.
Scope {
    id: root

    property string path: ""
    property var overrides: ({})
    readonly property string loadError: root._loadError
    readonly property bool loaded: root._loaded

    property string _loadError: ""
    property bool _loaded: false
    property string _diskText: ""
    property string _lastWritten: ""
    property string _pendingText: ""
    property bool _dirty: false
    property bool _preloadWrite: false
    property bool _dirReady: false

    function _plain(value): bool {
        return value !== null && typeof value === "object" && !Array.isArray(value);
    }

    function _errorText(error): string {
        try {
            return String(FileViewError.toString(error));
        } catch (e) {
            return String(error);
        }
    }

    function _apply(value): void {
        const current = root._plain(root.overrides) ? root.overrides : {};
        if (JSON.stringify(value) !== JSON.stringify(current))
            root.overrides = value;
    }

    function _mergePending(disk, pending): var {
        if (!root._plain(disk))
            return pending;
        if (!root._plain(pending))
            return disk;
        const out = {};
        for (const key in disk)
            out[key] = disk[key];
        for (const key in pending) {
            if (root._plain(disk[key]) && root._plain(pending[key]))
                out[key] = root._mergePending(disk[key], pending[key]);
            else
                out[key] = pending[key];
        }
        return out;
    }

    function readFile(): void {
        if (root.path.length === 0) {
            if (!root._preloadWrite && !root._dirty)
                root._apply({});
            root._loadError = "";
            root._loaded = true;
            root._preloadWrite = false;
            root._dirty = false;
            root._pendingText = "";
            root._diskText = "";
            return;
        }
        const text = fileView.text();
        const firstLoad = !root._loaded;
        const pending = firstLoad && root._preloadWrite;
        root._loaded = true;
        root._diskText = text;
        root._preloadWrite = false;
        if (text.trim().length === 0) {
            root._loadError = "";
            if (pending) {
                root._dirty = true;
                writeTimer.restart();
            } else if (!root._dirty) {
                root._apply({});
            }
            return;
        }
        let parsed;
        try {
            parsed = JSON.parse(text);
        } catch (error) {
            root.overrides = {};
            root._loadError = "invalid json";
            root._dirty = false;
            root._pendingText = "";
            return;
        }
        if (!root._plain(parsed)) {
            root.overrides = {};
            root._loadError = "expected object root";
            root._dirty = false;
            root._pendingText = "";
            return;
        }
        root._loadError = "";
        if (pending) {
            root._apply(root._mergePending(parsed, root._plain(root.overrides) ? root.overrides : {}));
            root._dirty = true;
            writeTimer.restart();
            return;
        }
        if (root._dirty) {
            writeTimer.restart();
            return;
        }
        root._apply(parsed);
    }

    function handleLoadFailed(error): void {
        const firstLoad = !root._loaded;
        root._loaded = true;
        root._diskText = "";
        if (root.path.length === 0 || error === FileViewError.FileNotFound) {
            root._loadError = "";
            if (firstLoad && root._preloadWrite) {
                root._preloadWrite = false;
                root._dirty = true;
                writeTimer.restart();
            } else if (!root._dirty) {
                root._apply({});
            }
        } else {
            root.overrides = {};
            root._loadError = root._errorText(error);
            root._preloadWrite = false;
            root._dirty = false;
            root._pendingText = "";
        }
    }

    function handleSaveFailed(error): void {
        root._lastWritten = "";
        root._loadError = "write failed: " + root._errorText(error);
        root._dirty = false;
        root._pendingText = "";
    }

    function writeOverrides(next): void {
        if (root._loadError.length > 0)
            return;
        const value = root._plain(next) ? next : {};
        root._apply(value);
        root._dirty = true;
        if (!root._loaded)
            root._preloadWrite = true;
        writeTimer.restart();
    }

    function clear(): void {
        root.writeOverrides({});
    }

    function flush(): void {
        if (root._loadError.length > 0 || root.path.length === 0)
            return;
        if (!root._loaded) {
            if (root._dirty)
                writeTimer.restart();
            return;
        }
        if (!root._dirty)
            return;
        const value = root._plain(root.overrides) ? root.overrides : {};
        root._pendingText = JSON.stringify(value, null, 2) + "\n";
        const slash = root.path.lastIndexOf("/");
        const dir = slash > 0 ? root.path.slice(0, slash) : "";
        if (dir.length > 0 && !root._dirReady) {
            if (mkdirProc.running)
                return;
            mkdirProc.command = ["mkdir", "-p", dir];
            mkdirProc.running = true;
            return;
        }
        root.writePending();
    }

    function writePending(): void {
        if (root._loadError.length > 0 || !root._loaded || !root._dirty)
            return;
        const value = root._plain(root.overrides) ? root.overrides : {};
        const text = JSON.stringify(value, null, 2) + "\n";
        if (text === root._diskText) {
            root._dirty = false;
            root._pendingText = "";
            return;
        }
        root._pendingText = text;
        root._dirty = false;
        root._lastWritten = text;
        fileView.setText(text);
    }

    FileView {
        id: fileView
        path: root.path
        watchChanges: true
        blockLoading: true
        printErrors: false
        atomicWrites: true

        onFileChanged: reload()
        onLoaded: root.readFile()
        onLoadFailed: error => root.handleLoadFailed(error)
        onSaved: reload()
        onSaveFailed: error => root.handleSaveFailed(error)
    }

    Timer {
        id: writeTimer
        interval: 100
        repeat: false
        onTriggered: root.flush()
    }

    Process {
        id: mkdirProc
        command: []
        onExited: (exitCode, exitStatus) => {
            if (exitCode === 0) {
                root._dirReady = true;
                root.flush();
            } else {
                root._pendingText = "";
                root._dirty = false;
                root._loadError = "failed to create directory";
            }
        }
    }
}
