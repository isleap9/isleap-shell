pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "SessionSignals.js" as Signals

// Session actions and logind sleep/lock watching (Caelestia SessionManager
// behaviour in pure QML). Until the lock slice lands, lock() launches hyprlock.
Singleton {
    id: root

    property bool locked: false

    signal lockRequested()
    signal unlockRequested()
    signal aboutToSleep()
    signal resumed()

    function lock(): void {
        if (!root.locked)
            root.locked = true;
        root.lockRequested();
        Quickshell.execDetached(["hyprlock"]);
    }

    function unlock(): void {
        root.locked = false;
        root.unlockRequested();
    }

    function logout(): void {
        const session = Quickshell.env("XDG_SESSION_ID") || "";
        if (session.length > 0)
            Quickshell.execDetached(["loginctl", "terminate-session", session]);
        else
            Quickshell.execDetached(["hyprctl", "dispatch", "hl.dsp.exit()"]);
    }

    function suspend(): void {
        Quickshell.execDetached(["systemctl", "suspend"]);
    }

    function suspendThenHibernate(): void {
        Quickshell.execDetached(["systemctl", "suspend-then-hibernate"]);
    }

    function hibernate(): void {
        Quickshell.execDetached(["systemctl", "hibernate"]);
    }

    function poweroff(): void {
        Quickshell.execDetached(["systemctl", "poweroff"]);
    }

    function reboot(): void {
        Quickshell.execDetached(["systemctl", "reboot"]);
    }

    function exec(command): bool {
        if (!command || command.length === 0)
            return false;
        const args = Array.from(command).map(value => String(value));
        const first = args[0];
        if (first === "loginctl" && args.length === 3 && args[1] === "terminate-user" && args[2] === "") {
            root.logout();
            return true;
        }
        let name = first.replace(/[-_]/g, "").toLowerCase();
        if ((name === "systemctl" || name === "loginctl") && args.length === 2)
            name = args[1].replace(/[-_]/g, "").toLowerCase();
        switch (name) {
        case "logout":
            root.logout();
            return true;
        case "suspend":
            root.suspend();
            return true;
        case "suspendthenhibernate":
            root.suspendThenHibernate();
            return true;
        case "hibernate":
            root.hibernate();
            return true;
        case "poweroff":
        case "shutdown":
            root.poweroff();
            return true;
        case "reboot":
            root.reboot();
            return true;
        default:
            return false;
        }
    }

    property var monitorCommand: ["gdbus", "monitor", "--system", "--dest", "org.freedesktop.login1"]

    Process {
        id: probeProc
        running: true
        command: ["sh", "-c", "command -v gdbus >/dev/null 2>&1 || exit 1; command -v setpriv >/dev/null 2>&1 || exit 2"]
        onExited: exitCode => {
            if (exitCode === 0) {
                root.monitorCommand = ["setpriv", "--pdeathsig", "TERM", "gdbus", "monitor", "--system", "--dest", "org.freedesktop.login1"];
                monitorProc.running = true;
            } else if (exitCode === 2) {
                monitorProc.running = true;
            }
        }
    }

    Process {
        id: monitorProc
        running: false
        command: root.monitorCommand
        stdout: SplitParser {
            onRead: line => {
                const signal = Signals.parseLine(line);
                if (!signal)
                    return;
                if (signal.kind === "sleep") {
                    if (signal.sleeping)
                        root.aboutToSleep();
                    else
                        root.resumed();
                } else if (signal.kind === "lock") {
                    root.locked = true;
                    root.lockRequested();
                } else if (signal.kind === "unlock") {
                    root.locked = false;
                    root.unlockRequested();
                }
            }
        }
        onExited: restartTimer.restart()
    }

    Timer {
        id: restartTimer
        interval: 2000
        repeat: false
        onTriggered: {
            if (!monitorProc.running)
                monitorProc.running = true;
        }
    }
}
