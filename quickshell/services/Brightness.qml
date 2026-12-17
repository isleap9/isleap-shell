pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import "BrightnessParse.js" as Parse

// Per-monitor brightness controllers (backlight via brightnessctl, DDC/CI
// via ddcutil, Apple Studio Display via asdbctl). The legacy single-value
// API delegates to the focused monitor for existing OSD/control-centre UI.
Singleton {
    id: root

    readonly property bool available: {
        const monitor = root.targetMonitor();
        return !!(monitor && monitor.available);
    }
    readonly property int percent: {
        const monitor = root.targetMonitor();
        return monitor && monitor.available ? monitor.percent : 0;
    }
    readonly property int max: {
        const monitor = root.targetMonitor();
        return monitor ? monitor.max || 100 : 0;
    }
    readonly property string backend: {
        const monitor = root.targetMonitor();
        return monitor ? monitor.method : "";
    }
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
    property string _ddcText: ""
    property var _asdbPercent: null

    function clampPercent(value): int {
        const number = Math.round(Number(value));
        if (!isFinite(number))
            return 1;
        return Math.max(1, Math.min(100, number));
    }

    function stepSize(): int {
        return Math.max(1, Math.round((Config.services.brightnessIncrement || 0.1) * 100));
    }

    function makeMonitor(base): var {
        const monitor = Object.assign({
            screenName: "",
            connector: "",
            model: "",
            method: "",
            display: 0,
            device: "",
            percent: 0,
            max: 100,
            brightness: 0,
            available: false
        }, base || {});
        monitor.brightness = Math.max(0, Math.min(1, (Number(monitor.percent) || 0) / 100));
        monitor.setPercent = value => { root.setMonitorPercent(monitor.screenName, value); };
        monitor.setBrightness = value => { root.setMonitorPercent(monitor.screenName, Math.round(Number(value) * 100)); };
        monitor.increment = () => { root.setMonitorPercent(monitor.screenName, monitor.percent + root.stepSize()); };
        monitor.decrement = () => { root.setMonitorPercent(monitor.screenName, monitor.percent - root.stepSize()); };
        return monitor;
    }

    function updateMonitor(screenName, patch): void {
        root.monitors = root.monitors.map(monitor => {
            if (monitor.screenName !== screenName)
                return monitor;
            return root.makeMonitor(Object.assign({}, monitor, patch));
        });
    }

    function monitorFor(screenName): var {
        return root.monitors.find(monitor => monitor.screenName === screenName) ?? null;
    }

    function targetMonitor(): var {
        const focused = Hypr.focusedMonitor?.name || "";
        const focusedMonitor = root.monitors.find(monitor => monitor.screenName === focused) ?? null;
        if (focusedMonitor && focusedMonitor.available)
            return focusedMonitor;
        return root.monitors.find(monitor => monitor.available) ?? focusedMonitor ?? root.monitors[0] ?? null;
    }

    function findMonitor(query): var {
        const needle = String(query ?? "").trim().toLowerCase();
        if (needle.length === 0)
            return null;
        for (const monitor of root.monitors) {
            if (String(monitor.display) === needle)
                return monitor;
            if (String(monitor.screenName).toLowerCase().includes(needle)
                || String(monitor.connector).toLowerCase().includes(needle)
                || String(monitor.model).toLowerCase().includes(needle))
                return monitor;
        }
        return null;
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
        if (!monitor || !monitor.method) {
            Qt.callLater(root.processQueryQueue);
            return;
        }
        root._queryScreen = screenName;
        root._queryMethod = monitor.method;
        if (monitor.method === "ddcutil") {
            queryProc.command = ["ddcutil", "--display", String(monitor.display), "--sleep-multiplier", "0.2", "--brief", "getvcp", "10"];
        } else if (monitor.method === "brightnessctl") {
            const command = ["brightnessctl", "--machine-readable", "--class=backlight"];
            if (monitor.device.length > 0)
                command.push("--device", monitor.device);
            command.push("info");
            queryProc.command = command;
        } else if (monitor.method === "asdbctl") {
            queryProc.command = ["asdbctl", "get"];
        } else {
            Qt.callLater(root.processQueryQueue);
            return;
        }
        queryProc.running = true;
    }

    function applyQueryResult(text): void {
        if (root._queryScreen.length === 0)
            return;
        let parsed = null;
        if (root._queryMethod === "ddcutil") {
            parsed = Parse.parseDdcInfo(text);
        } else if (root._queryMethod === "brightnessctl") {
            parsed = Parse.parseBrightnessctlInfo(text);
        } else if (root._queryMethod === "asdbctl") {
            const match = String(text || "").match(/(\d{1,3})/);
            if (match)
                parsed = { percent: parseInt(match[1], 10), max: 100 };
        }
        if (parsed) {
            root.updateMonitor(root._queryScreen, {
                percent: root.clampPercent(parsed.percent),
                max: parsed.max || 100,
                available: true
            });
        } else {
            root.updateMonitor(root._queryScreen, { available: false });
        }
    }

    function enqueueSet(screenName, targetPercent): int {
        const monitor = root.monitorFor(screenName);
        if (!monitor || !monitor.available)
            return -1;
        const clamped = root.clampPercent(targetPercent);
        root.updateMonitor(screenName, { percent: clamped, available: true });
        root._setQueue = [...root._setQueue, { screenName: screenName, percent: clamped }];
        root.processSetQueue();
        return clamped;
    }

    function processSetQueue(): void {
        if (setProc.running || root._setQueue.length === 0)
            return;
        const item = root._setQueue[0];
        root._setQueue = root._setQueue.slice(1);
        const monitor = root.monitorFor(item.screenName);
        if (!monitor || !monitor.method) {
            Qt.callLater(root.processSetQueue);
            return;
        }
        root._setting = true;
        if (monitor.method === "ddcutil") {
            setProc.command = ["ddcutil", "--display", String(monitor.display), "--sleep-multiplier", "0.2", "setvcp", "10", String(item.percent)];
        } else if (monitor.method === "brightnessctl") {
            const command = ["brightnessctl", "--machine-readable", "--class=backlight"];
            if (monitor.device.length > 0)
                command.push("--device", monitor.device);
            command.push("set", item.percent + "%");
            setProc.command = command;
        } else if (monitor.method === "asdbctl") {
            setProc.command = ["asdbctl", "set", String(item.percent)];
        } else {
            root._setting = false;
            Qt.callLater(root.processSetQueue);
            return;
        }
        setProc.running = true;
    }

    function setMonitorPercent(screenName, value): int {
        const monitor = root.monitorFor(screenName);
        if (!monitor || !monitor.available)
            return -1;
        return root.enqueueSet(screenName, value);
    }

    function applyValue(monitor, value): int {
        const target = Parse.parseValueArg(String(value), monitor.percent);
        if (target === null)
            return -1;
        return root.setMonitorPercent(monitor.screenName, target);
    }

    function initMonitors(): void {
        const screens = Quickshell.screens ?? [];
        root.monitors = screens.map(screen => root.makeMonitor({
            screenName: screen.name,
            connector: screen.name,
            model: String(screen.manufacturer || "") + " " + String(screen.model || "")
        }));
    }

    function applyBrightctlProbe(): void {
        if (!root._brightctlInfo)
            return;
        const target = root.monitors.find(monitor => !monitor.method && /^(eDP|LVDS)/i.test(monitor.screenName))
            ?? root.monitors.find(monitor => !monitor.method) ?? null;
        if (!target)
            return;
        root.updateMonitor(target.screenName, {
            method: "brightnessctl",
            device: root._brightctlDevice,
            percent: root.clampPercent(root._brightctlInfo.percent),
            max: root._brightctlInfo.max || 100,
            available: true
        });
        root.enqueueQuery(target.screenName);
    }

    function applyDdcDetect(text): void {
        const displays = Parse.parseDdcDetect(text);
        for (const display of displays) {
            const connector = String(display.connector || "").replace(/^card\d+-/, "");
            const match = root.monitors.find(monitor => monitor.method.length === 0
                && (monitor.screenName === connector || monitor.connector === connector));
            if (!match)
                continue;
            if (String(match.model).includes("StudioDisplay") && root._asdbAvailable)
                continue;
            root.updateMonitor(match.screenName, {
                method: "ddcutil",
                display: display.display,
                connector: connector,
                model: display.model || match.model
            });
            root.enqueueQuery(match.screenName);
        }
    }

    function setLegacyPercent(value: real): void {
        const monitor = root.targetMonitor();
        if (!monitor || !monitor.available)
            return;
        root.enqueueSet(monitor.screenName, root.clampPercent(value));
    }

    function increment(step): void {
        const monitor = root.targetMonitor();
        if (!monitor || !monitor.available)
            return;
        const delta = (step === undefined || step === null) ? root.stepSize() : Number(step);
        root.enqueueSet(monitor.screenName, monitor.percent + delta);
    }

    function decrement(step): void {
        const monitor = root.targetMonitor();
        if (!monitor || !monitor.available)
            return;
        const delta = (step === undefined || step === null) ? root.stepSize() : Number(step);
        root.enqueueSet(monitor.screenName, monitor.percent - delta);
    }

    function setPercent(value: real): void {
        root.setLegacyPercent(value);
    }

    Component.onCompleted: {
        root.initMonitors();
        brightnessctlProbe.running = true;
        ddcDetectProc.running = true;
        if (root.monitors.some(monitor => String(monitor.model).includes("StudioDisplay")))
            asdbProbe.running = true;
    }

    Timer {
        interval: root._hasDdc ? 4000 : 1500
        repeat: true
        running: root.available && !root._setting
        onTriggered: root.pollOnce()
    }

    Process {
        id: brightnessctlProbe
        running: false
        command: ["brightnessctl", "--machine-readable", "--class=backlight", "info"]
        stdout: StdioCollector {
            onStreamFinished: {
                root._brightctlInfo = Parse.parseBrightnessctlInfo(this.text);
                const first = String(this.text || "").split(/\r?\n/)[0] || "";
                root._brightctlDevice = first.split(",")[0] || "";
            }
        }
        stderr: StdioCollector {}
        onExited: (exitCode, exitStatus) => {
            if (exitCode === 0)
                root.applyBrightctlProbe();
        }
    }

    Process {
        id: ddcDetectProc
        running: false
        command: ["ddcutil", "detect", "--brief"]
        stdout: StdioCollector {
            onStreamFinished: root._ddcText = this.text
        }
        stderr: StdioCollector {}
        onExited: (exitCode, exitStatus) => {
            if (exitCode === 0)
                root.applyDdcDetect(root._ddcText);
        }
    }

    Process {
        id: asdbProbe
        running: false
        command: ["asdbctl", "get"]
        stdout: StdioCollector {
            onStreamFinished: {
                const match = String(this.text || "").match(/(\d{1,3})/);
                root._asdbPercent = match ? parseInt(match[1], 10) : null;
            }
        }
        stderr: StdioCollector {}
        onExited: (exitCode, exitStatus) => {
            if (exitCode !== 0 || root._asdbPercent === null)
                return;
            root._asdbAvailable = true;
            for (const monitor of root.monitors) {
                if (String(monitor.model).includes("StudioDisplay")) {
                    root.updateMonitor(monitor.screenName, {
                        method: "asdbctl",
                        percent: root.clampPercent(root._asdbPercent),
                        max: 100,
                        available: true
                    });
                }
            }
        }
    }

    Process {
        id: queryProc
        command: []
        stdout: StdioCollector {
            onStreamFinished: root.applyQueryResult(this.text)
        }
        stderr: StdioCollector {}
        onExited: {
            Qt.callLater(root.processQueryQueue);
        }
    }

    Process {
        id: setProc
        command: []
        stdout: StdioCollector {}
        stderr: StdioCollector {}
        onExited: (exitCode, exitStatus) => {
            root._setting = false;
            if (exitCode === 0 && root._setQueue.length === 0)
                root.pollOnce();
            Qt.callLater(root.processSetQueue);
        }
    }

    IpcHandler {
        target: "brightness"

        function get(): int {
            const monitor = root.targetMonitor();
            return monitor && monitor.available ? monitor.percent : -1;
        }

        function getFor(query: string): int {
            const monitor = root.findMonitor(query);
            return monitor && monitor.available ? monitor.percent : -1;
        }

        function set(value: string): int {
            const monitor = root.targetMonitor();
            if (!monitor || !monitor.available)
                return -1;
            return root.applyValue(monitor, value);
        }

        function setFor(query: string, value: string): int {
            const monitor = root.findMonitor(query);
            if (!monitor || !monitor.available)
                return -1;
            return root.applyValue(monitor, value);
        }

        function increase(): int {
            const monitor = root.targetMonitor();
            if (!monitor || !monitor.available)
                return -1;
            return root.setMonitorPercent(monitor.screenName, monitor.percent + root.stepSize());
        }

        function decrease(): int {
            const monitor = root.targetMonitor();
            if (!monitor || !monitor.available)
                return -1;
            return root.setMonitorPercent(monitor.screenName, monitor.percent - root.stepSize());
        }
    }
}
