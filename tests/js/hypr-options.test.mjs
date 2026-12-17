import test from "node:test";
import assert from "node:assert";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { loadQmlLibrary } from "../lib/qml-library.mjs";

const dir = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../../quickshell/services");
const H = loadQmlLibrary(path.join(dir, "HyprOptions.js"), ["luaString", "buildBatch"]);

test("luaString escapes quotes and backslashes", () => {
    assert.equal(H.luaString('a"b\\c'), '"a\\"b\\\\c"');
});

test("buildBatch nests colon-separated keys", () => {
    assert.equal(H.buildBatch({}), "");
    assert.equal(H.buildBatch({ "animations:enabled": 0 }), "eval hl.config({ animations = { enabled = 0 } })");
    assert.equal(H.buildBatch({ "animations:enabled": 0, "decoration:blur:enabled": false }),
        "eval hl.config({ animations = { enabled = 0 } });eval hl.config({ decoration = { blur = { enabled = false } } })");
    assert.equal(H.buildBatch({ "general:col.active_border": "rgb(ff0000)" }),
        'eval hl.config({ general = { ["col.active_border"] = "rgb(ff0000)" } })');
    assert.equal(H.buildBatch({ "a.b": 1 }), 'eval hl.config({ ["a.b"] = 1 })');
});
