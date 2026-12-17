pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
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
    property var status: ({ connected: false, state: "disconnected", reason: "", authUrl: "", server: "" })
    property double connectedSince: 0
    property string bytesIn: ""
    property string bytesOut: ""
    property int pingMs: -1
    property string serverLocation: ""

    property string _pendingSwitch: ""
    property string _lastToastState: ""
    property string _connectStdout: ""
    property string _connectStderr: ""
    property string _disconnectStderr: ""
    property bool _genericStatus: false
    property bool _keepEnabledOnDisconnect: false

    function setConfigProviders(next): void {
        Config.utilities.vpn.providers = next;
    }

    function generateId(): string {
        return "vpn-" + Date.now().toString(36) + "-" + Math.floor(Math.random() * 1e6).toString(36);
    }

    function normalizeEntry(data, id): var {
        return {
            id: id,
            name: String(data.name || ""),
            displayName: String(data.displayName || ""),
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
        const next = Array.from(Config.utilities.vpn.providers ?? []).filter((entry, i) => i !== index);
        root.setConfigProviders(next);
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
        if (id === root.selectedProvider)
            return;
        Config.utilities.vpn.selectedProvider = id;
        if (root.connected || root.connecting || root.disconnecting) {
            root._pendingSwitch = id;
            Config.utilities.vpn.enabled = true;
            if (root.connected || root.connecting)
                root._disconnect(true);
        }
    }

    function ensureSelection(): void {
        const list = root.providers;
        if (list.length === 0) {
            if (root.selectedProvider.length > 0)
                Config.utilities.vpn.selectedProvider = "";
            return;
        }
        if (!list.some(provider => provider.id === root.selectedProvider))
            Config.utilities.vpn.selectedProvider = list[0].id;
    }

    function connect(): void {
        const endpoint = root.selected;
        if (!endpoint || root.connected || root.connecting || root.disconnecting)
            return;
        Config.utilities.vpn.enabled = true;
        root.connecting = true;
        root._connectStdout = "";
        root._connectStderr = "";
        root._lastToastState = "";
        connectProc.command = endpoint.connectCmd;
        connectProc.running = true;
    }

    function disconnect(): void {
        root._disconnect(false);
    }

    function _disconnect(keepEnabled: boolean): void {
        const endpoint = root.selected;
        if (!endpoint || root.disconnecting)
            return;
        root._keepEnabledOnDisconnect = keepEnabled;
        if (!keepEnabled)
            Config.utilities.vpn.enabled = false;
        root.disconnecting = true;
        root._disconnectStderr = "";
        disconnectProc.command = endpoint.disconnectCmd;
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
        if (endpoint.statusCmd && endpoint.statusCmd.length > 0) {
            root._genericStatus = false;
            statusProc.command = endpoint.statusCmd;
        } else {
            root._genericStatus = true;
            statusProc.command = ["ip", "link", "show"];
        }
        statusProc.running = true;
    }

    function updateStatus(next): void {
        const incoming = next || {};
        const value = {
            connected: !!incoming.connected,
            state: String(incoming.state || (incoming.connected ? "connected" : "disconnected")),
            reason: String(incoming.reason || ""),
            authUrl: String(incoming.authUrl || ""),
            server: String(incoming.server || "")
        };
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
        const displayName = endpoint ? endpoint.displayName : "VPN";
        const key = value.state + "|" + value.connected + "|" + value.reason;
        if (key === root._lastToastState)
            return;
        root._lastToastState = key;
        if (value.connected) {
            Toaster.toast("VPN connected", "Connected to " + displayName, "vpn_key");
        } else if (wasConnected) {
            Toaster.toast("VPN disconnected", "Disconnected from " + displayName, "vpn_key_off");
        } else if (value.state === "needs-auth") {
            Toaster.toast("VPN authentication required", displayName + ": " + (value.reason || "Login required"), "vpn_lock");
        } else if (value.state === "error") {
            Toaster.toast("VPN error", displayName + ": " + (value.reason || "Unknown error"), "error");
        }
    }

    function refreshStats(): void {
        const endpoint = root.active;
        if (!endpoint)
            return;
        if (root.connected && endpoint.interface.length > 0) {
            statsProc.command = [
                "cat",
                "/sys/class/net/" + endpoint.interface + "/statistics/rx_bytes",
                "/sys/class/net/" + endpoint.interface + "/statistics/tx_bytes"
            ];
            statsProc.running = true;
        }
        if (endpoint.serverCmd && endpoint.serverCmd.length > 0 && endpoint.parseServer) {
            serverProc.command = endpoint.serverCmd;
            serverProc.running = true;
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
        onTriggered: {
            root.checkStatus();
            root.refreshStats();
        }
    }

    Process {
        id: connectProc
        command: []
        stdout: StdioCollector {
            onStreamFinished: root._connectStdout = this.text
        }
        stderr: StdioCollector {
            onStreamFinished: root._connectStderr = this.text
        }
        onExited: (exitCode, exitStatus) => {
            root.connecting = false;
            const output = root._connectStdout + "\n" + root._connectStderr;
            const endpoint = root.active;
            if (exitCode === 0) {
                root.checkStatus();
                return;
            }
            const authUrl = Providers.extractAuthUrl(output);
            const hint = endpoint && endpoint.connectHint ? endpoint.connectHint(root._connectStderr) : "";
            const displayName = endpoint ? endpoint.displayName : "VPN";
            if (authUrl) {
                root.updateStatus({ connected: false, state: "needs-auth", reason: "Authentication required", authUrl: authUrl, server: "" });
            } else {
                root.updateStatus({ connected: false, state: "disconnected", reason: hint || "", authUrl: "", server: "" });
            }
            Config.utilities.vpn.enabled = false;
            if (Config.utilities.toasts.vpnChanged)
                Toaster.toast("VPN error", hint || ("Could not connect to " + displayName), "error");
        }
    }

    Process {
        id: disconnectProc
        command: []
        stderr: StdioCollector {
            onStreamFinished: root._disconnectStderr = this.text
        }
        stdout: StdioCollector {}
        onExited: (exitCode, exitStatus) => {
            root.disconnecting = false;
            root.connected = false;
            root.connectedSince = 0;
            root.status = ({ connected: false, state: "disconnected", reason: "", authUrl: "", server: "" });
            if (Config.utilities.toasts.vpnChanged && exitCode === 0) {
                const endpoint = root.active;
                Toaster.toast("VPN disconnected", "Disconnected from " + (endpoint ? endpoint.displayName : "VPN"), "vpn_key_off");
            }
            if (root._pendingSwitch.length > 0 && root._pendingSwitch === root.selectedProvider) {
                root._pendingSwitch = "";
                root.connect();
            } else if (!root._keepEnabledOnDisconnect) {
                Config.utilities.vpn.enabled = false;
            }
        }
    }

    Process {
        id: statusProc
        command: []
        stdout: StdioCollector {
            onStreamFinished: {
                const endpoint = root.active;
                if (!endpoint)
                    return;
                const next = root._genericStatus || !endpoint.parse
                    ? Providers.parseInterfaceStatus(this.text, endpoint.interface)
                    : endpoint.parse(this.text, endpoint.interface);
                root.updateStatus(next);
            }
        }
        stderr: StdioCollector {}
    }

    Process {
        id: statsProc
        command: []
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = String(this.text || "").split(/\r?\n/);
                root.bytesIn = Units.formatData(Number(lines[0] || 0));
                root.bytesOut = Units.formatData(Number(lines[1] || 0));
            }
        }
        stderr: StdioCollector {}
    }

    Process {
        id: serverProc
        command: []
        stdout: StdioCollector {
            onStreamFinished: {
                const endpoint = root.active;
                if (endpoint && endpoint.parseServer)
                    root.serverLocation = endpoint.parseServer(this.text) || root.serverLocation;
            }
        }
        stderr: StdioCollector {}
    }
}
