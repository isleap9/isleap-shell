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
    property string _lastWritten: ""
    property string _pendingText: ""
    property bool _dirReady: false

    function _plain(value): bool {
        return value !== null && typeof value === "object" && !Array.isArray(value);
    }

    function readFile(): void {
        if (root.path.length === 0) {
            root.overrides = {};
            root._loadError = "";
            root._loaded = true;
            return;
        }
        const text = fileView.text();
        if (text === root._lastWritten) {
            root._loaded = true;
            return;
        }
        if (text.trim().length === 0) {
            root.overrides = {};
            root._loadError = "";
            root._loaded = true;
            return;
        }
        let parsed;
        try {
            parsed = JSON.parse(text);
        } catch (error) {
            root.overrides = {};
            root._loadError = "invalid json";
            root._loaded = true;
            return;
        }
        if (!root._plain(parsed)) {
            root.overrides = {};
            root._loadError = "expected object root";
            root._loaded = true;
            return;
        }
        root._loadError = "";
        const current = root._plain(root.overrides) ? root.overrides : {};
        if (JSON.stringify(parsed) !== JSON.stringify(current))
            root.overrides = parsed;
        root._loaded = true;
    }

    function handleLoadFailed(error): void {
        if (root.path.length === 0 || error === FileViewError.FileNotFound) {
            root.overrides = {};
            root._loadError = "";
        } else {
            root.overrides = {};
            root._loadError = String(error);
        }
        root._loaded = true;
    }

    function writeOverrides(next): void {
        if (root._loadError.length > 0)
            return;
        const value = root._plain(next) ? next : {};
        const current = root._plain(root.overrides) ? root.overrides : {};
        if (JSON.stringify(value) !== JSON.stringify(current))
            root.overrides = value;
        writeTimer.restart();
    }

    function clear(): void {
        root.writeOverrides({});
    }

    function flush(): void {
        if (root._loadError.length > 0 || root.path.length === 0)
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
        if (root._pendingText.length === 0)
            return;
        if (root._pendingText === root._lastWritten) {
            root._pendingText = "";
            return;
        }
        const text = root._pendingText;
        root._pendingText = "";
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
                root.writePending();
            }
        }
    }
}
