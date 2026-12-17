import test from "node:test";
import assert from "node:assert";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { loadQmlLibrary } from "../lib/qml-library.mjs";

const dir = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../../quickshell/services");
const N = loadQmlLibrary(path.join(dir, "NeteaseLyrics.js"), ["parseSearch", "parseLyric"]);

test("parseSearch maps songs to candidates", () => {
    const rows = N.parseSearch({ result: { songs: [{ id: 123, name: "Song", ar: [{ name: "Artist" }], al: { name: "Album" }, dt: 215000 }] } });
    assert.deepEqual(Array.from(rows), [{ id: "123", title: "Song", artist: "Artist", album: "Album", duration: 215 }]);
    assert.equal(Array.from(N.parseSearch(null)).length, 0);
});

test("parseLyric handles lrc and instrumental payloads", () => {
    assert.deepEqual(N.parseLyric({ lrc: { lyric: "[00:01.00]Hello" } }), { lrc: "[00:01.00]Hello", instrumental: false });
    assert.deepEqual(N.parseLyric({ nolyric: true }), { lrc: "", instrumental: true });
    assert.deepEqual(N.parseLyric({}), { lrc: "", instrumental: false });
});
