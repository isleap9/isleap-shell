import test from "node:test";
import assert from "node:assert";
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../..");
const read = rel => fs.readFileSync(path.join(root, rel), "utf8");

test("SparseJsonLayer is a watched sparse JSON file with guarded debounced writes", () => {
    const src = read("quickshell/config/SparseJsonLayer.qml");
    for (const needle of ["FileView", "watchChanges: true", "blockLoading: true", "printErrors: false",
        "atomicWrites: true", "onFileChanged: reload()", "property var overrides", "readonly property string loadError",
        "readonly property bool loaded", "function writeOverrides", "function clear",
        "JSON.stringify", "mkdir", "Timer", "setText"])
        assert.ok(src.includes(needle), needle);
    assert.match(src, /lastWritten|lastText/);
});

test("Config exposes lazy screen layers and APIs while preserving global schema", () => {
    const src = read("quickshell/config/Config.qml");
    for (const imp of ["ScreenConfig.js", "SparseJsonLayer.qml"])
        assert.ok(src.includes(imp), imp);
    for (const api of ["function forScreen", "function screenError", "function resetScreenOption",
        "function resetScreen", "function isGlobalOnly", "ScreenConfig.makeRoot", "ScreenConfig.isValidScreenName",
        "ScreenConfig.deleteAtPath", "monitors/", "config.json", "invalid screen name"])
        assert.ok(src.includes(api), api);
    assert.ok(src.includes("return adapter") || src.includes("return root.adapter"));
    for (const alias of ["appearance", "general", "background", "bar", "monitors", "drawers", "launcher",
        "fileManager", "dashboard", "notifications", "osd", "session", "sidebar", "utilities", "lock",
        "nexus", "paths", "theming", "services"])
        assert.match(src, new RegExp(`readonly property alias ${alias}: adapter\\.${alias}`), alias);
});

test("Appearance exposes global/per-screen token layers and APIs", () => {
    const src = read("quickshell/config/Appearance.qml");
    for (const imp of ["SparseJsonLayer", "Tokens.js", "Tokens.makeRoot"])
        assert.ok(src.includes(imp), imp);
    for (const api of ["function forScreen", "function screenError", "function resetOption",
        "function resetScreen", "function isGlobalOnly", "loadError", "tokens.json", "monitors/",
        "invalid screen name", "readonly property var radii", "readonly property var spacing",
        "readonly property var fonts", "readonly property var anim", "fallback"])
        assert.ok(src.includes(api), api);
    assert.ok(src.includes("Config.forScreen"));
});

test("services resolve per-screen config for per-monitor keys", () => {
    const drawers = read("quickshell/services/Drawers.qml");
    assert.match(drawers, /Config\.forScreen\(/);
    assert.doesNotMatch(drawers, /Config\.(launcher|dashboard|session)\.enabled/);
    const popouts = read("quickshell/services/Popouts.qml");
    assert.match(popouts, /Config\.forScreen\(/);
    const osd = read("quickshell/services/OsdState.qml");
    assert.match(osd, /Config\.forScreen\(/);
    assert.doesNotMatch(osd, /Config\.osd\./);
    const sysmon = read("quickshell/services/SysMon.qml");
    assert.match(sysmon, /Quickshell\.screens/);
    assert.match(sysmon, /Config\.forScreen\(/);
    assert.doesNotMatch(sysmon, /Config\.(?:bar\.(?:modules|disabled)|dashboard\.resources\.barModule)/);
});
