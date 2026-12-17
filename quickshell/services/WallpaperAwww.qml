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

    property int _generation: 0
    property int _chainGeneration: 0
    property bool _running: false
    property string _action: ""
    property string _wantPath: ""
    property string _wantOutputs: ""
    property bool _ownership: false
    property string _appliedOutputs: ""
    property string _appliedPath: ""
    property int _startAttempts: 0

    function requestSync(): void {
        root._generation += 1;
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

    function _run(): void {
        root._running = true;
        root._chainGeneration = root._generation;
        root._wantOutputs = root._desiredOutputs();
        root._wantPath = root._wantOutputs.length > 0 ? root.path : "";
        root._startAttempts = 0;
        root._exec("query", ["awww", "query"]);
    }

    function _exec(action, command): void {
        root._action = action;
        cmdProc.command = command;
        cmdProc.running = true;
    }

    function _stale(): bool {
        return root._chainGeneration !== root._generation;
    }

    function _restartIfStale(): bool {
        if (!root._stale())
            return false;
        startTimer.stop();
        root._running = false;
        root._action = "";
        root._run();
        return true;
    }

    function _finish(): void {
        startTimer.stop();
        root._running = false;
        root._action = "";
        if (root._stale() && !cmdProc.running) {
            root._run();
        }
    }

    function _startDaemon(): void {
        root._ownership = false;
        root._appliedOutputs = "";
        root._appliedPath = "";
        root._startAttempts = 0;
        Quickshell.execDetached(["awww-daemon"]);
        startTimer.restart();
    }

    function _onProcessExited(exitCode): void {
        if (root._restartIfStale())
            return;
        const action = root._action;
        root._action = "";
        if (action === "query")
            root._handleQuery(exitCode === 0);
        else if (action === "kill")
            root._handleKill();
        else if (action === "img")
            root._handleImg(exitCode);
        else if (action === "start-query")
            root._handleStartQuery(exitCode === 0);
        else
            root._finish();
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
            root._exec("img", ["awww", "img", "--outputs", root._wantOutputs, root._wantPath]);
            return;
        }
        root._finish();
    }

    function _handleKill(): void {
        root._ownership = false;
        root._appliedOutputs = "";
        root._appliedPath = "";
        if (root._wantPath.length === 0) {
            root._finish();
            return;
        }
        root._startDaemon();
    }

    function _handleImg(exitCode): void {
        if (exitCode === 0) {
            root._ownership = true;
            root._appliedOutputs = root._wantOutputs;
            root._appliedPath = root._wantPath;
        } else {
            root._ownership = false;
            root._appliedOutputs = "";
            root._appliedPath = "";
        }
        root._finish();
    }

    function _pollStart(): void {
        if (root._restartIfStale())
            return;
        if (cmdProc.running)
            return;
        if (root._startAttempts >= 10) {
            root._ownership = false;
            root._appliedOutputs = "";
            root._appliedPath = "";
            root._finish();
            return;
        }
        root._startAttempts += 1;
        root._exec("start-query", ["awww", "query"]);
    }

    function _handleStartQuery(running): void {
        if (!running)
            return;
        startTimer.stop();
        root._ownership = true;
        root._exec("img", ["awww", "img", "--outputs", root._wantOutputs, root._wantPath]);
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
