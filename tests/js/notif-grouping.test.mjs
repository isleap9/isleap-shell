import test from "node:test";
import assert from "node:assert";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { loadQmlLibrary } from "../lib/qml-library.mjs";

const dir = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../../quickshell/services");
const G = loadQmlLibrary(path.join(dir, "NotifGrouping.js"), [
    "groupByApp",
    "activeNotifs",
    "groupUrgency",
    "previewSlice",
    "formatAge",
    "formatTime",
    "clearTargets",
    "shouldShowToasterToast"
]);

test("groupByApp skips null/closed, preserves group order, normalizes app names", () => {
    const a1 = { id: "a1", appName: "Firefox" };
    const b1 = { id: "b1", appName: "Discord" };
    const a2 = { id: "a2", appName: "  Firefox " };
    const blank = { id: "o1", appName: "   " };
    const missing = { id: "o2" };
    const closed = { id: "c1", appName: "Firefox", closed: true };
    const groups = G.groupByApp([null, a1, closed, b1, blank, a2, missing]);
    assert.deepEqual(groups.map(g => g.app), ["Firefox", "Discord", "Other"]);
    assert.deepEqual(groups[0].entries.map(e => e.id), ["a1", "a2"]);
    assert.deepEqual(groups[1].entries.map(e => e.id), ["b1"]);
    assert.deepEqual(groups[2].entries.map(e => e.id), ["o1", "o2"]);
    assert.deepEqual(Array.from(G.groupByApp(null)), []);
    assert.deepEqual(Array.from(G.groupByApp([])), []);
});

test("activeNotifs returns only open entries of the normalized app", () => {
    const a1 = { id: "a1", appName: "Firefox" };
    const aClosed = { id: "a2", appName: "Firefox", closed: true };
    const a3 = { id: "a3", appName: "Firefox " };
    const other = { id: "o1", appName: "" };
    const missing = { id: "o2" };
    const entries = [null, a1, aClosed, other, a3, missing];
    assert.deepEqual(Array.from(G.activeNotifs(entries, "Firefox")).map(e => e.id), ["a1", "a3"]);
    assert.deepEqual(Array.from(G.activeNotifs(entries, " Other ")).map(e => e.id), ["o1", "o2"]);
    assert.deepEqual(Array.from(G.activeNotifs(entries, "Other")).map(e => e.id), ["o1", "o2"]);
    assert.deepEqual(Array.from(G.activeNotifs(entries, "Unknown")), []);
    assert.deepEqual(Array.from(G.activeNotifs(null, "Firefox")), []);
});

test("groupUrgency picks max normalized urgency", () => {
    assert.equal(G.groupUrgency([]), 1);
    assert.equal(G.groupUrgency(null), 1);
    assert.equal(G.groupUrgency([{ urgency: 0 }, { urgency: 1 }]), 1);
    assert.equal(G.groupUrgency([{ urgency: 0 }, { urgency: 2 }, { urgency: 1 }]), 2);
    assert.equal(G.groupUrgency([{ urgency: 1 }, {}, { urgency: NaN }, { urgency: null }]), 1);
});

test("previewSlice includes closed entries until open count reaches limit", () => {
    const a = { name: "a", closed: false };
    const b = { name: "b", closed: true };
    const c = { name: "c", closed: false };
    const d = { name: "d", closed: false };
    const input = [a, b, c, d];
    const names = list => Array.from(list).map(e => e.name);

    assert.deepEqual(names(G.previewSlice(input, false, 2)), ["a", "b", "c"]);
    assert.deepEqual(names(G.previewSlice(input, false, 1)), ["a"]);
    assert.deepEqual(names(G.previewSlice(input, true, 2)), ["a", "b", "c", "d"]);
    assert.deepEqual(names(G.previewSlice(input, false, 0)), []);
    assert.deepEqual(names(G.previewSlice(input, false, NaN)), []);
    assert.deepEqual(names(G.previewSlice(input, true, 0)), ["a", "b", "c", "d"]);
    assert.deepEqual(input.map(e => e.name), ["a", "b", "c", "d"]);
    assert.notEqual(G.previewSlice(input, true, 2), input);
    assert.deepEqual(names(G.previewSlice(null, false, 2)), []);
});

