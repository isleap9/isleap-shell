import test from "node:test";
import assert from "node:assert";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { loadQmlLibrary } from "../lib/qml-library.mjs";

const dir = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../../quickshell/services");
const R = loadQmlLibrary(path.join(dir, "RecorderFormat.js"), [
    "parseRecordingName", "sortRecordingNames", "formatRecordingLabel",
    "formatElapsed", "recordModeArgs"
]);

test("parseRecordingName parses valid names and rejects invalid ones", () => {
    const ok = R.parseRecordingName("recording_20261217_14-05-09.mp4");
    assert.equal(ok.valid, true);
    assert.equal(ok.date.getFullYear(), 2026);
    assert.equal(ok.date.getMonth(), 11);
    assert.equal(ok.date.getDate(), 17);
    assert.equal(ok.date.getHours(), 14);
    assert.equal(ok.date.getMinutes(), 5);
    assert.equal(ok.date.getSeconds(), 9);

    for (const bad of [
        "recording_x.mp4",
        "clip.mp4",
        "recording_20261340_99-99-99.mp4",
        "recording_20260231_10-00-00.mp4",
        null,
        undefined,
        ""
    ]) {
        const res = R.parseRecordingName(bad);
        assert.equal(res.valid, false, `expected invalid for ${String(bad)}`);
        assert.equal(res.date, null, `expected null date for ${String(bad)}`);
    }
});

test("parseRecordingName accepts a full path", () => {
    const ok = R.parseRecordingName("/tmp/recs/recording_20261217_14-05-09.mp4");
    assert.equal(ok.valid, true);
    assert.equal(ok.date.getDate(), 17);
});

test("sortRecordingNames sorts newest first and filters garbage", () => {
    const sorted = R.sortRecordingNames(
        "recording_20261217_14-05-09.mp4\nrecording_20261216_09-00-00.mp4\ngarbage.mp4\n"
    );
    assert.deepEqual(Array.from(sorted), [
        "recording_20261217_14-05-09.mp4",
        "recording_20261216_09-00-00.mp4"
    ]);

    const fromArray = R.sortRecordingNames([
        "recording_20261216_09-00-00.mp4",
        null,
        42,
        "recording_20261217_14-05-09.mp4",
        "recording_20261340_99-99-99.mp4"
    ]);
    assert.deepEqual(Array.from(fromArray), [
        "recording_20261217_14-05-09.mp4",
        "recording_20261216_09-00-00.mp4"
    ]);

    assert.deepEqual(Array.from(R.sortRecordingNames(null)), []);
});

test("formatRecordingLabel renders 24h and 12h labels", () => {
    const name = "recording_20261217_14-05-09.mp4";
    assert.equal(R.formatRecordingLabel(name, false), "Recording at Dec 17, 14:05");
    assert.equal(R.formatRecordingLabel(name, true), "Recording at Dec 17, 2:05 PM");
    assert.equal(R.formatRecordingLabel("recording_20261217_00-05-09.mp4", true), "Recording at Dec 17, 12:05 AM");
    assert.equal(R.formatRecordingLabel("recording_20261217_12-05-09.mp4", true), "Recording at Dec 17, 12:05 PM");
    assert.equal(R.formatRecordingLabel("garbage.mp4", false), "");
    assert.equal(R.formatRecordingLabel(null, false), "");
});

test("formatElapsed formats seconds, minutes and hours", () => {
    assert.equal(R.formatElapsed(0), "0:00");
    assert.equal(R.formatElapsed(65), "1:05");
    assert.equal(R.formatElapsed(3661), "1:01:01");
    assert.equal(R.formatElapsed(-5), "0:00");
    assert.equal(R.formatElapsed(NaN), "0:00");
    assert.equal(R.formatElapsed(null), "0:00");
});

test("recordModeArgs maps modes to fresh argument arrays", () => {
    assert.deepEqual(Array.from(R.recordModeArgs("fullscreen")), []);
    assert.deepEqual(Array.from(R.recordModeArgs("region")), ["-r"]);
    assert.deepEqual(Array.from(R.recordModeArgs("fullscreen-sound")), ["-s"]);
    assert.deepEqual(Array.from(R.recordModeArgs("region-sound")), ["-sr"]);
    assert.deepEqual(Array.from(R.recordModeArgs("unknown")), []);
    assert.deepEqual(Array.from(R.recordModeArgs(null)), []);

    const first = R.recordModeArgs("region");
    const second = R.recordModeArgs("region");
    assert.notEqual(first, second);
    first.push("mutated");
    assert.deepEqual(Array.from(R.recordModeArgs("region")), ["-r"]);
});
