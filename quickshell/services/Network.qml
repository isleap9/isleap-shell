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

    readonly property var wifiNetworks: {
        const device = root.wifiDevice;
        if (!device)
            return [];
        const networks = device.networks?.values ?? [];
        const list = [];
        for (const network of networks) {
            if (network && network.name)
                list.push(network);
        }
        list.sort((a, b) => {
            if (a.connected !== b.connected)
                return a.connected ? -1 : 1;
            if (a.known !== b.known)
                return a.known ? -1 : 1;
            return (b.signalStrength ?? 0) - (a.signalStrength ?? 0);
        });
        return list;
    }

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

    function needsPassword(network): bool {
        if (!network)
            return false;
        const security = network.security;
        return security !== WifiSecurityType.Open && security !== WifiSecurityType.Owe;
    }

    function connectNetwork(network): void {
        if (!network)
            return;
        if (network.connected)
            network.disconnect();
        else if (network.known || !root.needsPassword(network))
            network.connect();
    }

    function connectWithPassword(network, password: string): void {
        if (!network)
            return;
        network.connectWithPsk(password);
    }

    function requestScan(): void {
        if (root.wifiDevice && !root.wifiDevice.scannerEnabled)
            root.wifiDevice.scannerEnabled = true;
    }
}
