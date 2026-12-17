pragma ComponentBehavior: Bound

import QtQuick

// Ethernet connect/disconnect operations for Nmcli, kept separate so the
// state service stays under the file-size guideline.
QtObject {
    id: root

    property var _connectCb: null
    property var _disconnectCb: null

    signal changed()

    property CommandProcess connectProc: CommandProcess {
        onCompleted: (exitCode, out, err) => {
            const cb = root._connectCb;
            root._connectCb = null;
            if (typeof cb === "function")
                cb();
            root.changed();
        }
    }

    property CommandProcess disconnectProc: CommandProcess {
        onCompleted: (exitCode, out, err) => {
            const cb = root._disconnectCb;
            root._disconnectCb = null;
            if (typeof cb === "function")
                cb();
            root.changed();
        }
    }

    function connect(connection, iface, callback): void {
        if (root.connectProc.running)
            return;
        const conn = String(connection ?? "");
        const dev = String(iface ?? "");
        if (conn.length === 0 && dev.length === 0)
            return;
        const command = conn.length > 0
            ? ["nmcli", "connection", "up", conn]
            : ["nmcli", "device", "connect", dev];
        root._connectCb = callback;
        root.connectProc.command = command;
        root.connectProc.running = true;
    }

    function disconnect(connection, callback): void {
        if (root.disconnectProc.running)
            return;
        const conn = String(connection ?? "");
        if (conn.length === 0) {
            if (typeof callback === "function")
                callback();
            root.changed();
            return;
        }
        root._disconnectCb = callback;
        root.disconnectProc.command = ["nmcli", "connection", "down", conn];
        root.disconnectProc.running = true;
    }
}
