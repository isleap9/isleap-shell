pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Io

// Bluetooth adapter and connected-device state via BlueZ.
// Accessing Bluetooth.defaultAdapter without org.bluez logs a Quickshell
// warning, so only touch the service when bluetoothd can actually run.
Singleton {
    id: root

    property bool bluezAvailable: false

    readonly property var adapter: root.bluezAvailable ? Bluetooth.defaultAdapter : null
    readonly property bool available: root.bluezAvailable && !!adapter
    readonly property bool enabled: available && adapter.enabled
    readonly property bool discovering: available && adapter.discovering

    readonly property var devices: {
        if (!root.available)
            return [];
        const list = (Bluetooth.devices?.values ?? []).filter(device => !!device);
        list.sort((a, b) => {
            if (a.connected !== b.connected)
                return a.connected ? -1 : 1;
            if (a.paired !== b.paired)
                return a.paired ? -1 : 1;
            const nameA = a.name || a.deviceName || a.address || "";
            const nameB = b.name || b.deviceName || b.address || "";
            return nameA.localeCompare(nameB);
        });
        return list;
    }

    readonly property bool connected: {
        if (!available)
            return false;
        const devices = Bluetooth.devices?.values ?? [];
        return devices.some(device => device.connected);
    }

    readonly property string icon: {
        if (!enabled)
            return "bluetooth_disabled";
        return connected ? "bluetooth_connected" : "bluetooth";
    }

    function toggle(): void {
        if (adapter)
            adapter.enabled = !adapter.enabled;
    }

    function startScan(): void {
        if (adapter)
            adapter.discovering = true;
    }

    Timer {
        interval: 5000
        repeat: true
        running: !root.bluezAvailable
        onTriggered: {
            if (!probe.running)
                probe.running = true;
        }
    }

    Process {
        id: probe
        running: true
        command: ["sh", "-c", "test -d /sys/class/bluetooth && systemctl is-active --quiet bluetooth"]
        onExited: (exitCode, exitStatus) => {
            root.bluezAvailable = exitCode === 0;
        }
    }
}
