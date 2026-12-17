pragma Singleton

import QtQuick
import Quickshell
import "NmcliParse.js" as Parse

// Backwards-compatible network facade over Nmcli used by the bar capsule and
// network popup. New UI should read Nmcli directly.
Singleton {
    id: root

    readonly property bool wifiEnabled: Nmcli.wifiEnabled
    readonly property bool wifiHardwareEnabled: Nmcli.wifiEnabled

    readonly property var wifiDevice: {
        const iface = Nmcli.wirelessInterfaces.length > 0 ? Nmcli.wirelessInterfaces[0] : "";
        if (iface.length === 0)
            return null;
        const row = (Nmcli.deviceStatus ?? []).find(entry => entry.device === iface) ?? null;
        return { name: row ? row.connection : "", connected: row ? root._isConnectedState(row.state) : false };
    }

    readonly property var wiredDevice: {
        const iface = Nmcli.ethernetInterfaces.length > 0 ? Nmcli.ethernetInterfaces[0] : "";
        if (iface.length === 0)
            return null;
        const row = (Nmcli.deviceStatus ?? []).find(entry => entry.device === iface) ?? null;
        return { name: row ? row.connection : "", connected: row ? root._isConnectedState(row.state) : false };
    }

    readonly property bool wiredConnected: (Nmcli.ethernetDevices ?? []).some(device => device.connected)

    readonly property var wifiNetworks: {
        const savedList = (Nmcli.savedConnectionSsids ?? []).map(ssid => String(ssid).toLowerCase());
        const list = (Nmcli.networks ?? []).map(net => {
            const key = String(net.ssid).toLowerCase();
            return {
                name: net.ssid,
                connected: net.active,
                known: savedList.indexOf(key) !== -1,
                security: net.security,
                signalStrength: net.signal,
                needsPassword: Parse.securityRequiresPassword(net.security)
            };
        });
        list.sort((a, b) => {
            if (a.connected !== b.connected)
                return a.connected ? -1 : 1;
            if (a.known !== b.known)
                return a.known ? -1 : 1;
            return b.signalStrength - a.signalStrength;
        });
        return list;
    }

    readonly property bool wifiConnected: (Nmcli.networks ?? []).some(net => net.active)

    readonly property bool connected: root.wiredConnected || root.wifiConnected

    readonly property string activeName: {
        if (root.wifiConnected) {
            const active = (Nmcli.networks ?? []).find(net => net.active);
            if (active)
                return active.ssid;
        }
        if (root.wiredConnected)
            return Nmcli.activeEthernet?.connection || Nmcli.activeConnection || "";
        return "";
    }

    readonly property string icon: {
        if (root.wiredConnected)
            return "lan";
        if (!root.wifiEnabled)
            return "wifi_off";
        return root.wifiConnected ? "wifi" : "wifi_off";
    }

    function _isConnectedState(state): bool {
        return /^connected(\s|$)/.test(String(state ?? ""));
    }

    function toggleWifi(): void {
        Nmcli.toggleWifi();
    }

    function needsPassword(network): bool {
        return !!network && !!network.needsPassword;
    }

    function connectNetwork(network): void {
        if (!network)
            return;
        if (network.connected)
            Nmcli.disconnect();
        else if (network.known || !root.needsPassword(network))
            Nmcli.connect(network.name, "");
    }

    function connectWithPassword(network, password: string): void {
        if (!network)
            return;
        Nmcli.connect(network.name, password);
    }

    function requestScan(): void {
        Nmcli.scan();
    }
}
