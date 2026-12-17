import test from "node:test";
import assert from "node:assert";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { loadQmlLibrary } from "../lib/qml-library.mjs";

const dir = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../../quickshell/services");
const B = loadQmlLibrary(path.join(dir, "BrightnessParse.js"), ["parseBrightnessctlInfo", "parseDdcInfo", "parseDdcDetect", "parseValueArg",
    "queryPatch", "coalesceSetQueue", "parseQueryResult", "buildQueryCommand", "buildSetCommand"]);

test("brightnessctl and ddcutil info parsing", () => {
    assert.deepEqual(B.parseBrightnessctlInfo("intel_backlight,backlight,120,50,960\n"), { percent: 50, max: 960 });
    assert.deepEqual(B.parseDdcInfo("VCP 10 C 50 100"), { percent: 50, max: 100 });
    assert.equal(B.parseDdcInfo("garbage"), null);
});

test("ddcutil detect --brief parsing", () => {
    const displays = B.parseDdcDetect("Display 1\n   I2C bus:          /dev/i2c-6\n   DRM connector:    card1-DP-2\n   drm_connector_id: 1150\n   Monitor:          ACR:KG242Y P:\n\nDisplay 2\n   I2C bus:          /dev/i2c-7\n   DRM connector:    card1-DP-3\n   Monitor:          DEL:ABC123\n");
    assert.equal(displays.length, 2);
    assert.deepEqual(displays[0], { display: 1, bus: "/dev/i2c-6", connector: "card1-DP-2", model: "ACR:KG242Y P:" });
    assert.equal(displays[1].connector, "card1-DP-3");
});

test("parseValueArg supports brightnessctl-style values", () => {
    assert.equal(B.parseValueArg("50%", 20), 50);
    assert.equal(B.parseValueArg("+10%", 20), 30);
    assert.equal(B.parseValueArg("10%-", 20), 10);
    assert.equal(B.parseValueArg("-10%", 20), 10);
    assert.equal(B.parseValueArg("0.5", 20), 50);
    assert.equal(B.parseValueArg("+0.1", 20), 30);
    assert.equal(B.parseValueArg("0.1-", 20), 10);
    assert.equal(B.parseValueArg("+200%", 50), 100);
    assert.equal(B.parseValueArg("-90%", 20), 1);
    assert.equal(B.parseValueArg("abc", 20), null);
});

test("queryPatch keeps available monitors available on transient failure", () => {
    assert.deepEqual(B.queryPatch({ available: true, percent: 50 }, null), {});
    assert.deepEqual(B.queryPatch({ available: false }, null), { available: false });
    assert.deepEqual(B.queryPatch({ available: true, percent: 50 }, { percent: 72, max: 100 }), { percent: 72, max: 100, available: true });
    assert.deepEqual(B.queryPatch({ available: true, percent: 50 }, { percent: 150, max: 100 }), { percent: 100, max: 100, available: true });
});

test("coalesceSetQueue keeps only the latest pending value per monitor", () => {
    const queue = [
        { screenName: "DP-2", percent: 10 },
        { screenName: "DP-3", percent: 20 },
        { screenName: "DP-2", percent: 30 }
    ];
    assert.deepEqual(Array.from(B.coalesceSetQueue(queue, { screenName: "DP-2", percent: 40 })),
        [{ screenName: "DP-3", percent: 20 }, { screenName: "DP-2", percent: 40 }]);
    assert.deepEqual(Array.from(B.coalesceSetQueue([], { screenName: "DP-2", percent: 40 })),
        [{ screenName: "DP-2", percent: 40 }]);
});

test("query/set command builders and query result parsing", () => {
    assert.deepEqual(Array.from(B.buildQueryCommand("ddcutil", { display: 2, device: "" })),
        ["ddcutil", "--display", "2", "--sleep-multiplier", "0.2", "--brief", "getvcp", "10"]);
    assert.deepEqual(Array.from(B.buildQueryCommand("brightnessctl", { display: 0, device: "intel_backlight" })),
        ["brightnessctl", "--machine-readable", "--class=backlight", "--device", "intel_backlight", "info"]);
    assert.deepEqual(Array.from(B.buildQueryCommand("asdbctl", { display: 0, device: "" })), ["asdbctl", "get"]);
    assert.equal(B.buildQueryCommand("unknown", {}), null);
    assert.deepEqual(Array.from(B.buildSetCommand("ddcutil", { display: 2 }, 40)),
        ["ddcutil", "--display", "2", "--sleep-multiplier", "0.2", "setvcp", "10", "40"]);
    assert.deepEqual(Array.from(B.buildSetCommand("brightnessctl", { device: "intel_backlight" }, 40)),
        ["brightnessctl", "--machine-readable", "--class=backlight", "--device", "intel_backlight", "set", "40%"]);
    assert.deepEqual(Array.from(B.buildSetCommand("asdbctl", {}, 40)), ["asdbctl", "set", "40"]);
    assert.equal(B.buildSetCommand("unknown", {}, 40), null);
    assert.deepEqual(B.parseQueryResult("ddcutil", "VCP 10 C 50 100"), { percent: 50, max: 100 });
    assert.deepEqual(B.parseQueryResult("brightnessctl", "intel_backlight,backlight,120,50,960\n"), { percent: 50, max: 960 });
    assert.deepEqual(B.parseQueryResult("asdbctl", "brightness: 60%"), { percent: 60, max: 100 });
    assert.equal(B.parseQueryResult("ddcutil", "garbage"), null);
});
