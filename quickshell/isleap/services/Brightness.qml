pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Screen brightness: brightnessctl for laptop/backlight devices, with a
// ddcutil (DDC/CI) fallback for desktops that only expose monitor brightness.
// Changes are polled so external brightnessctl/ddcutil calls show up live.
Singleton {
    id: root

    property bool available: false
    property int percent: 0
    property int max: 0
    property string backend: ""
    property bool setting: false
    property int pendingSet: -1

    function parseInfo(text: string): bool {
        const line = String(text || "").trim().split("\n")[0] || "";
        if (!line)
            return false;
        const fields = line.split(",");
        if (fields.length < 5)
            return false;
        const parsed = parseInt(fields[3], 10);
        if (Number.isNaN(parsed))
            return false;
        root.percent = Math.max(0, Math.min(100, parsed));
        root.max = parseInt(fields[4], 10) || 0;
        return true;
    }

    function parseDdcInfo(text: string): bool {
        const match = String(text || "").match(/VCP\s+10\s+\w+\s+(\d+)\s+(\d+)/);
        if (!match)
            return false;
        const current = parseInt(match[1], 10);
        if (Number.isNaN(current))
            return false;
        root.max = parseInt(match[2], 10) || 100;
        root.percent = Math.max(0, Math.min(100, Math.round(current * 100 / Math.max(1, root.max))));
        return true;
    }

    function setPercent(value: real): void {
        if (!available)
            return;
        const next = Math.max(1, Math.min(100, Math.round(value)));
        root.percent = next;
        if (root.backend === "brightnessctl") {
            Quickshell.execDetached([
                "brightnessctl",
                "--machine-readable",
                "--class=backlight",
                "set",
                next + "%"
            ]);
            return;
        }
        if (root.backend === "ddcutil") {
            root.pendingSet = next;
            root.flushSet();
        }
    }

    function flushSet(): void {
        if (root.setting || root.pendingSet < 0)
            return;
        const target = root.pendingSet;
        root.pendingSet = -1;
        root.setting = true;
        setProc.command = [
            "ddcutil",
            "--sleep-multiplier",
            "0.2",
            "setvcp",
            "10",
            String(target)
        ];
        setProc.running = true;
    }

    function pollOnce(): void {
        if (!root.available || root.setting || poll.running)
            return;
        if (root.backend === "ddcutil") {
            poll.command = ["ddcutil", "--sleep-multiplier", "0.2", "--brief", "getvcp", "10"];
        } else {
            poll.command = ["brightnessctl", "--machine-readable", "--class=backlight", "info"];
        }
        poll.running = true;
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
            onStreamFinished: {
                if (root.parseInfo(this.text)) {
                    root.backend = "brightnessctl";
                    root.available = true;
                }
            }
        }
        onExited: (exitCode, exitStatus) => {
            if (exitCode === 0 && root.backend === "brightnessctl")
                return;
            root.available = false;
            if (!ddcProbe.running)
                ddcProbe.running = true;
        }
    }

    Process {
        id: ddcProbe
        running: false
        command: ["ddcutil", "--sleep-multiplier", "0.2", "--brief", "getvcp", "10"]
        stdout: StdioCollector {
            onStreamFinished: {
                if (root.parseDdcInfo(this.text)) {
                    root.backend = "ddcutil";
                    root.available = true;
                }
            }
        }
        onExited: (exitCode, exitStatus) => {
            if (root.backend !== "ddcutil")
                root.available = false;
        }
    }

    Timer {
        id: pollTimer
        interval: root.backend === "ddcutil" ? 4000 : 750
        repeat: true
        running: root.available
        onTriggered: root.pollOnce()
    }

    Process {
        id: poll
        command: []
        stdout: StdioCollector {
            onStreamFinished: {
                if (root.setting)
                    return;
                if (root.backend === "brightnessctl")
                    root.parseInfo(this.text);
                else if (root.backend === "ddcutil")
                    root.parseDdcInfo(this.text);
            }
        }
    }

    Process {
        id: setProc
        command: []
        onExited: (exitCode, exitStatus) => {
            root.setting = false;
            if (root.pendingSet >= 0)
                root.flushSet();
            else
                pollTimer.restart();
        }
    }
}