test("formatAge formats minutes, hours, days and clamps invalid values", () => {
    assert.equal(G.formatAge(0), "now");
    assert.equal(G.formatAge(0.5), "now");
    assert.equal(G.formatAge(1), "1m");
    assert.equal(G.formatAge(90), "1h");
    assert.equal(G.formatAge(60 * 24 * 2 + 5), "2d");
    assert.equal(G.formatAge(-5), "now");
    assert.equal(G.formatAge(NaN), "now");
});

test("formatTime formats local 24h and 12h times", () => {
    const ts = new Date(2026, 11, 17, 14, 5).getTime();
    assert.equal(G.formatTime(ts, false), "14:05");
    assert.equal(G.formatTime(ts, true), "2:05 PM");
    assert.equal(G.formatTime(new Date(2026, 11, 17, 0, 5).getTime(), true), "12:05 AM");
    assert.equal(G.formatTime(new Date(2026, 11, 17, 12, 5).getTime(), true), "12:05 PM");
    assert.equal(G.formatTime(NaN, false), "");
    assert.equal(G.formatTime(undefined, false), "");
    assert.equal(G.formatTime(null, false), "");
    assert.equal(G.formatTime("not-a-date", false), "");
});

test("clearTargets returns open entries for one app up to limit", () => {
    const entries = [];
    for (let i = 0; i < 35; i++)
        entries.push({ id: "f" + i, appName: "Firefox", closed: i % 7 === 0 });
    entries.push({ id: "d1", appName: "Discord" });
    assert.equal(G.clearTargets(entries, "Firefox").length, 30);
    assert.deepEqual(Array.from(G.clearTargets(entries, "Firefox", 2)).map(e => e.id), ["f1", "f2"]);
    assert.deepEqual(Array.from(G.clearTargets(entries, "Firefox", 0)), []);
    assert.deepEqual(Array.from(G.clearTargets(entries, "Firefox", -1)), []);
    assert.deepEqual(Array.from(G.clearTargets(entries, "Firefox", NaN)), []);
    assert.deepEqual(Array.from(G.clearTargets(entries, "Other")).map(e => e.id), []);
    assert.deepEqual(Array.from(G.clearTargets(null, "Firefox")), []);
});

test("shouldShowToasterToast respects fullscreen mode filtering", () => {
    assert.equal(G.shouldShowToasterToast({ type: "info", fullscreenActive: true, mode: "off" }), false);
    assert.equal(G.shouldShowToasterToast({ type: "warning", fullscreenActive: false, mode: "off" }), true);

    assert.equal(G.shouldShowToasterToast({ type: "warning", fullscreenActive: true, mode: "important" }), true);
    assert.equal(G.shouldShowToasterToast({ type: "error", fullscreenActive: true, mode: "important" }), true);
    assert.equal(G.shouldShowToasterToast({ type: "info", fullscreenActive: true, mode: "important" }), false);
    assert.equal(G.shouldShowToasterToast({ type: "success", fullscreenActive: true, mode: "important" }), false);
    assert.equal(G.shouldShowToasterToast({ fullscreenActive: true, mode: "important" }), false);
    assert.equal(G.shouldShowToasterToast({ type: "info", fullscreenActive: false, mode: "important" }), true);
    assert.equal(G.shouldShowToasterToast({ type: "success", fullscreenActive: false, mode: "important" }), true);

    assert.equal(G.shouldShowToasterToast({ type: "info", fullscreenActive: true, mode: "all" }), true);
    assert.equal(G.shouldShowToasterToast({ type: "info", fullscreenActive: true, mode: "mystery" }), true);
    assert.equal(G.shouldShowToasterToast({ type: "info", fullscreenActive: true }), false);
    assert.equal(G.shouldShowToasterToast(undefined), true);
    assert.equal(G.shouldShowToasterToast(null), true);
    assert.equal(G.shouldShowToasterToast(), true);
});
