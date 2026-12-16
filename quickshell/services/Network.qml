pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Networking

// Wi-Fi / wired connection state via Quickshell's NetworkManager backend.
Singleton {
    id: root

    readonly property bool wifiEnabled: Networking.wifiEnabled
    readonly property bool wifiHardwareEnabled: Networking.wifiHardwareEnabled

    readonly property var wifiDevice: {
        for (const device of Networking.devices.values) {
            if (device.type === DeviceType.Wifi)
                return device;
        }
        return null;
    }

    readonly property var wiredDevice: {
        for (const device of Networking.devices.values) {
            if (device.type === DeviceType.Wired)
                return device;
        }
        return null;
    }

    readonly property bool wiredConnected: !!wiredDevice && wiredDevice.hasLink

    readonly property bool wifiConnected: {
        if (!wifiEnabled || !wifiDevice)
            return false;
        if (wifiDevice.connected)
            return true;
        const networks = wifiDevice.networks?.values ?? [];
        return networks.some(network => network.connected);
    }

    readonly property bool connected: wiredConnected || wifiConnected

    readonly property string activeName: {
        if (wifiConnected) {
            const networks = wifiDevice?.networks?.values ?? [];
            const active = networks.find(network => network.connected);
            if (active)
                return active.name;
        }
        if (wiredConnected)
            return wiredDevice?.network?.name ?? "";
        return "";
    }

    readonly property string icon: {
        if (wiredConnected)
            return "lan";
        if (!wifiEnabled)
            return "wifi_off";
        return wifiConnected ? "wifi" : "wifi_off";
    }

    function toggleWifi(): void {
        Networking.wifiEnabled = !Networking.wifiEnabled;
    }
}
