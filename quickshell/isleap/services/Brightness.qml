pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Backlight brightness via brightnessctl. Desktops without a backlight device
// report available = false and sit idle.
Singleton {
    id: root

    property bool available: false
    property int percent: 0
    property int max: 0

    function parseInfo(text: string): void {
        const line = String(text || "").trim().split("\n")[0] || "";
        if (!line)
            return;
        const fields = line.split(",");
        if (fields.length < 5)
            return;
        const parsed = parseInt(fields[3], 10);
        if (Number.isNaN(parsed))
            return;
        root.available = true;
        root.percent = Math.max(0, Math.min(100, parsed));
        root.max = parseInt(fields[4], 10) || 0;
    }

    function setPercent(value: real): void {
        if (!available)
            return;
        const next = Math.max(1, Math.min(100, Math.round(value)));
        root.percent = next;
        Quickshell.execDetached([
            "brightnessctl",
            "--machine-readable",
            "--class=backlight",
            "set",
            next + "%"
        ]);
    }

    function increment(step: real): void {
        setPercent(percent + (step || 5));
    }

    function decrement(step: real): void {
        setPercent(percent - (step || 5));
    }

    Process {
        id: probe
        running: true
        command: ["brightnessctl", "--machine-readable", "--class=backlight", "info"]
        stdout: StdioCollector {
            onStreamFinished: root.parseInfo(this.text)
        }
        onExited: (exitCode, exitStatus) => {
            if (exitCode !== 0)
                root.available = false;
        }
    }

    Timer {
        interval: 750
        repeat: true
        running: root.available
        onTriggered: {
            if (!poll.running)
                poll.running = true;
        }
    }

    Process {
        id: poll
        command: ["brightnessctl", "--machine-readable", "--class=backlight", "info"]
        stdout: StdioCollector {
            onStreamFinished: root.parseInfo(this.text)
        }
    }
}
