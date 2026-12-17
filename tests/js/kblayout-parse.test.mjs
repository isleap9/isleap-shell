import test from "node:test";
import assert from "node:assert";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { loadQmlLibrary } from "../lib/qml-library.mjs";

const dir = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../../quickshell/services");
const K = loadQmlLibrary(path.join(dir, "KbLayoutParse.js"), [
    "parseDevicesLayout", "parseRuleList", "shortDescription", "prettyLabel",
    "buildLayouts", "visibleLayouts", "isLayoutDisabled"
]);

test("parses main keyboard layouts and survives garbage", () => {
    const json = JSON.stringify({ keyboards: [
        { main: false, layout: "fr", active_layout_index: 0 },
        { main: true, layout: "us,de,us", active_layout_index: 1 }
    ] });
    assert.deepEqual(K.parseDevicesLayout(json), { tokens: ["us", "de", "us"], activeIndex: 1 });
    assert.deepEqual(K.parseDevicesLayout("not json"), { tokens: [], activeIndex: -1 });
    assert.deepEqual(K.parseDevicesLayout("{}"), { tokens: [], activeIndex: -1 });
    assert.deepEqual(K.parseDevicesLayout(JSON.stringify({ keyboards: [{ layout: "us" }] })), { tokens: ["us"], activeIndex: -1 });
});

test("parses XKB rule layout section", () => {
    const sample = `! model\n  pc105 Generic 105-key PC\n\n! layout\n  us              English (US)\n  de              German\n  fr              French (Canada)\n\n! variant\n  nodeadkeys      de: German (no dead keys)\n`;
    assert.deepEqual(K.parseRuleList(sample), { us: "English (US)", de: "German", fr: "French (Canada)" });
    assert.deepEqual(K.parseRuleList("garbage"), {});
    assert.deepEqual(K.parseRuleList(""), {});
});

test("pretty labels and visible layout rules", () => {
    const map = { us: "English (US)", de: "German" };
    assert.equal(K.shortDescription("English (US)"), "English (US)");
    assert.equal(K.shortDescription("German (Switzerland)"), "German (SW)");
    assert.equal(K.shortDescription("German"), "German");
    assert.equal(K.prettyLabel("us", map), "US - English (US)");
    assert.equal(K.prettyLabel("de", {}), "DE - de");
    assert.equal(K.prettyLabel("us(intl)", map), "US - English (US)");
    const layouts = K.buildLayouts(["us", "us", "de"], map);
    assert.deepEqual(Array.from(layouts), [
        { layoutIndex: 0, token: "us", label: "US - English (US)" },
        { layoutIndex: 2, token: "de", label: "DE - German" }
    ]);
    assert.deepEqual(Array.from(K.visibleLayouts(layouts, 0)).map(l => l.layoutIndex), [2]);
    assert.equal(K.isLayoutDisabled(3), false);
    assert.equal(K.isLayoutDisabled(4), true);
});
