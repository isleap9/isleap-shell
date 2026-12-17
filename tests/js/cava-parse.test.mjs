import test from "node:test";
import assert from "node:assert";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { loadQmlLibrary } from "../lib/qml-library.mjs";

const dir = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../../quickshell/services");
const C = loadQmlLibrary(path.join(dir, "CavaParse.js"), ["parseFrame"]);

test("parseFrame normalises values and pads/ignores bad tokens", () => {
    assert.deepEqual(Array.from(C.parseFrame("0;25;100;150", 4)), [0, 0.25, 1, 1]);
    assert.deepEqual(Array.from(C.parseFrame("10;20", 4)), [0.1, 0.2, 0, 0]);
    assert.deepEqual(Array.from(C.parseFrame("bad;;50;", 3)), [0, 0, 0.5]);
    assert.deepEqual(Array.from(C.parseFrame("", 3)), [0, 0, 0]);
});
