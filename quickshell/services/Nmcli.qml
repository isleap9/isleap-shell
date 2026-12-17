pragma Singleton

import QtQuick
import Quickshell
import qs.config
import "NmcliParse.js" as Parse
import "ToolCheck.js" as Tools

// Full NetworkManager state and operations via nmcli. Network.qml keeps the
// original isleap facade on top.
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

    property bool _toolAvailable: false
    property string _connectingSsid: ""
    property string _detailDevice: ""
    property var _ethernetRows: []
    property string _speedDevice: ""
    property var _ssidNames: []
    property int _ssidIndex: 0
    property var _ssidResults: []
    property var _ssidToName: ({})
    property string _currentSsidName: ""
    property string _infoName: ""

    signal connectionFailed(string ssid)

    function refresh(): void { if (root._toolAvailable && !devicesProc.running) devicesProc.running = true; }
    function refreshRadio(): void { if (root._toolAvailable && !radioProc.running) radioProc.running = true; }
    function refreshNetworks(): void { if (root._toolAvailable && !wifiProc.running) wifiProc.running = true; }
    function refreshSavedConnections(): void { if (root._toolAvailable && !savedProc.running) savedProc.running = true; }
    function scan(): void { if (root._toolAvailable && !rescanProc.running) rescanProc.running = true; }
    function toggleWifi(): void { root.setWifiEnabled(!root.wifiEnabled); }

    function setWifiEnabled(value: bool): void {
        if (!root._toolAvailable)
            return;
        const next = !!value;
        root.wifiEnabled = next;
        if (radioSetProc.running)
            return;
        radioSetProc.command = ["nmcli", "radio", "wifi", next ? "on" : "off"];
        radioSetProc.running = true;
    }

    function connect(ssid: string, password): void {
        const item = { ssid: String(ssid ?? ""), password: String(password ?? "") };
        if (!root._toolAvailable || item.ssid.length === 0)
            return;
        root.wifiConnectionQueue = [...root.wifiConnectionQueue, item];
        if (!root.connecting && root.pendingConnection === null)
            root.processQueue();
    }

    function processQueue(): void {
        if (root.wifiConnectionQueue.length === 0) {
            root.pendingConnection = null; root._connectingSsid = ""; root.connecting = false;
            return;
        }
        const item = root.wifiConnectionQueue[0];
        root.wifiConnectionQueue = root.wifiConnectionQueue.slice(1);
        root.pendingConnection = item;
        root._connectingSsid = item.ssid;
        root.connecting = true;
        root.networks = root.networks.map(net => Object.assign({}, net, { connecting: net.ssid.toLowerCase() === item.ssid.toLowerCase() }));
        connectProc.command = Parse.buildConnectCommand(item.ssid, item.password);
        connectProc.running = true;
    }

    function handleConnectResult(exitCode, output): void {
        const item = root.pendingConnection;
        const ssid = item ? item.ssid : "";
        root.pendingConnection = null;
        root._connectingSsid = "";
        if (exitCode !== 0 && ssid.length > 0)
            root.connectionFailed(ssid);
        root.refresh(); root.refreshSavedConnections(); root.refreshNetworks();
        Qt.callLater(root.processQueue);
    }

    function disconnect(): void {
        if (!root._toolAvailable || disconnectProc.running)
            return;
        const iface = root.activeInterface || (root.wirelessInterfaces[0] ?? "");
        if (iface.length === 0)
            return;
        disconnectProc.command = ["nmcli", "device", "disconnect", iface];
        disconnectProc.running = true;
    }

    function forget(ssid: string): void {
        if (!root._toolAvailable || deleteProc.running)
            return;
        const name = Parse.resolveForgetName(ssid, root._ssidToName, root.savedConnections);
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
        if (root._toolAvailable && !infoProc.running) {
            root._infoName = requested;
            infoProc.command = ["nmcli", "-s", "-t", "connection", "show", requested];
            infoProc.running = true;
        }
        return {};
    }

    function updateSavedFlags(): void {
        const savedLower = root.savedConnectionSsids.map(ssid => String(ssid).toLowerCase());
        root.networks = root.networks.map(net => Object.assign({}, net, { saved: savedLower.indexOf(net.ssid.toLowerCase()) !== -1 }));
        const security = {};
        for (const ssid of root.savedConnectionSsids) {
            const key = String(ssid).toLowerCase();
            const match = root.networks.find(net => net.ssid.toLowerCase() === key);
            security[key] = match ? match.security : "";
        }
        root.savedConnectionSecurity = security;
    }

    function updateEthernetDevices(): void {
        root.ethernetDevices = Parse.ethernetDeviceList(root._ethernetRows, root._speedDevice, root.ethernetSpeed, root._detailDevice, root.ethernetDeviceDetails);
        root.activeEthernet = root.ethernetDevices.find(device => device.connected) ?? null;
    }

    function applyDevices(text): void {
        const rows = Parse.parseDevices(text);
        root.deviceStatus = rows;
        const summary = Parse.summarizeDevices(rows);
        root.wirelessInterfaces = summary.wirelessInterfaces;
        root.ethernetInterfaces = summary.ethernetInterfaces;
        root._ethernetRows = summary.ethernetRows;
        root.isConnected = summary.isConnected;
        root.activeInterface = summary.activeInterface;
        root.activeConnection = summary.activeConnection;
        root._detailDevice = root.activeInterface;
        if (root._detailDevice.length > 0 && !showProc.running) {
            showProc.command = ["nmcli", "device", "show", root._detailDevice];
            showProc.running = true;
        }
        root._speedDevice = summary.ethernetDevice;
        if (root._speedDevice.length > 0 && !speedProc.running) {
            speedProc.command = ["cat", "/sys/class/net/" + root._speedDevice + "/speed"];
            speedProc.running = true;
        }
        root.updateEthernetDevices();
    }

    function applyDeviceDetails(text): void {
        const blocks = Parse.parseDeviceShowBlocks(text);
        if (blocks.length === 0)
            return;
        const details = Parse.extractDetails(blocks[0]);
        const row = root.deviceStatus.find(entry => entry.device === details.device);
        if (row && row.type === "wifi") {
            root.wirelessDeviceDetails = details;
        } else if (row && row.type === "ethernet") {
            root.ethernetDeviceDetails = details;
            root.updateEthernetDevices();
        }
    }

    function applyNetworks(text): void {
        root.networks = Parse.mergeNetworks(Parse.parseWifiList(text), root.savedConnectionSsids, root._connectingSsid);
        root.active = root.networks.find(net => net.active) ?? null;
        root.updateSavedFlags();
    }

    function applySaved(text): void {
        const rows = Parse.parseSavedConnections(text);
        root.savedConnections = rows.map(row => row.name);
        root._ssidNames = rows.filter(row => row.type === "802-11-wireless").map(row => row.name);
        root._ssidIndex = 0; root._ssidResults = []; root._ssidToName = {};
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
        const next = Object.assign({}, root.connectionInfoCache);
        next[root._infoName] = Parse.parseConnectionInfo(text);
        root.connectionInfoCache = next;
    }

    Component.onCompleted: toolProbeProc.running = true

    Timer { interval: 5000; repeat: true; running: root._toolAvailable; onTriggered: root.refresh() }
    Timer {
        interval: Math.max(1000, Config.nexus.networkRescanInterval || 15000)
        repeat: true
        running: root._toolAvailable && root.available && root.wifiEnabled && root.wirelessInterfaces.length > 0
        onTriggered: root.scan()
    }

    CommandProcess {
        id: toolProbeProc
        command: ["sh", "-c", "command -v nmcli >/dev/null 2>&1 && printf 'nmcli\\n'"]
        onCompleted: (exitCode, out, err) => {
            root._toolAvailable = Tools.hasTool(out, "nmcli");
            if (!root._toolAvailable)
                return;
            root.refresh(); root.refreshRadio(); root.refreshSavedConnections(); root.refreshNetworks();
        }
    }
    CommandProcess {
        id: devicesProc
        command: ["nmcli", "-t", "-f", "DEVICE,TYPE,STATE,CONNECTION", "device"]
        onCompleted: (exitCode, out, err) => { if (exitCode === 0) { root.available = true; root.applyDevices(out); } }
    }
    CommandProcess {
        id: radioProc
        command: ["nmcli", "radio", "wifi"]
        onCompleted: (exitCode, out, err) => { if (exitCode === 0 && String(out || "").trim().length > 0) root.wifiEnabled = Parse.parseRadio(out); }
    }
    CommandProcess { id: radioSetProc; onCompleted: (exitCode, out, err) => { radioProc.running = false; root.refreshRadio(); } }
    CommandProcess {
        id: wifiProc
        command: ["nmcli", "-t", "-f", "SSID,SIGNAL,SECURITY,ACTIVE", "device", "wifi", "list"]
        onCompleted: (exitCode, out, err) => { if (exitCode === 0) root.applyNetworks(out); }
    }
    CommandProcess { id: rescanProc; command: ["nmcli", "device", "wifi", "rescan"]; onCompleted: (exitCode, out, err) => root.refreshNetworks() }
    CommandProcess {
        id: savedProc
        command: ["nmcli", "-t", "-f", "NAME,TYPE", "connection", "show"]
        onCompleted: (exitCode, out, err) => { if (exitCode === 0) root.applySaved(out); }
    }
    CommandProcess {
        id: ssidProc
        onCompleted: (exitCode, out, err) => {
            const ssid = String(out || "").trim();
            if (ssid.length > 0 && root._currentSsidName.length > 0) {
                root._ssidResults.push(ssid);
                root._ssidToName[ssid.toLowerCase()] = root._currentSsidName;
            }
            root._ssidIndex++;
            root.nextSsid();
        }
    }
    CommandProcess { id: connectProc; onCompleted: (exitCode, out, err) => root.handleConnectResult(exitCode, String(out || "") + "\n" + String(err || "")) }
    CommandProcess { id: disconnectProc; onCompleted: (exitCode, out, err) => { root.refresh(); root.refreshNetworks(); } }
    CommandProcess { id: deleteProc; onCompleted: (exitCode, out, err) => { root.refreshSavedConnections(); root.refresh(); root.refreshNetworks(); } }
    CommandProcess { id: showProc; onCompleted: (exitCode, out, err) => { if (exitCode === 0) root.applyDeviceDetails(out); } }
    CommandProcess {
        id: speedProc
        onCompleted: (exitCode, out, err) => {
            if (exitCode !== 0) return;
            root.ethernetSpeed = Parse.formatLinkSpeed(out);
            root.updateEthernetDevices();
        }
    }
    CommandProcess { id: infoProc; onCompleted: (exitCode, out, err) => { if (exitCode === 0) root.applyInfo(out); } }
}
