pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import "BrightnessParse.js" as Parse
import "ToolCheck.js" as Tools

// Per-monitor brightness controllers (brightnessctl, ddcutil, asdbctl). The
// legacy single-value API delegates to the focused monitor for OSD/controls.
Singleton {
    id: root

    readonly property bool available: root.targetMonitor()?.available === true
    readonly property int percent: { const monitor = root.targetMonitor(); return monitor && monitor.available ? monitor.percent : 0; }
    readonly property int max: { const monitor = root.targetMonitor(); return monitor ? monitor.max || 100 : 0; }
    readonly property string backend: { const monitor = root.targetMonitor(); return monitor ? monitor.method : ""; }
    readonly property bool setting: root._setting
    readonly property bool _hasDdc: root.monitors.some(monitor => monitor.available && monitor.method === "ddcutil")

    property var monitors: []
    property bool _setting: false
    property bool _asdbAvailable: false
    property var _queryQueue: []
    property var _setQueue: []
    property string _queryScreen: ""
    property string _queryMethod: ""
    property var _brightctlInfo: null
    property string _brightctlDevice: ""
    property var _tools: ({})

    function clampPercent(value): int {
        const number = Math.round(Number(value));
        return isFinite(number) ? Math.max(1, Math.min(100, number)) : 1;
    }
    function stepSize(): int { return Math.max(1, Math.round((Config.services.brightnessIncrement || 0.1) * 100)); }
    function monitorFor(screenName): var { return root.monitors.find(monitor => monitor.screenName === screenName) ?? null; }
    function findMonitor(query): var { return Parse.matchMonitor(root.monitors, query); }
    function setMonitorPercent(screenName, value): int { return root.enqueueSet(screenName, value); }

    function makeMonitor(base): var {
        const monitor = Object.assign({
            screenName: "", connector: "", model: "", method: "", display: 0, device: "",
            percent: 0, max: 100, brightness: 0, available: false
        }, base || {});
        monitor.brightness = Math.max(0, Math.min(1, (Number(monitor.percent) || 0) / 100));
        monitor.setPercent = value => { root.setMonitorPercent(monitor.screenName, value); };
        monitor.setBrightness = value => { root.setMonitorPercent(monitor.screenName, Math.round(Number(value) * 100)); };
        monitor.increment = () => { root.setMonitorPercent(monitor.screenName, monitor.percent + root.stepSize()); };
        monitor.decrement = () => { root.setMonitorPercent(monitor.screenName, monitor.percent - root.stepSize()); };
        return monitor;
    }

    function updateMonitor(screenName, patch): void {
        root.monitors = root.monitors.map(monitor => monitor.screenName === screenName
            ? root.makeMonitor(Object.assign({}, monitor, patch)) : monitor);
    }

    function targetMonitor(): var {
        const focused = Hypr.focusedMonitor?.name || "";
        const focusedMonitor = root.monitors.find(monitor => monitor.screenName === focused) ?? null;
        if (focusedMonitor && focusedMonitor.available)
            return focusedMonitor;
        return root.monitors.find(monitor => monitor.available) ?? focusedMonitor ?? root.monitors[0] ?? null;
    }

    function enqueueQuery(screenName): void {
        if (screenName.length === 0)
            return;
        if (root._queryQueue.indexOf(screenName) === -1)
            root._queryQueue = [...root._queryQueue, screenName];
        root.processQueryQueue();
    }

    function pollOnce(): void {
        if (root._setting)
            return;
        for (const monitor of root.monitors) {
            if (monitor.available)
                root.enqueueQuery(monitor.screenName);
        }
    }

    function processQueryQueue(): void {
        if (queryProc.running || root._queryQueue.length === 0)
            return;
        const screenName = root._queryQueue[0];
        root._queryQueue = root._queryQueue.slice(1);
        const monitor = root.monitorFor(screenName);
        const command = monitor ? Parse.buildQueryCommand(monitor.method, monitor) : null;
        if (!command) {
            Qt.callLater(root.processQueryQueue);
            return;
        }
        root._queryScreen = screenName;
        root._queryMethod = monitor.method;
        queryProc.command = command;
        queryProc.running = true;
    }

    function applyQueryResult(text): void {
        const monitor = root.monitorFor(root._queryScreen);
        if (!monitor)
            return;
        const patch = Parse.queryPatch(monitor, Parse.parseQueryResult(root._queryMethod, text));
        if (Object.keys(patch).length > 0)
            root.updateMonitor(root._queryScreen, patch);
    }

    function enqueueSet(screenName, targetPercent): int {
        const monitor = root.monitorFor(screenName);
        if (!monitor || !monitor.available)
            return -1;
        const clamped = root.clampPercent(targetPercent);
        root.updateMonitor(screenName, { percent: clamped, available: true });
        root._setQueue = Parse.coalesceSetQueue(root._setQueue, { screenName: screenName, percent: clamped });
        root.processSetQueue();
        return clamped;
    }

    function processSetQueue(): void {
        if (setProc.running || root._setQueue.length === 0)
            return;
        const item = root._setQueue[0];
        root._setQueue = root._setQueue.slice(1);
        const monitor = root.monitorFor(item.screenName);
        const command = monitor ? Parse.buildSetCommand(monitor.method, monitor, item.percent) : null;
        if (!command) {
            Qt.callLater(root.processSetQueue);
            return;
        }
        root._setting = true;
        setProc.command = command;
        setProc.running = true;
    }

    function applyValue(monitor, value): int {
        const target = Parse.parseValueArg(String(value), monitor.percent);
        return target === null ? -1 : root.setMonitorPercent(monitor.screenName, target);
    }

    function initMonitors(): void {
        root.monitors = (Quickshell.screens ?? []).map(screen => root.makeMonitor({
            screenName: screen.name, connector: screen.name, model: String(screen.model || "")
        }));
    }

    function applyBrightctlProbe(): void {
        const screenName = root._brightctlInfo ? Parse.brightctlTarget(root.monitors) : "";
        if (!screenName)
            return;
        root.updateMonitor(screenName, {
            method: "brightnessctl", device: root._brightctlDevice,
            percent: root.clampPercent(root._brightctlInfo.percent), max: root._brightctlInfo.max || 100, available: true
        });
        root.enqueueQuery(screenName);
    }

    function applyDdcDetect(text): void {
        for (const item of Parse.ddcAssignments(root.monitors, text, root._asdbAvailable)) {
            root.updateMonitor(item.screenName, { method: "ddcutil", display: item.display, connector: item.connector, model: item.model });
            root.enqueueQuery(item.screenName);
        }
    }

    function legacyStep(step): int { return (step === undefined || step === null) ? root.stepSize() : Number(step); }

    function setPercent(value: real): void {
        const monitor = root.targetMonitor();
        if (monitor && monitor.available)
            root.enqueueSet(monitor.screenName, root.clampPercent(value));
    }

    function increment(step): void {
        const monitor = root.targetMonitor();
        if (monitor && monitor.available)
            root.enqueueSet(monitor.screenName, monitor.percent + root.legacyStep(step));
    }

    function decrement(step): void {
        const monitor = root.targetMonitor();
        if (monitor && monitor.available)
            root.enqueueSet(monitor.screenName, monitor.percent - root.legacyStep(step));
    }

    Component.onCompleted: {
        root.initMonitors();
        toolProbeProc.running = true;
    }

    Timer {
        interval: root._hasDdc ? 4000 : 1500
        repeat: true
        running: root.available && !root._setting
        onTriggered: root.pollOnce()
    }

    CommandProcess {
        id: toolProbeProc
        command: ["sh", "-c", "for t in brightnessctl ddcutil asdbctl; do command -v \"$t\" >/dev/null 2>&1 && printf '%s\\n' \"$t\"; done"]
        onCompleted: (exitCode, out, err) => {
            root._tools = Tools.findTools(out);
            if (root._tools["brightnessctl"] === true)
                brightnessctlProbe.running = true;
            if (root._tools["ddcutil"] === true)
                ddcDetectProc.running = true;
            if (root._tools["asdbctl"] === true && root.monitors.some(monitor => String(monitor.model).includes("StudioDisplay")))
                asdbProbe.running = true;
        }
    }

    CommandProcess {
        id: brightnessctlProbe
        command: ["brightnessctl", "--machine-readable", "--class=backlight", "info"]
        onCompleted: (exitCode, out, err) => {
            if (exitCode !== 0)
                return;
            root._brightctlInfo = Parse.parseBrightnessctlInfo(out);
            root._brightctlDevice = String(out || "").split(/\r?\n/)[0].split(",")[0] || "";
            root.applyBrightctlProbe();
        }
    }

    CommandProcess {
        id: ddcDetectProc
        command: ["ddcutil", "detect", "--brief"]
        onCompleted: (exitCode, out, err) => { if (exitCode === 0) root.applyDdcDetect(out); }
    }

    CommandProcess {
        id: asdbProbe
        command: ["asdbctl", "get"]
        onCompleted: (exitCode, out, err) => {
            const match = exitCode === 0 ? String(out || "").match(/(\d{1,3})/) : null;
            if (!match)
                return;
            root._asdbAvailable = true;
            for (const monitor of root.monitors) {
                if (String(monitor.model).includes("StudioDisplay"))
                    root.updateMonitor(monitor.screenName, { method: "asdbctl", percent: root.clampPercent(parseInt(match[1], 10)), max: 100, available: true });
            }
        }
    }

    CommandProcess {
        id: queryProc
        onCompleted: (exitCode, out, err) => {
            if (exitCode === 0)
                root.applyQueryResult(out);
            Qt.callLater(root.processQueryQueue);
        }
    }

    CommandProcess {
        id: setProc
        onCompleted: (exitCode, out, err) => {
            root._setting = false;
            if (exitCode === 0 && root._setQueue.length === 0)
                root.pollOnce();
            Qt.callLater(root.processSetQueue);
        }
    }

    IpcHandler {
        target: "brightness"

        function get(): int { const monitor = root.targetMonitor(); return monitor && monitor.available ? monitor.percent : -1; }
        function getFor(query: string): int { const monitor = root.findMonitor(query); return monitor && monitor.available ? monitor.percent : -1; }
        function set(value: string): int { const monitor = root.targetMonitor(); return monitor && monitor.available ? root.applyValue(monitor, value) : -1; }
        function setFor(query: string, value: string): int { const monitor = root.findMonitor(query); return monitor && monitor.available ? root.applyValue(monitor, value) : -1; }
        function increase(): int { const monitor = root.targetMonitor(); return monitor && monitor.available ? root.setMonitorPercent(monitor.screenName, monitor.percent + root.stepSize()) : -1; }
        function decrease(): int { const monitor = root.targetMonitor(); return monitor && monitor.available ? root.setMonitorPercent(monitor.screenName, monitor.percent - root.stepSize()) : -1; }
    }
}
