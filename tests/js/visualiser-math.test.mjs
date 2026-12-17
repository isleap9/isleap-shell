import test from "node:test";
import assert from "node:assert";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { loadQmlLibrary } from "../lib/qml-library.mjs";

const dir = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../../quickshell/services");
const V = loadQmlLibrary(path.join(dir, "VisualiserMath.js"), ["advance", "barRects"]);

test("advance eases values toward targets and converges", () => {
    const first = V.advance([], [0.5, 1], 100, 300);
    assert.equal(first.values.length, 2);
    assert.ok(first.values[0] > 0 && first.values[0] < 0.5);
    assert.ok(first.values[1] > 0 && first.values[1] < 1);
    assert.equal(first.settled, false);

    let res = first;
    for (let i = 0; i < 200 && !res.settled; i++)
        res = V.advance(res.values, [0.5, 1], 100, 300);
    assert.equal(res.settled, true);
    assert.deepEqual(Array.from(res.values), [0.5, 1]);
});

test("advance handles empty, malformed and mismatched inputs safely", () => {
    const empty = V.advance([], [], 16, 300);
    assert.equal(empty.values.length, 0);
    assert.equal(empty.settled, true);

    const nanTarget = V.advance([0], [NaN], 16, 300);
    assert.ok(Number.isFinite(nanTarget.values[0]));
    assert.equal(nanTarget.values[0], 0);
    assert.equal(nanTarget.settled, true);

    const clamped = V.advance([0], [2], 16, 0);
    assert.ok(Number.isFinite(clamped.values[0]));
    assert.ok(clamped.values[0] > 0 && clamped.values[0] <= 1);

    const padded = V.advance([0.25], [0, 1, 0.25], 16, 300);
    assert.equal(padded.values.length, 3);
    assert.ok(Array.from(padded.values).every(Number.isFinite));

    const truncated = V.advance([0.25, 0.5, 0.75], [1], 16, 300);
    assert.equal(truncated.values.length, 1);
    assert.ok(Number.isFinite(truncated.values[0]));

    const negDt = V.advance([0.5], [1], -50, 300);
    assert.equal(negDt.values[0], 0.5);
    assert.ok(Number.isFinite(negDt.values[0]));

    const negDtBadStart = V.advance([NaN], [1], -50, 300);
    assert.ok(Number.isFinite(negDtBadStart.values[0]));
});

test("barRects lays out mirrored bars on both sides", () => {
    const rects = Array.from(V.barRects({
        width: 4000,
        height: 400,
        count: 20,
        spacing: 4,
        rounding: 12,
        centerGap: 0.2,
        values: Array(20).fill(0.5)
    }));
    assert.equal(rects.length, 40);
    for (const rect of rects) {
        assert.equal(rect.height, 80);
        assert.equal(rect.width, 76);
        assert.equal(rect.radius, 12);
        assert.equal(rect.y, 320);
        assert.ok(rect.width > 0);
    }
    assert.equal(rects[0].x, 0);
    assert.equal(rects[20].x, 2400);
    for (let i = 0; i < 20; i++) {
        assert.equal(rects[i].x, i * 80);
        assert.equal(rects[20 + i].x, 2400 + i * 80);
    }
});

test("barRects validates geometry and clamps values and centerGap", () => {
    const base = {
        width: 100,
        height: 100,
        count: 2,
        spacing: 0,
        rounding: 0,
        centerGap: 0,
        values: [0.5, 0.5]
    };
    assert.deepEqual(Array.from(V.barRects({ ...base, width: 0 })), []);
    assert.deepEqual(Array.from(V.barRects({ ...base, width: -10 })), []);
    assert.deepEqual(Array.from(V.barRects({ ...base, height: 0 })), []);
    assert.deepEqual(Array.from(V.barRects({ ...base, count: 0 })), []);
    assert.deepEqual(Array.from(V.barRects({ ...base, spacing: 25 })), []);
    assert.deepEqual(Array.from(V.barRects({ ...base, spacing: 30 })), []);

    const single = { ...base, count: 1, values: [0.5] };
    assert.deepEqual(Array.from(V.barRects({ ...single, centerGap: 2 })), []);
    const noGap = Array.from(V.barRects({ ...single, centerGap: -1 }));
    assert.equal(noGap.length, 2);
    assert.equal(noGap[0].x, 0);
    assert.equal(noGap[1].x, 50);
    assert.equal(noGap[0].width, 50);
    assert.equal(noGap[0].height, 20);
    assert.equal(noGap[0].y, 80);

    const high = Array.from(V.barRects({ ...single, values: [5] }));
    assert.equal(high.length, 2);
    assert.equal(high[0].height, 40);
    assert.equal(high[0].y, 60);
    assert.deepEqual(Array.from(V.barRects({ ...single, values: [-2] })), []);

    const rounded = Array.from(V.barRects({ ...single, values: [1], rounding: 100 }));
    assert.equal(rounded[0].radius, 25);

    assert.deepEqual(Array.from(V.barRects({ ...base, values: undefined })), []);
    const partial = Array.from(V.barRects({ ...base, values: [0.5] }));
    assert.equal(partial.length, 2);
    assert.equal(partial[0].x, 25);
    assert.equal(partial[1].x, 50);
});
