import test from "node:test";
import assert from "node:assert";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { loadQmlLibrary } from "../lib/qml-library.mjs";

const dir = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../../quickshell/services");
const U = loadQmlLibrary(path.join(dir, "UtilitiesHelpers.js"), [
    "visibleQuickToggles", "formatActiveSince", "limitToasts"
]);

function plain(list) {
    return Array.from(list).map(item => ({ id: item.id, enabled: item.enabled }));
}

test("visibleQuickToggles filters duplicates, disabled and unavailable vpn", () => {
    const raw = [
        { id: "wifi", enabled: true },
        { id: "wifi", enabled: true },
        { id: "bluetooth", enabled: false },
        { id: "bogus", enabled: true },
        { id: "vpn", enabled: true }
    ];
    assert.deepEqual(plain(U.visibleQuickToggles(raw, false)), [
        { id: "wifi", enabled: true },
        { id: "bogus", enabled: true }
    ]);
    assert.deepEqual(plain(U.visibleQuickToggles(raw, true)), [
        { id: "wifi", enabled: true },
        { id: "bogus", enabled: true },
        { id: "vpn", enabled: true }
    ]);
    assert.deepEqual(plain(U.visibleQuickToggles({ values: raw }, false)), [
        { id: "wifi", enabled: true },
        { id: "bogus", enabled: true }
    ]);
    assert.deepEqual(plain(U.visibleQuickToggles(null, true)), []);
    assert.deepEqual(plain(U.visibleQuickToggles([], true)), []);
    assert.deepEqual(plain(U.visibleQuickToggles([
        { id: "wifi", enabled: 0 },
        null,
        { id: "" },
        { id: 42, enabled: true },
        { id: "bluetooth", enabled: true }
    ], false)), [{ id: "bluetooth", enabled: true }]);
});

test("formatActiveSince renders local start time", () => {
    const ts = new Date(2026, 11, 17, 14, 5).getTime();
    assert.equal(U.formatActiveSince(ts, false), "Active since 14:05");
    assert.equal(U.formatActiveSince(ts, true), "Active since 2:05 PM");
    assert.equal(U.formatActiveSince(new Date(2026, 11, 17, 0, 5).getTime(), true), "Active since 12:05 AM");
    assert.equal(U.formatActiveSince(new Date(2026, 11, 17, 12, 5).getTime(), true), "Active since 12:05 PM");
    assert.equal(U.formatActiveSince(0, false), "");
    assert.equal(U.formatActiveSince(null, false), "");
    assert.equal(U.formatActiveSince(NaN, false), "");
    assert.equal(U.formatActiveSince(-1, false), "");
});

test("limitToasts keeps open entries up to max plus interleaved closed entries", () => {
    const A = { name: "A", closed: false };
    const B = { name: "B", closed: true };
    const C = { name: "C", closed: false };
    const D = { name: "D", closed: false };
    const names = list => Array.from(list).map(e => e.name);

    assert.deepEqual(names(U.limitToasts([A, B, C, D], 2)), ["A", "B", "C"]);
    assert.deepEqual(names(U.limitToasts([A, B, C, D], 1)), ["A", "B"]);
    assert.deepEqual(names(U.limitToasts([A, B, C, D], 0)), ["A", "B"]);
    assert.deepEqual(names(U.limitToasts([A, B, C, D], NaN)), ["A", "B"]);

    const open1 = { name: "1", closed: false };
    const open2 = { name: "2", closed: false };
    const open3 = { name: "3", closed: false };
    const closedX = { name: "X", closed: true };
    const closedY = { name: "Y", closed: true };
    assert.deepEqual(names(U.limitToasts([open1, open2, closedX, open3], 2)), ["1", "2", "X"]);
    assert.deepEqual(names(U.limitToasts([open1, closedX, closedY, open2, closedX], 1)), ["1", "X", "Y"]);
    assert.deepEqual(names(U.limitToasts([], 2)), []);
    assert.deepEqual(names(U.limitToasts(null, 2)), []);
});
