pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Screen recording state backed by the isleap record CLI
// (gpu-screen-recorder). Polls only while something shows the state.
Singleton {
    id: root

    readonly property alias running: props.running
    readonly property alias paused: props.paused
    readonly property alias elapsed: props.elapsed

    property int refCount: 0
    property bool needsStart: false
    property var startArgs: []
    property bool needsStop: false
    property bool needsPause: false

    function start(extraArgs): void {
        root.startArgs = extraArgs || [];
        root.needsStart = true;
        root.runCheck();
    }

    function stop(): void {
        root.needsStop = true;
        root.runCheck();
    }

    function togglePause(): void {
        root.needsPause = true;
        root.runCheck();
    }

    function runCheck(): void {
        if (!checkProc.running)
            checkProc.running = true;
    }

    PersistentProperties {
        id: props
        property bool running: false
        property bool paused: false
        property real elapsed: 0
        reloadableId: "recorder"
    }

    Process {
        id: checkProc
        command: ["pidof", "gpu-screen-recorder"]
        stdout: StdioCollector {}
        stderr: StdioCollector {}
        onExited: (code, status) => {
            const isRunning = code === 0;
            if (isRunning && root.needsStop) {
                commandProc.command = [Cli.runner, "record"];
                commandProc.running = true;
                props.running = false;
                props.paused = false;
            } else if (isRunning && root.needsPause) {
                commandProc.command = [Cli.runner, "record", "-p"];
                commandProc.running = true;
                props.paused = !props.paused;
            } else if (!isRunning && root.needsStart) {
                commandProc.command = [Cli.runner, "record", ...root.startArgs];
                commandProc.running = true;
                props.running = true;
                props.paused = false;
                props.elapsed = 0;
            } else if (isRunning !== props.running && !commandProc.running) {
                props.running = isRunning;
                props.paused = false;
                props.elapsed = 0;
            }
            root.needsStart = false;
            root.needsStop = false;
            root.needsPause = false;
        }
    }

    Process {
        id: commandProc
        command: []
        stdout: StdioCollector {}
        stderr: StdioCollector {}
        onExited: (code, status) => {
            root.runCheck();
        }
    }

    Timer {
        interval: 1000
        repeat: true
        running: root.refCount > 0
        triggeredOnStart: true
        onTriggered: root.runCheck()
    }

    Connections {
        target: Time
        enabled: props.running && !props.paused
        function onSecondsChanged(): void {
            props.elapsed++;
        }
    }
}
