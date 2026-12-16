pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "MonitorUtils.js" as Utils

// Monitor settings for the whole shell (ported from the old dotfiles).
// Reads the live state with `hyprctl monitors all -j`, keeps the desired rules
// for ~/.config/hypr/modules/monitors.lua and writes that file. Hyprland
// watches the Lua file and applies it when saved. Risky changes auto-revert
// after 12 seconds unless the user keeps them.
Singleton {
    id: root

    property var monitors: []
    property bool queued: false
    property var desired: ({})
    property var lastGood: null
    property bool pending: false
    property bool synced: true
    property bool awaiting: false
    readonly property int revertSeconds: 12
    property int revertIn: 0
    property int retries: 0

    signal reverted()
    signal identifyRequested(string name)

    readonly property string luaPath: Quickshell.env("HOME") + "/.config/hypr/modules/monitors.lua"

    function clone(o): var { return Utils.clone(o); }
    function monitorFor(name): var { return Utils.monitorFor(root.monitors, name); }
    function desiredFor(name): var { return Utils.desiredFor(root.desired, name); }
    function seedDefaults(): var { return Utils.seedDefaults(); }
    function modeRes(mode): var { return Utils.modeRes(mode); }
    function modeRate(mode): string { return Utils.modeRate(mode); }
    function fmtRate(r): string { return Utils.fmtRate(r); }
    function fmtNum(n): string { return Utils.fmtNum(n); }
    function uniqueResolutions(m): var { return Utils.uniqueResolutions(m); }
    function ratesFor(m, res): var { return Utils.ratesFor(m, res); }
    function validateScale(name): string { return Utils.validateScale(name, root.desired, root.monitors); }
    function validateOverlap(name): string { return Utils.validateOverlap(name, root.desired, root.monitors); }
    function parsePosition(pos): var { return Utils.parsePosition(pos); }
    function logicalSize(d, m): var { return Utils.logicalSize(d, m); }
    function overlaps(a, b): bool { return Utils.overlaps(a, b); }
    function liveSize(m): var { return Utils.liveSize(m); }
    function overlapsAt(name, x, y): string { return Utils.overlapsAt(name, x, y, root.monitors); }
    function validate(name): string { return Utils.validate(name, root.desired, root.monitors); }
    function liveEnabledCount(): int { return Utils.liveEnabledCount(root.monitors, root.desired); }
    function validateAll(): string { return Utils.validateAll(root.desired, root.monitors); }

    Timer { interval: 200; running: true; onTriggered: root.refresh() }

    function refresh(): void {
        if (query.running) {
            root.queued = true;
            return;
        }
        query.running = true;
    }

    Process {
        id: query
        command: ["hyprctl", "monitors", "all", "-j"]
        stdout: StdioCollector {
            id: queryOut
            onStreamFinished: root.ingest(queryOut.text)
        }
        onExited: {
            if (root.queued) {
                root.queued = false;
                root.refresh();
            }
        }
    }

    function ingest(text): void {
        let list = [];
        try {
            list = JSON.parse(text);
        } catch (error) {
            list = [];
        }
        if (!Array.isArray(list))
            list = [];
        root.monitors = list;

        let next = Utils.clone(root.desired);
        let added = false;
        for (const m of list) {
            if (!next[m.name]) {
                next[m.name] = Utils.seed(m);
                added = true;
            }
        }
        if (added)
            root.desired = next;

        if (root.awaiting) {
            root.awaiting = false;
            root.checkSynced();
            if (!root.synced && root.retries < 4) {
                root.retries += 1;
                retryTimer.restart();
            } else {
                root.retries = 0;
            }
        } else if (root.pending) {
            root.checkSynced();
        }
    }

    function update(name, fields): void {
        if (!name)
            return;
        const next = Utils.clone(root.desired);
        const live = root.monitorFor(name);
        const cur = next[name] ? next[name] : (live ? Utils.seed(live) : Utils.seedDefaults());
        for (const k in fields) cur[k] = fields[k];
        next[name] = cur;
        root.desired = next;
        root.synced = false;
    }

    FileView {
        id: luaFile
        path: root.luaPath
        watchChanges: true
        onFileChanged: fileTimer.restart()
    }

    Timer { id: fileTimer; interval: 400; onTriggered: root.refresh() }
    Timer { id: writeTimer; interval: 900; onTriggered: root.refresh() }
    Timer { id: revertTimer; interval: 1000; repeat: true; onTriggered: root.tick() }
    Timer { id: retryTimer; interval: 1200; onTriggered: root.refresh() }

    function writeText(t): void {
        root.retries = 0;
        luaFile.setText(t);
        writeTimer.restart();
    }

    function buildLua(): string {
        return Utils.buildLua(root.desired, luaFile.loaded ? luaFile.text() : "");
    }

    function snapshot(): void {
        root.lastGood = {
            desired: Utils.clone(root.desired),
            text: luaFile.loaded ? luaFile.text() : null
        };
    }

    function beginChange(): void {
        if (!root.pending) {
            if (root.lastGood === null)
                root.snapshot();
            root.pending = true;
        }
        root.revertIn = root.revertSeconds;
        revertTimer.restart();
    }

    function apply(risky): string {
        const problem = root.validateAll();
        if (problem !== "")
            return problem;
        if (risky === true)
            root.beginChange();
        root.writeText(root.buildLua());
        root.awaiting = true;
        return "";
    }

    function tick(): void {
        if (!root.pending) {
            revertTimer.stop();
            return;
        }
        root.revertIn = root.revertIn - 1;
        if (root.revertIn <= 0)
            root.revert();
    }

    function revert(): void {
        if (root.lastGood === null) {
            root.pending = false;
            revertTimer.stop();
            return;
        }
        const good = Utils.clone(root.lastGood.desired);
        const text = root.lastGood.text;
        root.lastGood = null;
        root.pending = false;
        root.revertIn = 0;
        revertTimer.stop();
        root.desired = good;
        root.writeText(text !== null && text !== undefined ? text : root.buildLua());
        root.awaiting = true;
        root.reverted();
    }

    function keep(): void {
        root.pending = false;
        root.revertIn = 0;
        revertTimer.stop();
        root.lastGood = null;
        root.synced = true;
    }

    function checkSynced(): void {
        let ok = true;
        for (const m of root.monitors) {
            const n = m.name;
            const d = root.desired[n];
            if (!d) { ok = false; continue; }
            if ((d.disabled === true) !== (m.disabled === true)) { ok = false; continue; }
            if (d.disabled === true) continue;

            const mode = String(d.mode);
            if (mode !== "preferred" && mode !== "highres" && mode !== "highrr" && mode !== "maxwidth") {
                const r = Utils.modeRes(mode);
                if (r && (r.w !== m.width || r.h !== m.height)) { ok = false; continue; }
                const rate = Number(Utils.modeRate(mode));
                if (isFinite(rate) && rate > 0 && Math.abs(rate - m.refreshRate) > 0.6) { ok = false; continue; }
            }
            if (Math.abs(Number(d.scale) - Number(m.scale)) > 0.001) { ok = false; continue; }
            if (Math.round(Number(d.transform)) !== Math.round(Number(m.transform))) { ok = false; continue; }
            if ((Number(d.vrr) > 0 ? 1 : 0) !== (m.vrr ? 1 : 0)) { ok = false; continue; }
            const dm = d.mirror ? d.mirror : "none";
            const mm = m.mirrorOf ? m.mirrorOf : "none";
            if (dm !== mm) { ok = false; continue; }
            const pos = String(d.position);
            if (pos.indexOf("auto") !== 0 && pos !== String(m.x) + "x" + String(m.y)) { ok = false; continue; }
        }
        root.synced = ok;
    }

    Process {
        id: dpms
        onExited: writeTimer.restart()
    }

    function setDpms(name, on): void {
        if (!name)
            return;
        dpms.command = ["hyprctl", "dispatch", "dpms", on ? "on" : "off", name];
        dpms.running = true;
    }

    function identify(name): void {
        if (name)
            root.identifyRequested(name);
    }

    Connections {
        target: Quickshell
        function onScreensChanged() { root.refresh(); }
    }
}
