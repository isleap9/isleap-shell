pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

// Network throughput from /proc/net/dev deltas (all interfaces except lo).
// Polling only runs while the dashboard is open. Keeps a 60-second history
// for the Performance tab graph and session totals since the dashboard first
// polled.
Singleton {
    id: root

    property bool dashboardActive: false
    readonly property bool shouldPoll: root.dashboardActive
    readonly property int interval: Math.max(500, Config.dashboard.resources.intervalMs || 2000)
    readonly property int maxSamples: Math.max(2, Math.ceil(60000 / root.interval))

    property real downloadSpeed: 0
    property real uploadSpeed: 0
    property real downloadTotal: 0
    property real uploadTotal: 0
    property var downloadHistory: []
    property var uploadHistory: []

    property double prevRx: -1
    property double prevTx: -1
    property double prevTime: 0
    property bool polling: false

    function pushSample(down: real, up: real): void {
        const max = root.maxSamples;
        const nextDown = (root.downloadHistory ?? []).slice();
        nextDown.push(Math.max(0, down));
        if (nextDown.length > max)
            nextDown.splice(0, nextDown.length - max);
        root.downloadHistory = nextDown;

        const nextUp = (root.uploadHistory ?? []).slice();
        nextUp.push(Math.max(0, up));
        if (nextUp.length > max)
            nextUp.splice(0, nextUp.length - max);
        root.uploadHistory = nextUp;
    }

    function parse(text): void {
        let rx = 0;
        let tx = 0;
        let seen = false;
        for (const raw of String(text || "").split("\n")) {
            const colon = raw.indexOf(":");
            if (colon < 0)
                continue;
            const name = raw.slice(0, colon).trim();
            if (name.length === 0 || name === "lo")
                continue;
            const parts = raw.slice(colon + 1).trim().split(/\s+/);
            if (parts.length < 9)
                continue;
            const r = Number(parts[0]);
            const t = Number(parts[8]);
            if (!isFinite(r) || !isFinite(t))
                continue;
            rx += r;
            tx += t;
            seen = true;
        }
        if (!seen)
            return;

        const now = Date.now();
        if (root.prevRx >= 0 && root.prevTime > 0) {
            const dt = Math.max(0.001, (now - root.prevTime) / 1000);
            const deltaRx = Math.max(0, rx - root.prevRx);
            const deltaTx = Math.max(0, tx - root.prevTx);
            const down = deltaRx / dt;
            const up = deltaTx / dt;
            root.downloadSpeed = down;
            root.uploadSpeed = up;
            root.downloadTotal += deltaRx;
            root.uploadTotal += deltaTx;
            root.pushSample(down, up);
        }
        root.prevRx = rx;
        root.prevTx = tx;
        root.prevTime = now;
    }

    function poll(): void {
        if (root.polling || !root.shouldPoll)
            return;
        root.polling = true;
        pollProc.running = true;
    }

    onShouldPollChanged: {
        if (root.shouldPoll) {
            // Restart sampling without counting the gap while closed as traffic.
            root.prevRx = -1;
            root.prevTx = -1;
            root.prevTime = 0;
            root.poll();
        }
    }

    onMaxSamplesChanged: {
        const max = root.maxSamples;
        if (root.downloadHistory.length > max)
            root.downloadHistory = root.downloadHistory.slice(root.downloadHistory.length - max);
        if (root.uploadHistory.length > max)
            root.uploadHistory = root.uploadHistory.slice(root.uploadHistory.length - max);
    }

    Timer {
        interval: root.interval
        repeat: true
        running: root.shouldPoll
        onTriggered: root.poll()
    }

    Process {
        id: pollProc
        command: ["cat", "/proc/net/dev"]
        property string output: ""
        stdout: StdioCollector {
            onStreamFinished: pollProc.output = String(this.text || "")
        }
        onExited: (exitCode, exitStatus) => {
            root.polling = false;
            if (exitCode === 0)
                root.parse(pollProc.output);
            pollProc.output = "";
        }
    }
}
