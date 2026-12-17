pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Static machine facts for the dashboard user card: user name, hostname, OS
// name/logo and system uptime (refreshed while the dashboard is open).
Singleton {
    id: root

    property bool dashboardActive: false

    readonly property string userName: Quickshell.env("USER") || ""
    property string hostName: ""
    property string osName: "Linux"
    property string osId: ""
    readonly property bool isArch: root.osId === "arch" || root.osId === "archarm"
    property double uptimeSeconds: 0
    readonly property string uptimeShort: root.formatUptime(root.uptimeSeconds)

    function formatUptime(seconds): string {
        const total = Math.max(0, Math.floor(Number(seconds) || 0));
        const days = Math.floor(total / 86400);
        const hours = Math.floor((total % 86400) / 3600);
        const mins = Math.floor((total % 3600) / 60);
        if (days > 0)
            return days + "d " + hours + "h";
        if (hours > 0)
            return hours + "h " + mins + "m";
        return mins + "m";
    }

    function parseInfo(text): void {
        for (const raw of String(text || "").split("\n")) {
            const line = raw.trim();
            if (line.startsWith("HOST "))
                root.hostName = line.slice(5).trim();
            else if (line.startsWith("OSNAME "))
                root.osName = line.slice(7).trim();
            else if (line.startsWith("OSID "))
                root.osId = line.slice(5).trim();
        }
    }

    function parseUptime(text): void {
        const first = String(text || "").trim().split(/\s+/)[0];
        const value = Number(first);
        if (isFinite(value) && value >= 0)
            root.uptimeSeconds = value;
    }

    onDashboardActiveChanged: {
        if (root.dashboardActive)
            root.refreshUptime();
    }

    function refreshUptime(): void {
        if (!uptimeProc.running)
            uptimeProc.running = true;
    }

    Component.onCompleted: {
        infoProc.running = true;
        if (root.dashboardActive)
            root.refreshUptime();
    }

    Timer {
        interval: 15000
        repeat: true
        running: root.dashboardActive
        onTriggered: root.refreshUptime()
    }

    Process {
        id: infoProc
        command: [
            "bash", "-c",
            "printf 'HOST %s\\n' \"$(cat /proc/sys/kernel/hostname 2>/dev/null)\"; "
            + "if [ -r /etc/os-release ]; then . /etc/os-release 2>/dev/null; "
            + "printf 'OSNAME %s\\nOSID %s\\n' \"$PRETTY_NAME\" \"$ID\"; fi"
        ]
        stdout: StdioCollector {
            onStreamFinished: root.parseInfo(this.text)
        }
    }

    Process {
        id: uptimeProc
        command: ["cat", "/proc/uptime"]
        stdout: StdioCollector {
            onStreamFinished: root.parseUptime(this.text)
        }
    }
}
