pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

// Disk usage from `df -B1`, deduplicated by block device. Polling only runs
// while the dashboard is open. The primary disk defaults to "/" and can be
// cycled through the available mounts from the Performance tab.
Singleton {
    id: root

    property bool dashboardActive: false
    readonly property bool shouldPoll: root.dashboardActive
    readonly property int interval: Math.max(500, Config.dashboard.resources.intervalMs || 2000)

    property var disks: []
    property string manualMount: ""
    property bool polling: false

    readonly property var primaryDisk: {
        const list = root.disks;
        if (!list || list.length === 0)
            return null;
        if (root.manualMount.length > 0) {
            const chosen = list.find(disk => disk.mount === root.manualMount);
            if (chosen)
                return chosen;
        }
        const rootDisk = list.find(disk => disk.mount === "/");
        return rootDisk || list[0];
    }
    readonly property real percent: root.primaryDisk ? root.primaryDisk.percent : 0

    function cyclePrimaryDisk(): void {
        const list = root.disks;
        if (!list || list.length < 2)
            return;
        const currentMount = root.primaryDisk ? root.primaryDisk.mount : "";
        const index = list.findIndex(disk => disk.mount === currentMount);
        root.manualMount = list[(index + 1) % list.length].mount;
    }

    function parse(text): void {
        const seen = ({});
        const out = [];
        for (const raw of String(text || "").split("\n")) {
            const line = raw.trim();
            if (line.length === 0 || line.startsWith("Filesystem"))
                continue;
            // source, 1B-blocks, used, mount (mount may contain spaces)
            const match = line.match(/^(\S+)\s+(\d+)\s+(\d+)\s+(.+)$/);
            if (!match)
                continue;
            const source = match[1];
            const total = Number(match[2]);
            const used = Number(match[3]);
            const mount = match[4].trim();
            if (seen[source] || !isFinite(total) || total <= 0 || !isFinite(used))
                continue;
            seen[source] = true;
            out.push({
                source: source,
                mount: mount,
                total: total,
                used: used,
                percent: Math.max(0, Math.min(100, (used / total) * 100))
            });
        }
        root.disks = out;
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
        command: [
            "df", "-B1", "--output=source,size,used,target",
            "-x", "tmpfs", "-x", "devtmpfs", "-x", "overlay",
            "-x", "squashfs", "-x", "efivarfs"
        ]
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
