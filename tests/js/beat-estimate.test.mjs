import test from "node:test";
import assert from "node:assert";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { loadQmlLibrary } from "../lib/qml-library.mjs";

const dir = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../../quickshell/services");
const B = loadQmlLibrary(path.join(dir, "BeatEstimate.js"), ["initialState", "update"]);

const quiet = new Array(20).fill(0.04);
const loud = new Array(20).fill(0.9);

test("beat estimate defaults to 120 and converges on regular pulses", () => {
    let state = B.initialState();
    assert.equal(state.bpm, 120);
    // 100 BPM = one beat every 600 ms, sampled every 100 ms
    for (let i = 0; i < 60; i++) {
        const pulse = i % 6 === 0;
        state = B.update(state, pulse ? loud : quiet, i * 100);
    }
    assert.ok(state.bpm >= 85 && state.bpm <= 118, `bpm=${state.bpm}`);
    assert.ok(state.onsets.length > 0);
});

test("beat estimate resets after silence and clamps bpm", () => {
    let state = B.initialState();
    for (let i = 0; i < 20; i++)
        state = B.update(state, i % 2 === 0 ? loud : quiet, i * 150); // 200 BPM-ish
    assert.ok(state.bpm >= 60 && state.bpm <= 200);
    state = B.update(state, quiet, 5000);
    assert.equal(state.bpm, 120);
    assert.equal(state.onsets.length, 0);
});

test("beat estimate tolerates empty and malformed frames", () => {
    let state = B.initialState();
    state = B.update(state, [], 100);
    state = B.update(state, null, 200);
    state = B.update(state, ["x", NaN, -5, 99], 300);
    assert.ok(isFinite(state.bpm) && state.bpm >= 60 && state.bpm <= 200);
    assert.equal(B.update(null, [], 0).bpm, 120);
});
