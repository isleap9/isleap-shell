pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Io
import "PopoutHelpers.js" as Helpers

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
        return Helpers.sortBluetoothDevices((Bluetooth.devices?.values ?? []).filter(device => !!device));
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

    function setEnabled(value): void {
        if (adapter)
            adapter.enabled = !!value;
    }

    function setDiscovering(value): void {
        if (adapter)
            adapter.discovering = !!value;
    }

    function startScan(): void {
        if (adapter)
            adapter.discovering = true;
    }

    function isLoading(device): bool {
        if (!device)
            return false;
        return device.state === BluetoothDeviceState.Connecting
            || device.state === BluetoothDeviceState.Disconnecting;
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
