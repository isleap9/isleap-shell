pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Night light via hyprsunset (extra/hyprsunset): the shell runs the daemon
// with identity applied and talks to it through `hyprctl hyprsunset`. Polls
// the daemon's identity flag so external `hyprctl hyprsunset` calls are
// reflected in the tile.
Singleton {
    id: root

    property bool available: false
    property bool enabled: false
    property int temperature: 4200
    property bool busy: false
    property bool sending: false
    property bool pendingSet: false
    property bool hasPending: false

    function probe(): void {
        if (probeProc.running)
            return;
        probeProc.running = true;
    }

    function setEnabled(value: bool): void {
        if (!root.available)
            return;
        const next = !!value;
        root.enabled = next;
        if (root.sending) {
            root.pendingSet = next;
            root.hasPending = true;
            return;
        }
        root.sendCommand(next);
    }

    function toggle(): void {
        root.setEnabled(!root.enabled);
    }

    function sendCommand(value: bool): void {
        root.sending = true;
        root.busy = true;
        sendProc.command = value
            ? ["hyprctl", "hyprsunset", "temperature", String(root.temperature)]
            : ["hyprctl", "hyprsunset", "identity"];
        sendProc.running = true;
    }

    function poll(): void {
        if (!root.available || root.sending || pollProc.running)
            return;
        pollProc.command = ["hyprctl", "hyprsunset", "identity", "get"];
        pollProc.running = true;
    }

    Process {
        id: probeProc
        running: true
        command: ["bash", "-c", "command -v hyprsunset >/dev/null 2>&1"]
        onExited: (exitCode, exitStatus) => {
            root.available = exitCode === 0;
            if (root.available) {
                daemon.running = true;
                startupPoll.restart();
            }
        }
    }

    Process {
        id: daemon
        running: false
        command: ["hyprsunset", "--identity"]
    }

    Timer {
        id: startupPoll
        interval: 500
        repeat: false
        onTriggered: {
            root.busy = false;
            root.poll();
        }
    }

    Timer {
        id: pollTimer
        interval: 1800
        repeat: true
        running: root.available
        onTriggered: root.poll()
    }

    Process {
        id: sendProc
        command: []
        onExited: (exitCode, exitStatus) => {
            root.sending = false;
            root.busy = false;
            if (root.hasPending) {
                const next = root.pendingSet;
                root.hasPending = false;
                root.sendCommand(next);
                return;
            }
            if (exitCode === 0)
                root.poll();
            else
                pollTimer.restart();
        }
    }

    Process {
        id: pollProc
        command: []
        stdout: StdioCollector {
            onStreamFinished: {
                if (root.sending)
                    return;
                const value = String(this.text || "").trim().toLowerCase();
                if (value === "true")
                    root.enabled = false;
                else if (value === "false")
                    root.enabled = true;
            }
        }
    }
}
