import test from "node:test";
import assert from "node:assert";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { loadQmlLibrary } from "../lib/qml-library.mjs";

const dir = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../../quickshell/services");
const B = loadQmlLibrary(path.join(dir, "BackgroundLayout.js"), [
    "cutoutGeometry", "clockAnchor", "clockUseContainerColors", "visualiserShouldShow"
]);

test("cutout geometry matches frame edges for all bar positions and hidden bars", () => {
    const base = { width: 1920, height: 1080, frameThickness: 12, barThickness: 64, barHidden: false };
    assert.deepEqual(B.cutoutGeometry({ ...base, barEdge: "left" }),
        { x: 64, y: 12, right: 1908, bottom: 1068, width: 1844, height: 1056, edgeLeft: 64, edgeRight: 12, edgeTop: 12, edgeBottom: 12 });
    assert.deepEqual(B.cutoutGeometry({ ...base, barEdge: "right", barHidden: true }),
        { x: 12, y: 12, right: 1908, bottom: 1068, width: 1896, height: 1056, edgeLeft: 12, edgeRight: 12, edgeTop: 12, edgeBottom: 12 });
    const top = B.cutoutGeometry({ ...base, barEdge: "top", barThickness: 40 });
    assert.equal(top.y, 40);
    assert.equal(top.edgeTop, 40);
    const tiny = B.cutoutGeometry({ width: 10, height: 10, frameThickness: 12, barEdge: "bottom", barThickness: 64, barHidden: false });
    assert.equal(tiny.width, 0);
    assert.equal(tiny.height, 0);
});

test("clock anchors cover all nine positions and fall back safely", () => {
    const cut = { x: 64, y: 12, right: 1908, bottom: 1068, width: 1844, height: 1056 };
    assert.deepEqual(B.clockAnchor("top-left", cut, 200, 100, 24), { x: 88, y: 36 });
    assert.deepEqual(B.clockAnchor("middle-center", cut, 200, 100, 24), { x: 886, y: 490 });
    assert.deepEqual(B.clockAnchor("bottom-right", cut, 200, 100, 24), { x: 1684, y: 944 });
    assert.deepEqual(B.clockAnchor("bogus", cut, 200, 100, 24), B.clockAnchor("bottom-right", cut, 200, 100, 24));
    const clamped = B.clockAnchor("top-left", { x: 0, y: 0, right: 50, bottom: 50, width: 50, height: 50 }, 200, 100, 24);
    assert.ok(Number.isFinite(clamped.x) && Number.isFinite(clamped.y));
    assert.deepEqual(B.clockAnchor("bottom-right", null, 200, 100), { x: 0, y: 0 });
});

test("clock colour set flips with mode and invertColors", () => {
    assert.equal(B.clockUseContainerColors("dark", false), false);
    assert.equal(B.clockUseContainerColors("dark", true), true);
    assert.equal(B.clockUseContainerColors("light", false), true);
    assert.equal(B.clockUseContainerColors("light", true), false);
});

test("visualiser autoHide shows only on empty or all-floating workspaces", () => {
    assert.equal(B.visualiserShouldShow(false, false, null), false);
    assert.equal(B.visualiserShouldShow(true, false, null), true);
    assert.equal(B.visualiserShouldShow(true, true, null), true);
    const ws = toplevels => ({ toplevels: { values: toplevels } });
    assert.equal(B.visualiserShouldShow(true, true, ws([])), true);
    assert.equal(B.visualiserShouldShow(true, true, ws([{ lastIpcObject: { floating: true } }])), true);
    assert.equal(B.visualiserShouldShow(true, true, ws([{ lastIpcObject: { floating: true } }, { lastIpcObject: { floating: false } }])), false);
    assert.equal(B.visualiserShouldShow(true, true, ws([{ ipc: {} }])), false);
    assert.equal(B.visualiserShouldShow(true, true, { toplevels: [{ floating: true }] }), true);
});
