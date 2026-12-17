import test from "node:test";
import assert from "node:assert";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { loadQmlLibrary } from "../lib/qml-library.mjs";

const dir = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../../quickshell/services");
const B = loadQmlLibrary(path.join(dir, "BatteryWarn.js"), ["crossedWarnLevel", "chargingChange"]);
const I = loadQmlLibrary(path.join(dir, "IdleActions.js"), ["classifyIdleAction"]);

test("chargingChange suppresses the first observation", () => {
    assert.deepEqual(B.chargingChange(false, false, true), { seeded: true, onBattery: true, toast: null });
    assert.deepEqual(B.chargingChange(true, true, false), { seeded: true, onBattery: false, toast: "plugged" });
    assert.deepEqual(B.chargingChange(true, false, true), { seeded: true, onBattery: true, toast: "unplugged" });
    assert.deepEqual(B.chargingChange(true, true, true), { seeded: true, onBattery: true, toast: null });
});

test("crossedWarnLevel finds the first level crossed downwards", () => {
    const levels = [{ level: 20, title: "20" }, { level: 5, title: "5", critical: true }, { level: 10, title: "10" }];
    assert.equal(B.crossedWarnLevel(21, 19, levels).level, 20);
    assert.equal(B.crossedWarnLevel(12, 9, levels).level, 10);
    assert.equal(B.crossedWarnLevel(21, 4, levels).level, 5);
    assert.equal(B.crossedWarnLevel(19, 20, levels), null);
    assert.equal(B.crossedWarnLevel(10, 10, levels), null);
    assert.equal(B.crossedWarnLevel(5, 1, []), null);
});

test("classifyIdleAction", () => {
    assert.deepEqual(I.classifyIdleAction("lock"), { kind: "lock" });
    assert.deepEqual(I.classifyIdleAction("unlock"), { kind: "unlock" });
    assert.deepEqual(I.classifyIdleAction("dpms off"), { kind: "dpms", enable: false });
    assert.deepEqual(I.classifyIdleAction("dpms on"), { kind: "dpms", enable: true });
    assert.deepEqual(I.classifyIdleAction("workspace 2"), { kind: "command", command: "workspace 2" });
    assert.deepEqual(I.classifyIdleAction(["systemctl", "suspend"]), { kind: "command", command: ["systemctl", "suspend"] });
    assert.equal(I.classifyIdleAction(null), null);
});
