pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import "CavaParse.js" as CavaParse
import "ToolCheck.js" as Tools

// Audio-reactive cava bars for the visualiser. Runs the cava CLI in raw
// output mode only while at least one consumer has acquired it.
Singleton {
    id: root

    readonly property string stateDir: Quickshell.env("HOME") + "/.local/state/isleap-shell"
    readonly property string configPath: root.stateDir + "/cava-raw.conf"
    readonly property int bars: Math.max(1, Config.services.visualiserBars || 60)
    readonly property bool running: proc.running

    property bool available: true
    property var values: root.zeroValues()
    property list<string> owners: []

    property bool _dirReady: false
    property bool _stopping: false
    property bool _cavaFound: false

    readonly property string configText: [
        "[general]",
        "bars = " + root.bars,
        "framerate = 30",
        "[input]",
        "method = pulse",
        "source = auto",
        "[output]",
        "method = raw",
        "raw_target = /dev/stdout",
        "data_format = ascii",
        "ascii_max_range = 100",
        "bar_delimiter = 59",
        "frame_delimiter = 10",
        ""
    ].join("\n")

    function zeroValues(): var {
        const out = [];
        for (let i = 0; i < root.bars; i++)
            out.push(0);
        return out;
    }

    function acquire(owner): void {
        if (root.owners.indexOf(owner) === -1)
            root.owners = [...root.owners, owner];
        root.ensureRunning();
    }

    function release(owner): void {
        if (root.owners.indexOf(owner) === -1)
            return;
        root.owners = root.owners.filter(entry => entry !== owner);
        if (root.owners.length === 0) {
            root._cavaFound = false;
            if (proc.running) {
                root._stopping = true;
                proc.running = false;
            }
        }
    }

    function ensureRunning(): void {
        if (root.owners.length === 0 || proc.running)
            return;
        root.available = true;
        if (!root._dirReady) {
            if (!dirProc.running)
                dirProc.running = true;
            return;
        }
        if (!root._cavaFound) {
            if (!cavaProbe.running)
                cavaProbe.running = true;
            return;
        }
        root.startCava();
    }

    function startCava(): void {
        configFile.setText(root.configText);
        proc.command = ["cava", "-p", root.configPath];
        proc.running = true;
    }

    onBarsChanged: {
        root.values = root.zeroValues();
        if (proc.running) {
            root._stopping = true;
            proc.running = false;
            restartTimer.restart();
        }
    }

    Component.onCompleted: {
        root.values = root.zeroValues();
        if (!dirProc.running)
            dirProc.running = true;
    }

    Timer {
        id: restartTimer
        interval: 150
        repeat: false
        onTriggered: root.ensureRunning()
    }

    CommandProcess {
        id: cavaProbe
        command: ["sh", "-c", "command -v cava >/dev/null 2>&1 && printf 'cava\\n'"]
        onCompleted: (exitCode, out, err) => {
            root._cavaFound = Tools.hasTool(out, "cava");
            if (root._cavaFound) {
                if (root._dirReady)
                    root.startCava();
            } else {
                root.available = false;
            }
        }
    }

    Process {
        id: dirProc
        command: ["mkdir", "-p", root.stateDir]
        stdout: StdioCollector {}
        stderr: StdioCollector {}
        onExited: (exitCode, exitStatus) => {
            root._dirReady = exitCode === 0;
            if (root._dirReady)
                root.ensureRunning();
        }
    }

    FileView {
        id: configFile
        path: root.configPath
        blockLoading: true
        printErrors: false
    }

    Process {
        id: proc
        command: ["cava", "-p", root.configPath]
        stdout: SplitParser {
            onRead: line => {
                root.values = CavaParse.parseFrame(line, root.bars);
            }
        }
        stderr: SplitParser {
            onRead: line => {}
        }
        onExited: (exitCode, exitStatus) => {
            if (root._stopping) {
                root._stopping = false;
                return;
            }
            root.available = false;
            root.values = root.zeroValues();
        }
    }
}
