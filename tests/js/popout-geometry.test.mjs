import test from "node:test";
import assert from "node:assert";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { loadQmlLibrary } from "../lib/qml-library.mjs";

const dir = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../../quickshell/services");
const G = loadQmlLibrary(path.join(dir, "PopoutGeometry.js"), ["place", "centered"]);

test("left bar card is flush with the bar edge, centered on anchor", () => {
    assert.deepEqual(G.place({ width: 1920, height: 1080, edge: "left", barThickness: 64, frameThickness: 12, cardWidth: 320, cardHeight: 200, anchorX: 32, anchorY: 500 }),
        { x: 64, y: 400, width: 320, height: 200 });
});

test("right/top/bottom edges are flush on the bar edge and clamp to the frame cutout", () => {
    assert.deepEqual(G.place({ width: 1920, height: 1080, edge: "right", barThickness: 64, frameThickness: 12, cardWidth: 320, cardHeight: 200, anchorX: 1888, anchorY: 10 }),
        { x: 1536, y: 12, width: 320, height: 200 });
    assert.deepEqual(G.place({ width: 1920, height: 1080, edge: "top", barThickness: 64, frameThickness: 12, cardWidth: 320, cardHeight: 200, anchorX: 10, anchorY: 32 }),
        { x: 12, y: 64, width: 320, height: 200 });
    assert.deepEqual(G.place({ width: 1920, height: 1080, edge: "bottom", barThickness: 64, frameThickness: 12, cardWidth: 320, cardHeight: 200, anchorX: 1900, anchorY: 1048 }),
        { x: 1588, y: 816, width: 320, height: 200 });
});

test("left/right clamp flush to top and bottom frame edges", () => {
    assert.deepEqual(G.place({ width: 1920, height: 1080, edge: "left", barThickness: 64, frameThickness: 12, cardWidth: 320, cardHeight: 500, anchorX: 32, anchorY: 1000 }),
        { x: 64, y: 568, width: 320, height: 500 });
    assert.deepEqual(G.place({ width: 1920, height: 1080, edge: "right", barThickness: 64, frameThickness: 12, cardWidth: 320, cardHeight: 500, anchorX: 1888, anchorY: 60 }),
        { x: 1536, y: 12, width: 320, height: 500 });
});

test("popups close to a perpendicular frame edge snap flush to it", () => {
    assert.deepEqual(G.place({ width: 1920, height: 1080, edge: "left", barThickness: 64, frameThickness: 12, cardWidth: 320, cardHeight: 200, anchorX: 32, anchorY: 920, snap: 112 }),
        { x: 64, y: 868, width: 320, height: 200 });
    assert.deepEqual(G.place({ width: 1920, height: 1080, edge: "left", barThickness: 64, frameThickness: 12, cardWidth: 320, cardHeight: 200, anchorX: 32, anchorY: 160, snap: 112 }),
        { x: 64, y: 12, width: 320, height: 200 });
    assert.deepEqual(G.place({ width: 1920, height: 1080, edge: "bottom", barThickness: 64, frameThickness: 12, cardWidth: 320, cardHeight: 200, anchorX: 1710, anchorY: 1048, snap: 112 }),
        { x: 1588, y: 816, width: 320, height: 200 });
    assert.deepEqual(G.place({ width: 1920, height: 1080, edge: "bottom", barThickness: 64, frameThickness: 12, cardWidth: 320, cardHeight: 200, anchorX: 270, anchorY: 1048, snap: 112 }),
        { x: 12, y: 816, width: 320, height: 200 });
});

test("tiny screens shrink the card to available cutout", () => {
    assert.deepEqual(G.place({ width: 360, height: 300, edge: "left", barThickness: 64, frameThickness: 12, cardWidth: 400, cardHeight: 350, anchorX: 0, anchorY: 0 }),
        { x: 64, y: 12, width: 284, height: 276 });
});

test("zero-size screen yields finite zero-size card", () => {
    assert.deepEqual(G.place({ width: 0, height: 0, edge: "left", barThickness: 64, frameThickness: 12, cardWidth: 320, cardHeight: 200, anchorX: 0, anchorY: 0 }),
        { x: 64, y: 12, width: 0, height: 0 });
});

test("centered places detached window info", () => {
    assert.deepEqual(G.centered({ width: 1920, height: 1080, itemWidth: 1200, itemHeight: 756 }),
        { x: 360, y: 162, width: 1200, height: 756 });
});

test("centered clamps oversized window info to the screen", () => {
    assert.deepEqual(G.centered({ width: 800, height: 600, itemWidth: 1000, itemHeight: 900 }),
        { x: 0, y: 0, width: 800, height: 600 });
});
