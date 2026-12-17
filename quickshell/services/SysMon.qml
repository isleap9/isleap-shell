pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

// System resource monitor: CPU load from /proc/stat deltas, RAM from
// /proc/meminfo, CPU temperature from the k10temp/coretemp hwmon sensor and
// NVIDIA GPU load/temperature/VRAM from nvidia-smi. Polling only runs while
// the dashboard is open or the compact bar resources module is enabled.
Singleton {
    id: root

    property bool dashboardActive: false

    function wantsResources(cfg): bool {
        const disabled = cfg.bar.disabled ?? [];
        if (disabled.includes("resources"))
            return false;
        return cfg.dashboard.resources.barModule || (cfg.bar.modules ?? []).includes("resources");
    }

    readonly property bool barResources: {
        const screens = Quickshell.screens || [];
        if (screens.length === 0)
            return root.wantsResources(Config.forScreen(""));
        for (let i = 0; i < screens.length; i++) {
            if (root.wantsResources(Config.forScreen(screens[i].name)))
                return true;
        }
        return false;
    }
    readonly property bool shouldPoll: root.dashboardActive || root.barResources
    readonly property int interval: Math.max(250, Config.dashboard.resources.intervalMs || 2000)
    readonly property int maxSamples: Math.max(2, Math.ceil(60000 / root.interval))

    property real cpuPercent: 0
    property string cpuName: ""
    property real ramPercent: 0
    property real ramUsedGb: 0
    property real ramTotalGb: 0
    property real cpuTemp: -1

    property bool gpuAvailable: false
    property string gpuName: ""
    property real gpuPercent: 0
    property real gpuTemp: -1
    property real gpuMemUsed: 0
    property real gpuMemTotal: 0

    property var cpuHistory: []
    property var gpuHistory: []

    property var prevCpu: null
    property bool polling: false

    readonly property string pollScript: `cpu=$(head -n 1 /proc/stat)
cpu_name=$(awk -F': ' '/model name/ {print $2; exit}' /proc/cpuinfo 2>/dev/null)
mem=$(awk '/^MemTotal:/ {t=$2} /^MemAvailable:/ {a=$2} END {print t, a}' /proc/meminfo)
temp=""
for d in /sys/class/hwmon/hwmon*; do
  name=$(cat "$d/name" 2>/dev/null)
  if [ "$name" = "k10temp" ] || [ "$name" = "coretemp" ]; then
    if [ -r "$d/temp1_input" ]; then temp=$(cat "$d/temp1_input"); fi
    break
  fi
done
gpu=""
if command -v nvidia-smi >/dev/null 2>&1; then
  gpu=$(nvidia-smi --query-gpu=name,utilization.gpu,temperature.gpu,memory.used,memory.total --format=csv,noheader,nounits 2>/dev/null | head -n 1)
fi
printf 'CPU %s\\n' "$cpu"
printf 'CPUNAME %s\\n' "$cpu_name"
printf 'MEM %s\\n' "$mem"
printf 'TEMP %s\\n' "$temp"
printf 'GPU %s\\n' "$gpu"`

    function clampPercent(value: real): real {
        return Math.max(0, Math.min(100, value));
    }

    function parseCpuLine(line: string): var {
        const parts = line.trim().split(/\s+/);
        if (parts.length < 5 || parts[0] !== "cpu")
            return null;
        let total = 0;
        let idle = 0;
        for (let i = 1; i < parts.length && i <= 8; i++) {
            const value = Number(parts[i]);
            if (!isFinite(value))
                continue;
            total += value;
            if (i === 4 || i === 5)
                idle += value;
        }
        return { total: total, idle: idle };
    }

    function trimHistory(): void {
        const max = root.maxSamples;
        if (root.cpuHistory.length > max)
            root.cpuHistory = root.cpuHistory.slice(root.cpuHistory.length - max);
        if (root.gpuHistory.length > max)
            root.gpuHistory = root.gpuHistory.slice(root.gpuHistory.length - max);
    }

    function appendHistory(): void {
        const max = root.maxSamples;
        const cpuNext = (root.cpuHistory ?? []).slice();
        cpuNext.push(Math.round(root.cpuPercent));
        if (cpuNext.length > max)
            cpuNext.splice(0, cpuNext.length - max);
        root.cpuHistory = cpuNext;

        if (root.gpuAvailable) {
            const gpuNext = (root.gpuHistory ?? []).slice();
            gpuNext.push(Math.round(root.gpuPercent));
            if (gpuNext.length > max)
                gpuNext.splice(0, gpuNext.length - max);
            root.gpuHistory = gpuNext;
        } else if (root.gpuHistory.length > 0) {
            root.gpuHistory = [];
        }
    }

    function handleOutput(text: string): void {
        let cpuLine = "";
        let memTotal = 0;
        let memAvail = 0;
        let tempRaw = -1;
        let gpuLine = "";

        for (const raw of String(text || "").split("\n")) {
            const line = raw.trim();
            if (line.startsWith("CPUNAME ")) {
                const name = line.slice(8).trim();
                if (name.length > 0)
                    root.cpuName = name;
            } else if (line.startsWith("CPU ")) {
                cpuLine = line.slice(4);
            } else if (line.startsWith("MEM ")) {
                const parts = line.slice(4).trim().split(/\s+/);
                memTotal = Number(parts[0] || 0);
                memAvail = Number(parts[1] || 0);
            } else if (line.startsWith("TEMP ")) {
                const value = Number(line.slice(5).trim());
                tempRaw = isFinite(value) && value > 0 ? value : -1;
            } else if (line.startsWith("GPU ")) {
                gpuLine = line.slice(4).trim();
            }
        }

        if (cpuLine.length > 0) {
            const cur = root.parseCpuLine(cpuLine);
            if (cur) {
                if (root.prevCpu) {
                    const deltaTotal = cur.total - root.prevCpu.total;
                    const deltaIdle = cur.idle - root.prevCpu.idle;
                    root.cpuPercent = deltaTotal > 0
                        ? root.clampPercent(((deltaTotal - deltaIdle) / deltaTotal) * 100)
                        : 0;
                }
                root.prevCpu = cur;
            }
        }

        if (memTotal > 0) {
            const usedKb = Math.max(0, memTotal - memAvail);
            root.ramTotalGb = memTotal / 1048576;
            root.ramUsedGb = usedKb / 1048576;
            root.ramPercent = root.clampPercent((usedKb / memTotal) * 100);
        }

        root.cpuTemp = tempRaw > 0 ? tempRaw / 1000 : -1;

        if (gpuLine.length > 0) {
            const parts = gpuLine.split(",").map(part => part.trim());
            if (parts.length >= 5) {
                const name = parts[0];
                const util = Number(parts[1]);
                const temp = Number(parts[2]);
                const used = Number(parts[3]);
                const total = Number(parts[4]);
                if ([util, temp, used, total].every(value => isFinite(value))) {
                    root.gpuAvailable = true;
                    if (name.length > 0)
                        root.gpuName = name;
                    root.gpuPercent = root.clampPercent(util);
                    root.gpuTemp = temp;
                    root.gpuMemUsed = used;
                    root.gpuMemTotal = total;
                } else {
                    root.gpuAvailable = false;
                }
            } else {
                root.gpuAvailable = false;
            }
        } else {
            root.gpuAvailable = false;
        }

        root.appendHistory();
    }

    function poll(): void {
        if (root.polling || !root.shouldPoll)
            return;
        root.polling = true;
        pollProc.running = true;
    }

    onShouldPollChanged: {
        if (root.shouldPoll)
            root.poll();
    }

    onMaxSamplesChanged: root.trimHistory()

    Component.onCompleted: {
        if (root.shouldPoll)
            root.poll();
    }

    Timer {
        interval: root.interval
        repeat: true
        running: root.shouldPoll
        onTriggered: root.poll()
    }

    Process {
        id: pollProc
        command: ["bash", "-c", root.pollScript]
        property string output: ""
        stdout: StdioCollector {
            onStreamFinished: pollProc.output = String(this.text || "")
        }
        onExited: (exitCode, exitStatus) => {
            root.polling = false;
            if (exitCode === 0) {
                root.handleOutput(pollProc.output);
            }
            pollProc.output = "";
        }
    }
}
