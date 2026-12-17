import test from "node:test";
import assert from "node:assert";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { loadQmlLibrary } from "../lib/qml-library.mjs";

const dir = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../../quickshell/services");
const N = loadQmlLibrary(path.join(dir, "NotifRules.js"), [
    "shouldShowPopup", "expireDelayMs", "actionClickAction",
    "clampClearThreshold", "clampExpandThreshold", "isMarkdownBody"
]);

test("popup suppression respects dnd and fullscreen mode", () => {
    assert.equal(N.shouldShowPopup(false, "on", true), true);
    assert.equal(N.shouldShowPopup(false, "off", true), false);
    assert.equal(N.shouldShowPopup(false, "off", false), true);
    assert.equal(N.shouldShowPopup(true, "on", false), false);
});

test("expiry delay matrix", () => {
    const base = { appTimeoutMs: -1, expire: true, fullscreenActive: false, timeoutMs: 6000, fullscreenExpireTimeout: 2000 };
    assert.equal(N.expireDelayMs(base), 6000);
    assert.equal(N.expireDelayMs({ ...base, fullscreenActive: true }), 2000);
    assert.equal(N.expireDelayMs({ ...base, appTimeoutMs: 1500 }), 1500);
    assert.equal(N.expireDelayMs({ ...base, expire: false }), 0);
    assert.equal(N.expireDelayMs({ ...base, expire: false, fullscreenActive: true }), 2000);
    assert.equal(N.expireDelayMs({ ...base, expire: false, fullscreenActive: true, appTimeoutMs: 900 }), 900);
});

test("action click rule and threshold clamps", () => {
    const a = { identifier: "open", invoke() {} };
    const def = { identifier: "default", invoke() {} };
    assert.equal(N.actionClickAction([a], true, "left"), a);
    assert.equal(N.actionClickAction([def, a], true, "left"), a);
    assert.equal(N.actionClickAction([a, { identifier: "two" }], true, "left"), null);
    assert.equal(N.actionClickAction([a], false, "left"), null);
    assert.equal(N.actionClickAction([a], true, "right"), null);
    assert.equal(N.clampClearThreshold(0), 0.05);
    assert.equal(N.clampClearThreshold(2), 1);
    assert.equal(N.clampClearThreshold(undefined), 0.3);
    assert.equal(N.clampExpandThreshold(0), 1);
    assert.equal(N.clampExpandThreshold(999), 200);
    assert.equal(N.clampExpandThreshold(20), 20);
});

test("markdown body heuristic", () => {
    assert.equal(N.isMarkdownBody("plain text"), false);
    assert.equal(N.isMarkdownBody("**bold**"), true);
    assert.equal(N.isMarkdownBody("<b>hi</b>"), true);
    assert.equal(N.isMarkdownBody("[link](https://example.com)"), true);
    assert.equal(N.isMarkdownBody(""), false);
});
