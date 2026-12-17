pragma Singleton

import QtQuick
import Quickshell
import qs.config
import "VpnProviders.js" as Providers

// VPN state and provider management following Caelestia's provider model.
Singleton {
    id: root

    readonly property var providers: Array.from(Config.utilities.vpn.providers ?? []).map(entry => Providers.resolveProvider(entry))
    readonly property string selectedProvider: Config.utilities.vpn.selectedProvider || ""
    readonly property var selected: root.providers.find(provider => provider.id === root.selectedProvider) ?? null
    readonly property var active: root.selected
    readonly property bool enabled: Config.utilities.vpn.enabled

    property bool connected: false
    property bool connecting: false
    property bool disconnecting: false
    property var status: Providers.normalizeStatus(null)
    property double connectedSince: 0
    property string bytesIn: ""
    property string bytesOut: ""
    property int pingMs: -1
    property string serverLocation: ""
    property string _pendingSwitch: ""
    property string _lastToastState: ""
    property string _disconnectName: ""
    property bool _genericStatus: false
    property bool _keepEnabledOnDisconnect: false

    function setConfigProviders(next): void { Config.utilities.vpn.providers = next; }
    function generateId(): string { return "vpn-" + Date.now().toString(36) + "-" + Math.floor(Math.random() * 1e6).toString(36); }

    function normalizeEntry(data, id): var {
        return {
            id: id, name: String(data.name || ""), displayName: String(data.displayName || ""),
            interface: String(data.interface || ""),
            connectCmd: Array.isArray(data.connectCmd) ? data.connectCmd : [],
            disconnectCmd: Array.isArray(data.disconnectCmd) ? data.disconnectCmd : []
        };
    }

    function addProvider(data): void {
        const next = Array.from(Config.utilities.vpn.providers ?? []);
        next.push(root.normalizeEntry(data, root.generateId()));
        root.setConfigProviders(next);
        root.ensureSelection();
    }

    function updateProvider(index, data): void {
        const next = Array.from(Config.utilities.vpn.providers ?? []).map(entry => Object.assign({}, entry));
        if (!next[index])
            return;
        next[index] = root.normalizeEntry(data, next[index].id || root.generateId());
        root.setConfigProviders(next);
    }

    function deleteProvider(index): void {
        root.setConfigProviders(Array.from(Config.utilities.vpn.providers ?? []).filter((entry, i) => i !== index));
        root.ensureSelection();
    }

    function setActiveProvider(index): void {
        const entries = Array.from(Config.utilities.vpn.providers ?? []);
        const target = entries[index];
        if (!target)
            return;
        let id = String(target.id || target.name || "");
        if (!id) {
            id = root.generateId();
            const next = entries.map(entry => Object.assign({}, entry));
            next[index].id = id;
            root.setConfigProviders(next);
        }
        const activeNow = root.connected || root.connecting || root.disconnecting;
        const plan = Providers.planProviderSwitch(root.providers, root.selectedProvider, id, activeNow);
        if (!plan.changed)
            return;
        if (plan.disconnectEndpoint) {
            root._pendingSwitch = id;
            Config.utilities.vpn.enabled = true;
            root._disconnect(true, plan.disconnectEndpoint);
        }
        Config.utilities.vpn.selectedProvider = id;
    }

    function ensureSelection(): void {
        const list = root.providers;
        if (list.length === 0) {
            if (root.selectedProvider.length > 0)
                Config.utilities.vpn.selectedProvider = "";
        } else if (!list.some(provider => provider.id === root.selectedProvider)) {
            Config.utilities.vpn.selectedProvider = list[0].id;
        }
    }

    function connect(): void {
        const endpoint = root.selected;
        if (!endpoint || root.connected || root.connecting || root.disconnecting)
            return;
        Config.utilities.vpn.enabled = true;
        root.connecting = true;
        root._lastToastState = "";
        connectProc.command = endpoint.connectCmd;
        connectProc.running = true;
    }

    function disconnect(): void { root._disconnect(false, null); }

    function _disconnect(keepEnabled, endpoint): void {
        const target = endpoint || root.selected;
        if (!target || root.disconnecting)
            return;
        root._keepEnabledOnDisconnect = keepEnabled;
        root._disconnectName = target.displayName;
        if (!keepEnabled)
            Config.utilities.vpn.enabled = false;
        root.disconnecting = true;
        disconnectProc.command = target.disconnectCmd;
        disconnectProc.running = true;
    }

    function toggle(): void {
        if (root.connected || root.connecting)
            root.disconnect();
        else
            root.connect();
    }

    function checkStatus(): void {
        const endpoint = root.active;
        if (!endpoint || statusProc.running)
            return;
        root._genericStatus = !(endpoint.statusCmd && endpoint.statusCmd.length > 0);
        statusProc.command = root._genericStatus ? ["ip", "link", "show"] : endpoint.statusCmd;
        statusProc.running = true;
    }

    function updateStatus(next): void {
        const value = Providers.normalizeStatus(next);
        const wasConnected = root.connected;
        root.status = value;
        root.connected = value.connected;
        if (value.connected) {
            if (!wasConnected || root.connectedSince <= 0)
                root.connectedSince = Date.now();
            root.serverLocation = value.server;
        } else {
            root.connectedSince = 0;
        }
        root.emitStatusToast(value, wasConnected);
    }

    function emitStatusToast(value, wasConnected): void {
        if (!Config.utilities.toasts.vpnChanged)
            return;
        const endpoint = root.active;
        const info = Providers.statusToast(value, wasConnected, endpoint ? endpoint.displayName : "VPN");
        if (!info)
            return;
        const key = value.state + "|" + value.connected + "|" + value.reason;
        if (key === root._lastToastState)
            return;
        root._lastToastState = key;
        Toaster.toast(info.title, info.message, info.icon);
    }

    function refreshStats(): void {
        const endpoint = root.active;
        if (!endpoint)
            return;
        if (root.connected && endpoint.interface.length > 0 && !statsProc.running) {
            statsProc.command = ["cat", "/sys/class/net/" + endpoint.interface + "/statistics/rx_bytes", "/sys/class/net/" + endpoint.interface + "/statistics/tx_bytes"];
            statsProc.running = true;
        }
        if (endpoint.serverCmd && endpoint.serverCmd.length > 0 && endpoint.parseServer && !serverProc.running) {
            serverProc.command = endpoint.serverCmd;
            serverProc.running = true;
        }
    }

    function handleConnectResult(exitCode, output): void {
        root.connecting = false;
        if (root._pendingSwitch.length > 0)
            return;
        const endpoint = root.active;
        if (exitCode === 0) {
            root.checkStatus();
            return;
        }
        const authUrl = Providers.extractAuthUrl(output);
        const hint = endpoint && endpoint.connectHint ? endpoint.connectHint(output) : "";
        const displayName = endpoint ? endpoint.displayName : "VPN";
        if (authUrl)
            root.updateStatus({ connected: false, state: "needs-auth", reason: "Authentication required", authUrl: authUrl, server: "" });
        else
            root.updateStatus({ connected: false, state: "disconnected", reason: hint || "", authUrl: "", server: "" });
        Config.utilities.vpn.enabled = false;
        if (Config.utilities.toasts.vpnChanged)
            Toaster.toast("VPN error", hint || ("Could not connect to " + displayName), "error");
    }

    function handleDisconnectResult(exitCode): void {
        root.disconnecting = false;
        root.connected = false;
        root.connectedSince = 0;
        root.status = Providers.normalizeStatus(null);
        if (Config.utilities.toasts.vpnChanged && exitCode === 0)
            Toaster.toast("VPN disconnected", "Disconnected from " + (root._disconnectName || "VPN"), "vpn_key_off");
        if (root._pendingSwitch.length > 0 && root._pendingSwitch === root.selectedProvider) {
            root._pendingSwitch = "";
            if (exitCode === 0)
                root.connect();
            else
                Config.utilities.vpn.enabled = false;
        } else if (!root._keepEnabledOnDisconnect) {
            Config.utilities.vpn.enabled = false;
        }
    }

    Component.onCompleted: {
        root.ensureSelection();
        if (Config.utilities.vpn.enabled && root.selected && root.selectedProvider.length > 0)
            root.connect();
    }

    Timer {
        interval: 2000
        repeat: true
        running: root.enabled && root.selected !== null
        onTriggered: { root.checkStatus(); root.refreshStats(); }
    }

    CommandProcess {
        id: connectProc
        onCompleted: (exitCode, out, err) => root.handleConnectResult(exitCode, out + "\n" + err)
    }

    CommandProcess {
        id: disconnectProc
        onCompleted: (exitCode, out, err) => root.handleDisconnectResult(exitCode)
    }

    CommandProcess {
        id: statusProc
        onCompleted: (exitCode, out, err) => {
            const endpoint = root.active;
            if (exitCode !== 0 || !endpoint)
                return;
            root.updateStatus(root._genericStatus || !endpoint.parse
                ? Providers.parseInterfaceStatus(out, endpoint.interface)
                : endpoint.parse(out, endpoint.interface));
        }
    }

    CommandProcess {
        id: statsProc
        onCompleted: (exitCode, out, err) => {
            if (exitCode !== 0)
                return;
            const lines = String(out || "").split(/\r?\n/);
            root.bytesIn = Units.formatData(Number(lines[0] || 0));
            root.bytesOut = Units.formatData(Number(lines[1] || 0));
        }
    }

    CommandProcess {
        id: serverProc
        onCompleted: (exitCode, out, err) => {
            const endpoint = root.active;
            if (exitCode === 0 && endpoint && endpoint.parseServer)
                root.serverLocation = endpoint.parseServer(out) || root.serverLocation;
        }
    }
}
