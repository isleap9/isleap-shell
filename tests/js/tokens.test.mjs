import test from "node:test";
import assert from "node:assert";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { loadQmlLibrary } from "../lib/qml-library.mjs";

const dir = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../../quickshell/config");
const T = loadQmlLibrary(path.join(dir, "Tokens.js"), [
    "getDefaults", "isObjectPath", "isGlobalOnly", "validValue", "resolveValue",
    "getAtPath", "setAtPath", "deleteAtPath", "makeRoot", "hasOverride"
]);
const defaults = T.getDefaults();

test("token defaults mirror Appearance values and all 12 curves", () => {
    assert.equal(Object.isFrozen(defaults), true);
    assert.equal(Object.isFrozen(defaults.anim.curves.standard), true);
    assert.equal(defaults.radii.card, 24);
    assert.equal(defaults.spacing.md, 12);
    assert.equal(defaults.fonts.clock, 168);
    assert.equal(defaults.anim.defaultSpatial, 500);
    assert.deepEqual(defaults.anim.curves.standard, [0.2, 0, 0, 1, 1, 1]);
    const keys = ["emphasized", "emphasizedAccel", "emphasizedDecel", "standard", "standardAccel",
        "standardDecel", "fastSpatial", "defaultSpatial", "slowSpatial", "fastEffects", "defaultEffects", "slowEffects"];
    assert.deepEqual(Object.keys(defaults.anim.curves).sort(), keys.slice().sort());
    for (const key of keys) {
        assert.equal(Array.isArray(defaults.anim.curves[key]), true, key);
        assert.equal(defaults.anim.curves[key].length % 6, 0, key);
    }
    assert.equal(T.isObjectPath("anim.curves"), true);
    assert.equal(T.isObjectPath("radii.card"), false);
    assert.equal(T.isGlobalOnly("anim.curves.standard"), true);
    assert.equal(T.isGlobalOnly("anim.small"), true);
    assert.equal(T.isGlobalOnly("radii.card"), false);
    assert.equal(T.isGlobalOnly("fonts.body"), false);
});

test("token value validation and resolution precedence", () => {
    assert.equal(T.validValue("radii.card", 20), true);
    assert.equal(T.validValue("radii.card", -1), false);
    assert.equal(T.validValue("radii.card", "20"), false);
    assert.equal(T.validValue("fonts.body", 1), true);
    assert.equal(T.validValue("fonts.body", 0), false);
    assert.equal(T.validValue("anim.small", 0), true);
    assert.equal(T.validValue("anim.curves.standard", [0.2, 0, 0, 1, 1, 1]), true);
    assert.equal(T.validValue("anim.curves.standard", [0.2, 0, 0, 1, 1]), false);
    assert.equal(T.validValue("anim.curves.standard", [0.2, 0, 0, 1, 1, "x"]), false);
    assert.equal(T.validValue("radii.bogus", 2), false);
    const g = { radii: { card: 30, spacing: "bad" }, anim: { small: 250 } };
    const s = { radii: { card: 40, small: -2 }, anim: { small: 999 } };
    assert.equal(T.resolveValue("radii.card", g, s, true), 40);
    assert.equal(T.resolveValue("radii.card", g, {}, true), 30);
    assert.equal(T.resolveValue("radii.card", g, null, false), 30);
    assert.equal(T.resolveValue("radii.small", { radii: { small: "x" } }, null, false), defaults.radii.small);
    assert.equal(T.resolveValue("anim.small", g, s, true), 250);
    assert.equal(T.resolveValue("anim.small", { anim: { small: 200 } }, { anim: { small: 900 } }, true), 200);
    assert.deepEqual(T.setAtPath({}, "radii.card", 20), { radii: { card: 20 } });
    assert.deepEqual(T.deleteAtPath({ radii: { card: 20 } }, "radii.card"), {});
});

