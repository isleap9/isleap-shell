import QtQuick
import Quickshell
import Quickshell.Io
import "WallpaperOwnership.js" as WallpaperOwnership

// Serialized awww fallback coordinator for the in-shell wallpaper engine.
// Desired state is either empty (stop/do not start the daemon so no same-layer
// surface can cover the shell) or a still image scoped to fallback outputs.
Scope {
    id: root

    property string path: ""
    property var outputs: []

    property bool _running: false
    property bool _pending: false
    property string _action: ""
    property bool _ownership: false
    property string _appliedOutputs: ""
    property string _appliedPath: ""
    property int _startAttempts: 0
    property string _wantPath: ""
    property string _wantOutputs: ""
    property string _actionOutputs: ""
    property string _actionPath: ""

    function requestSync(): void {
        root._pending = true;
        if (root._running)
            return;
        root._run();
    }

    function _desiredOutputs(): string {
        if (WallpaperOwnership.mediaKind(root.path) !== "image")
            return "";
        const result = [];
        const list = root.outputs ?? [];
        for (let i = 0; i < list.length; i++) {
            const name = String(list[i] ?? "").trim();
            if (name.length > 0 && result.indexOf(name) === -1)
                result.push(name);
        }
        return result.join(",");
    }

    function _adsorbDesired(): void {
        const outputs = root._desiredOutputs();
        root._wantOutputs = outputs;
        root._wantPath = outputs.length > 0 ? root.path : "";
        root._pending = false;
    }

    function _resync(): bool {
        const outputs = root._desiredOutputs();
        const path = outputs.length > 0 ? root.path : "";
        if (outputs === root._wantOutputs && path === root._wantPath)
            return false;
        root._adsorbDesired();
        root._startAttempts = 0;
        root._exec("query", ["awww", "query"]);
        return true;
    }

    function _run(): void {
        root._running = true;
        root._adsorbDesired();
        root._startAttempts = 0;
        root._exec("query", ["awww", "query"]);
    }

    function _exec(action, command): void {
        root._action = action;
        cmdProc.command = command;
        cmdProc.running = true;
    }

    function _startImg(outputs, path): void {
        root._actionOutputs = outputs;
        root._actionPath = path;
        root._exec("img", ["awww", "img", "--outputs", outputs, path]);
    }

    function _startDaemon(): void {
        root._ownership = false;
        root._appliedOutputs = "";
        root._appliedPath = "";
        root._startAttempts = 0;
        Quickshell.execDetached(["awww-daemon"]);
        startTimer.restart();
    }

    function _finish(): void {
        startTimer.stop();
        root._running = false;
        root._action = "";
        root._pending = false;
    }

    function _onProcessExited(exitCode): void {
        const action = root._action;
        root._action = "";
        if (action === "img") {
            root._handleImg(exitCode);
        } else if (action === "kill") {
            root._handleKill();
        } else if (action === "start-query") {
            root._handleStartQuery(exitCode === 0);
        } else if (action === "query") {
            if (!root._resync())
                root._handleQuery(exitCode === 0);
        } else {
            root._finish();
        }
    }

    function _handleQuery(running): void {
        if (root._wantPath.length === 0) {
            if (running) {
                root._exec("kill", ["awww", "kill"]);
            } else {
                root._ownership = false;
                root._appliedOutputs = "";
                root._appliedPath = "";
                root._finish();
            }
            return;
        }
        if (!running) {
            root._startDaemon();
            return;
        }
        if (!root._ownership || root._wantOutputs !== root._appliedOutputs) {
            root._exec("kill", ["awww", "kill"]);
            return;
        }
        if (root._wantPath !== root._appliedPath) {
            root._startImg(root._wantOutputs, root._wantPath);
            return;
        }
        root._finish();
    }

    function _handleKill(): void {
        root._ownership = false;
        root._appliedOutputs = "";
        root._appliedPath = "";
        if (root._resync())
            return;
        if (root._wantPath.length === 0) {
            root._finish();
            return;
        }
        root._startDaemon();
    }

    function _handleImg(exitCode): void {
        const ok = exitCode === 0;
        root._ownership = ok;
        root._appliedOutputs = ok ? root._actionOutputs : "";
        root._appliedPath = ok ? root._actionPath : "";
        if (root._resync())
            return;
        root._finish();
    }

    function _handleStartQuery(running): void {
        if (!running)
            return;
        startTimer.stop();
        root._ownership = true;
        root._appliedOutputs = "";
        root._appliedPath = "";
        root._adsorbDesired();
        if (root._wantPath.length === 0) {
            root._exec("kill", ["awww", "kill"]);
            return;
        }
        root._startImg(root._wantOutputs, root._wantPath);
    }

    function _pollStart(): void {
        if (cmdProc.running)
            return;
        if (root._startAttempts >= 10) {
            startTimer.stop();
            root._ownership = false;
            root._appliedOutputs = "";
            root._appliedPath = "";
            root._pending = false;
            root._finish();
            return;
        }
        root._startAttempts += 1;
        root._exec("start-query", ["awww", "query"]);
    }

    onPathChanged: root.requestSync()
    onOutputsChanged: root.requestSync()
    Component.onCompleted: root.requestSync()

    Process {
        id: cmdProc
        command: []
        onExited: (exitCode, exitStatus) => root._onProcessExited(exitCode)
    }

    Timer {
        id: startTimer
        interval: 200
        repeat: true
        running: false
        onTriggered: root._pollStart()
    }
}
