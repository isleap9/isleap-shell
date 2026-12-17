import test from "node:test";
import assert from "node:assert";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { loadQmlLibrary } from "../lib/qml-library.mjs";

const dir = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../../quickshell/services");
const B = loadQmlLibrary(path.join(dir, "BrightnessParse.js"), ["parseBrightnessctlInfo", "parseDdcInfo", "parseDdcDetect", "parseValueArg"]);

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