test("hasOverride reports only valid values present at a known path", () => {
    assert.equal(T.hasOverride({ radii: { small: 20 } }, "radii.small"), true);
    assert.equal(T.hasOverride({ anim: { curves: { standard: [0.2, 0, 0, 1, 1, 1] } } }, "anim.curves.standard"), true);
    assert.equal(T.hasOverride({ radii: { small: -1 } }, "radii.small"), false);
    assert.equal(T.hasOverride({ radii: { small: "x" } }, "radii.small"), false);
    assert.equal(T.hasOverride({ radii: { bogus: 2 } }, "radii.bogus"), false);
    assert.equal(T.hasOverride({ anim: { curves: { standard: [0.2, 0, 0, 1, 1] } } }, "anim.curves.standard"), false);
    assert.equal(T.hasOverride({ radii: { card: 20 } }, "radii.small"), false);
    assert.equal(T.hasOverride({}, "radii.small"), false);
    assert.equal(T.hasOverride(null, "radii.small"), false);
    assert.equal(T.hasOverride(undefined, "radii.small"), false);
    assert.equal(T.hasOverride([], "radii.small"), false);
});

test("token root can share the global anim proxy across screens", () => {
    const config = { appearance: { frameRadius: 28, fontUi: "Rubik", fontMono: "JetBrains Mono", animScale: 1, curvePreset: "material" } };
    const globalLayer = { overrides: {}, writeOverrides(n) { this.written = n; this.overrides = n; } };
    const globalRoot = T.makeRoot(globalLayer, globalLayer, config);
    const screenRoot = T.makeRoot(globalLayer, { overrides: {}, writeOverrides() {} }, config, globalRoot.anim);
    assert.equal(screenRoot.anim, globalRoot.anim);
    assert.equal(screenRoot.anim.small, 200);
});

test("token root resolves per-screen overrides, config values, anim scale/presets and writes", () => {
    const config = { appearance: { frameRadius: 28, fontUi: "Rubik", fontMono: "JetBrains Mono", animScale: 1, curvePreset: "material" } };
    const globalLayer = {
        overrides: { radii: { card: 30 }, anim: { small: 240, curves: { standard: [0, 0, 1, 1, 1, 1] } } },
        writeOverrides(n) { this.written = n; this.overrides = n; }
    };
    const screenLayer = {
        overrides: { radii: { card: 40, cardLarge: "bad" }, spacing: { md: 14 }, anim: { small: 999 } },
        writeOverrides(n) { this.written = n; this.overrides = n; }
    };
    const tokens = T.makeRoot(globalLayer, screenLayer, config);
    assert.equal(tokens.radii.card, 40);
    assert.equal(tokens.radii.cardLarge, 28);
    assert.equal(tokens.radii.frame, 28);
    assert.equal(tokens.spacing.md, 14);
    assert.equal(tokens.fonts.ui, "Rubik");
    assert.equal(tokens.anim.small, 240);
    assert.equal(tokens.anim.standard, tokens.anim.small);
    assert.equal(tokens.anim.emphasized, tokens.anim.normal);
    assert.equal(tokens.anim.hover, tokens.anim.defaultEffects);
    assert.equal(tokens.anim.switchThumb, tokens.anim.fastSpatial);
    assert.deepEqual(tokens.anim.standardCurve, [0, 0, 1, 1, 1, 1]);
    config.appearance.frameRadius = 32;
    config.appearance.animScale = 0.5;
    assert.equal(tokens.radii.frame, 32);
    assert.equal(tokens.anim.small, 120);
    config.appearance.curvePreset = "linear";
    assert.deepEqual(tokens.anim.standardCurve, [0, 0, 1, 1, 1, 1]);

    tokens.radii.card = 22;
    assert.deepEqual(screenLayer.written, { radii: { card: 22, cardLarge: "bad" }, spacing: { md: 14 }, anim: { small: 999 } });
    const before = JSON.stringify(screenLayer.written);
    tokens.radii.card = -5;
    tokens.anim.small = 100;
    assert.equal(JSON.stringify(screenLayer.written), before);

    const globalTokens = T.makeRoot(globalLayer, globalLayer, config);
    assert.equal(globalTokens.radii.card, 30);
    globalTokens.radii.card = 26;
    assert.deepEqual(globalLayer.written, { radii: { card: 26 }, anim: globalLayer.overrides.anim });
    const readOnly = T.makeRoot(globalLayer, null, config);
    assert.equal(readOnly.radii.card, 26);
    readOnly.radii.card = 99;
    assert.equal(readOnly.radii.card, 26);
});
