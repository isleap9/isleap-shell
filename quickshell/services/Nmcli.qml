pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import "NmcliParse.js" as Parse

// Full NetworkManager state and operations via nmcli, following Caelestia's
// Nmcli service model. Network.qml keeps the original isleap facade on top.
Singleton {
    id: root

    property bool available: false
    property var deviceStatus: []
    property list<string> wirelessInterfaces: []
    property list<string> ethernetInterfaces: []
    property bool isConnected: false
    property bool connecting: false
    property string activeInterface: ""
    property string activeConnection: ""
    property bool wifiEnabled: true
    readonly property bool scanning: rescanProc.running
    property list<var> networks: []
    property var active: null
    property list<string> savedConnections: []
    property list<string> savedConnectionSsids: []
    property var savedConnectionSecurity: ({})
    property var wifiConnectionQueue: []
    property var pendingConnection: null
    property var wirelessDeviceDetails: null
    property var ethernetDeviceDetails: null
    property string ethernetSpeed: ""
    property string ethernetDataUsage: ""
    property var ethernetDevices: []
    property var activeEthernet: null
    readonly property bool hasAvailableEthernet: root.ethernetDevices.some(device => device.state !== "unavailable")
    property var connectionInfoCache: ({})

    property string _connectingSsid: ""
    property string _detailDevice: ""
    property var _ethernetRows: []
    property string _speedDevice: ""
    property var _savedRows: []
    property var _ssidNames: []
    property int _ssidIndex: 0
    property var _ssidResults: []
    property var _ssidToName: ({})
    property string _currentSsidName: ""
    property string _connectStdout: ""
    property string _connectStderr: ""
    property string _infoName: ""

    signal connectionFailed(string ssid)

    function isConnectedState(state): bool {
        return /^connected(\s|$)/.test(String(state ?? ""));
    }

    function refresh(): void {
        if (!devicesProc.running)
            devicesProc.running = true;
    }

    function refreshRadio(): void {
        if (!radioProc.running)
            radioProc.running = true;
    }

    function refreshNetworks(): void {
        if (!wifiProc.running)
            wifiProc.running = true;
    }

    function refreshSavedConnections(): void {
        if (!savedProc.running)
            savedProc.running = true;
    }

    function scan(): void {
        if (rescanProc.running)
            return;
        rescanProc.running = true;
    }

    function toggleWifi(): void {
        root.setWifiEnabled(!root.wifiEnabled);
    }

    function setWifiEnabled(value: bool): void {
        const next = !!value;
        root.wifiEnabled = next;
        if (radioSetProc.running)
            return;
        radioSetProc.command = ["nmcli", "radio", "wifi", next ? "on" : "off"];
        radioSetProc.running = true;
    }

    function connect(ssid: string, password): void {
        const item = { ssid: String(ssid ?? ""), password: String(password ?? "") };
        if (item.ssid.length === 0)
            return;
        root.wifiConnectionQueue = [...root.wifiConnectionQueue, item];
        if (!root.connecting && root.pendingConnection === null)
            root.processQueue();
    }

    function processQueue(): void {
        if (root.wifiConnectionQueue.length === 0) {
            root.pendingConnection = null;
            root._connectingSsid = "";
            root.connecting = false;
            return;
        }
        const item = root.wifiConnectionQueue[0];
        root.wifiConnectionQueue = root.wifiConnectionQueue.slice(1);
        root.pendingConnection = item;
        root._connectingSsid = item.ssid;
        root.connecting = true;
        root._connectStdout = "";
        root._connectStderr = "";
        const command = ["nmcli", "--wait", "30", "device", "wifi", "connect", item.ssid];
        if (item.password.length > 0)
            command.push("password", item.password);
        connectProc.command = command;
        connectProc.running = true;
        root.updateConnectingFlags();
    }

    function updateConnectingFlags(): void {
        if (root._connectingSsid.length === 0)
            return;
        root.networks = root.networks.map(net => Object.assign({}, net, {
            connecting: net.ssid.toLowerCase() === root._connectingSsid.toLowerCase()
        }));
    }

    function handleConnectResult(exitCode): void {
        const item = root.pendingConnection;
        const ssid = item ? item.ssid : "";
        const output = root._connectStdout + "\n" + root._connectStderr;
        root.pendingConnection = null;
        root._connectingSsid = "";
        if (exitCode !== 0 && ssid.length > 0)
            root.connectionFailed(ssid);
        // Keep the output in scope for password detection by callers.
        root._lastConnectFailed = exitCode !== 0;
        root._lastConnectNeedsPassword = exitCode !== 0 && Parse.detectPasswordRequired(output);
        root.refresh();
        root.refreshSavedConnections();
        root.refreshNetworks();
        Qt.callLater(root.processQueue);
    }

    property bool _lastConnectFailed: false
    property bool _lastConnectNeedsPassword: false

    function disconnect(): void {
        if (disconnectProc.running)
            return;
        let iface = root.activeInterface;
        if (iface.length === 0 && root.wirelessInterfaces.length > 0)
            iface = root.wirelessInterfaces[0];
        if (iface.length === 0)
            return;
        disconnectProc.command = ["nmcli", "device", "disconnect", iface];
        disconnectProc.running = true;
    }

    function forget(ssid: string): void {
        if (deleteProc.running)
            return;
        const key = String(ssid ?? "").toLowerCase();
        let name = root._ssidToName[key] || "";
        if (name.length === 0) {
            const match = root.savedConnections.find(entry => entry.toLowerCase() === key);
            name = match || "";
        }
        if (name.length === 0)
            return;
        deleteProc.command = ["nmcli", "connection", "delete", name];
        deleteProc.running = true;
    }

    function connectionInfo(name: string): var {
        const requested = String(name ?? "");
        if (!requested)
            return {};
        const cached = root.connectionInfoCache[requested];
        if (cached)
            return cached;
        if (!infoProc.running) {
            root._infoName = requested;
            infoProc.command = ["nmcli", "-s", "-t", "connection", "show", requested];
            infoProc.running = true;
        }
        return {};
    }

    function updateSavedFlags(): void {
        const savedLower = root.savedConnectionSsids.map(ssid => String(ssid).toLowerCase());
        root.networks = root.networks.map(net => Object.assign({}, net, {
            saved: savedLower.indexOf(net.ssid.toLowerCase()) !== -1
        }));
        const security = {};
        for (const ssid of root.savedConnectionSsids) {
            const key = String(ssid).toLowerCase();
            const match = root.networks.find(net => net.ssid.toLowerCase() === key);
            security[key] = match ? match.security : "";
        }
        root.savedConnectionSecurity = security;
    }

    function applyDevices(text): void {
        const rows = Parse.parseDevices(text);
        root.deviceStatus = rows;
        root.wirelessInterfaces = rows.filter(row => row.type === "wifi").map(row => row.device);
        root.ethernetInterfaces = rows.filter(row => row.type === "ethernet").map(row => row.device);
        root._ethernetRows = rows.filter(row => row.type === "ethernet");
        const connectedRows = rows.filter(row => row.type !== "loopback" && root.isConnectedState(row.state));
        const wifiRow = connectedRows.find(row => row.type === "wifi") ?? null;
        const ethernetRow = connectedRows.find(row => row.type === "ethernet") ?? null;
        const chosen = wifiRow ?? ethernetRow ?? connectedRows[0] ?? null;
        root.isConnected = connectedRows.length > 0;
        root.activeInterface = chosen ? chosen.device : "";
        root.activeConnection = chosen ? chosen.connection : "";
        root._detailDevice = root.activeInterface;
        if (root._detailDevice.length > 0 && !showProc.running) {
            showProc.command = ["nmcli", "device", "show", root._detailDevice];
            showProc.running = true;
        }
        const eth = ethernetRow ?? root._ethernetRows[0] ?? null;
        root._speedDevice = eth ? eth.device : "";
        if (root._speedDevice.length > 0 && !speedProc.running) {
            speedProc.command = ["cat", "/sys/class/net/" + root._speedDevice + "/speed"];
            speedProc.running = true;
        }
        root.updateEthernetDevices();
    }

    function updateEthernetDevices(): void {
        const list = root._ethernetRows.map(row => ({
            name: row.device,
            state: row.state,
            connection: row.connection,
            connected: root.isConnectedState(row.state),
            speed: row.device === root._speedDevice ? root.ethernetSpeed : "",
            details: row.device === root._detailDevice ? root.ethernetDeviceDetails : null
        }));
        root.ethernetDevices = list;
        root.activeEthernet = list.find(device => device.connected) ?? null;
    }

    function applyDeviceDetails(text): void {
        const blocks = Parse.parseDeviceShowBlocks(text);
        if (blocks.length === 0)
            return;
        const details = Parse.extractDetails(blocks[0]);
        const row = (root.deviceStatus ?? []).find(entry => entry.device === details.device);
        if (row && row.type === "wifi") {
            root.wirelessDeviceDetails = details;
        } else if (row && row.type === "ethernet") {
            root.ethernetDeviceDetails = details;
            root.updateEthernetDevices();
        }
    }

    function applyNetworks(text): void {
        const rows = Parse.parseWifiList(text);
        const savedLower = root.savedConnectionSsids.map(ssid => String(ssid).toLowerCase());
        const bySsid = {};
        for (const row of rows) {
            const key = row.ssid.toLowerCase();
            const existing = bySsid[key];
            if (!existing || row.signal > existing.signal || (row.active && !existing.active))
                bySsid[key] = row;
        }
        const list = Object.keys(bySsid).map(key => {
            const row = bySsid[key];
            return {
                ssid: row.ssid,
                signal: row.signal,
                security: row.security,
                active: row.active,
                saved: savedLower.indexOf(key) !== -1,
                connecting: root._connectingSsid.length > 0 && root._connectingSsid.toLowerCase() === key
            };
        });
        root.networks = list;
        root.active = list.find(net => net.active) ?? null;
        root.updateSavedFlags();
    }

    function applySaved(text): void {
        const rows = Parse.parseSavedConnections(text);
        root._savedRows = rows;
        root.savedConnections = rows.map(row => row.name);
        root._ssidNames = rows.filter(row => row.type === "802-11-wireless").map(row => row.name);
        root._ssidIndex = 0;
        root._ssidResults = [];
        root._ssidToName = {};
        root.nextSsid();
    }

    function nextSsid(): void {
        if (root._ssidIndex >= root._ssidNames.length) {
            root.savedConnectionSsids = root._ssidResults;
            root.updateSavedFlags();
            return;
        }
        root._currentSsidName = root._ssidNames[root._ssidIndex];
        ssidProc.command = ["nmcli", "-g", "802-11-wireless.ssid", "connection", "show", root._currentSsidName];
        ssidProc.running = true;
    }

    function applyInfo(text): void {
        const result = {};
        for (const line of String(text ?? "").split(/\r?\n/)) {
            if (!line.trim())
                continue;
            const fields = Parse.splitTerse(line);
            if (fields.length >= 2)
                result[fields[0]] = fields.slice(1).join(":");
        }
        const next = Object.assign({}, root.connectionInfoCache);
        next[root._infoName] = result;
        root.connectionInfoCache = next;
    }

    Component.onCompleted: {
        root.refresh();
        root.refreshRadio();
        root.refreshSavedConnections();
        root.refreshNetworks();
    }

    Timer {
        interval: 5000
        repeat: true
        running: true
        triggeredOnStart: true
        onTriggered: root.refresh()
    }

    Timer {
        interval: Math.max(1000, Config.nexus.networkRescanInterval || 15000)
        repeat: true
        running: root.available && root.wifiEnabled && root.wirelessInterfaces.length > 0
        onTriggered: root.scan()
    }

    Process {
        id: devicesProc
        command: ["nmcli", "-t", "-f", "DEVICE,TYPE,STATE,CONNECTION", "device"]
        stdout: StdioCollector {
            onStreamFinished: root.applyDevices(this.text)
        }
        stderr: StdioCollector {}
        onExited: (exitCode, exitStatus) => {
            if (exitCode === 0)
                root.available = true;
        }
    }

    Process {
        id: radioProc
        command: ["nmcli", "radio", "wifi"]
        stdout: StdioCollector {
            onStreamFinished: {
                const text = String(this.text || "").trim();
                if (text.length > 0)
                    root.wifiEnabled = Parse.parseRadio(text);
            }
        }
        stderr: StdioCollector {}
    }

    Process {
        id: radioSetProc
        command: []
        stdout: StdioCollector {}
        stderr: StdioCollector {}
        onExited: {
            radioProc.running = false;
            root.refreshRadio();
        }
    }

    Process {
        id: wifiProc
        command: ["nmcli", "-t", "-f", "SSID,SIGNAL,SECURITY,ACTIVE", "device", "wifi", "list"]
        stdout: StdioCollector {
            onStreamFinished: root.applyNetworks(this.text)
        }
        stderr: StdioCollector {}
    }

    Process {
        id: rescanProc
        command: ["nmcli", "device", "wifi", "rescan"]
        stdout: StdioCollector {}
        stderr: StdioCollector {}
        onExited: {
            root.refreshNetworks();
        }
    }

    Process {
        id: savedProc
        command: ["nmcli", "-t", "-f", "NAME,TYPE", "connection", "show"]
        stdout: StdioCollector {
            onStreamFinished: root.applySaved(this.text)
        }
        stderr: StdioCollector {}
    }

    Process {
        id: ssidProc
        command: []
        stdout: StdioCollector {
            onStreamFinished: {
                const ssid = String(this.text || "").trim();
                if (ssid.length > 0 && root._currentSsidName.length > 0) {
                    root._ssidResults.push(ssid);
                    root._ssidToName[ssid.toLowerCase()] = root._currentSsidName;
                }
            }
        }
        stderr: StdioCollector {}
        onExited: {
            root._ssidIndex++;
            root.nextSsid();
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
        onExited: (exitCode, exitStatus) => root.handleConnectResult(exitCode)
    }

    Process {
        id: disconnectProc
        command: []
        stdout: StdioCollector {}
        stderr: StdioCollector {}
        onExited: {
            root.refresh();
            root.refreshNetworks();
        }
    }

    Process {
        id: deleteProc
        command: []
        stdout: StdioCollector {}
        stderr: StdioCollector {}
        onExited: {
            root.refreshSavedConnections();
            root.refresh();
            root.refreshNetworks();
        }
    }

    Process {
        id: showProc
        command: []
        stdout: StdioCollector {
            onStreamFinished: root.applyDeviceDetails(this.text)
        }
        stderr: StdioCollector {}
    }

    Process {
        id: speedProc
        command: []
        stdout: StdioCollector {
            onStreamFinished: {
                root.ethernetSpeed = Parse.formatLinkSpeed(this.text);
                root.updateEthernetDevices();
            }
        }
        stderr: StdioCollector {}
    }

    Process {
        id: infoProc
        command: []
        stdout: StdioCollector {
            onStreamFinished: root.applyInfo(this.text)
        }
        stderr: StdioCollector {}
    }
}
