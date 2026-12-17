import test from "node:test";
import assert from "node:assert";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { loadQmlLibrary } from "../lib/qml-library.mjs";

const dir = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../../quickshell/services");
const L = loadQmlLibrary(path.join(dir, "LyricsFiles.js"), ["backendOrder", "normalizeName", "findLocalFile"]);

test("backendOrder cycles by preferred backend", () => {
    assert.deepEqual(Array.from(L.backendOrder("auto")), ["local", "lrclib", "netease"]);
    assert.deepEqual(Array.from(L.backendOrder("local")), ["local", "lrclib", "netease"]);
    assert.deepEqual(Array.from(L.backendOrder("lrclib")), ["lrclib", "netease", "local"]);
    assert.deepEqual(Array.from(L.backendOrder("netease")), ["netease", "local", "lrclib"]);
});

test("findLocalFile matches normalised artist/title filenames", () => {
    assert.equal(L.normalizeName("  Queen - Bohemian Rhapsody! "), "queen bohemian rhapsody");
    assert.equal(L.findLocalFile(["Other.lrc", "Queen - Bohemian Rhapsody.LRC"], "Queen", "Bohemian Rhapsody"), "Queen - Bohemian Rhapsody.LRC");
    assert.equal(L.findLocalFile(["Bohemian Rhapsody.lrc"], "Queen", "Bohemian Rhapsody"), "Bohemian Rhapsody.lrc");
    assert.equal(L.findLocalFile(["Nope.lrc"], "Queen", "Bohemian Rhapsody"), "");
});
