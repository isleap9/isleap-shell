import test from "node:test";
import assert from "node:assert";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { loadQmlLibrary } from "../lib/qml-library.mjs";

const dir = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../../quickshell/services");
const W = loadQmlLibrary(path.join(dir, "WorkspaceFormat.js"), [
    "resolveDisplayType", "workspaceLabel", "isIgnoredToplevel",
    "isSpecialWorkspace", "specialWorkspaces"
]);

test("display type compatibility with legacy isleap style", () => {
    assert.equal(W.resolveDisplayType("icons", "dots"), "icons");
    assert.equal(W.resolveDisplayType("text", "dots"), "text");
    assert.equal(W.resolveDisplayType("shapes", "shapes"), "shapes");
    assert.equal(W.resolveDisplayType("shapes", "pills"), "shapes");
    assert.equal(W.resolveDisplayType("shapes", "dots"), "dots");
    assert.equal(W.resolveDisplayType("shapes", "numbers"), "text");
    assert.equal(W.resolveDisplayType("shapes", "bogus"), "shapes");
});

test("workspace labels, precedence and capitalisation", () => {
    const base = { address: "1", name: "1", focused: false, occupied: false, label: "", occupiedLabel: "", activeLabel: "", capitalisation: "preserve" };
    assert.equal(W.workspaceLabel(base), "1");
    assert.equal(W.workspaceLabel({ ...base, focused: true, occupied: true, label: "L", occupiedLabel: "O", activeLabel: "A" }), "A");
    assert.equal(W.workspaceLabel({ ...base, focused: true, occupied: true, label: "L", occupiedLabel: "O" }), "O");
    assert.equal(W.workspaceLabel({ ...base, focused: false, occupied: true, label: "L", occupiedLabel: "O" }), "O");
    assert.equal(W.workspaceLabel({ ...base, label: "L", capitalisation: "upper" }), "L");
    assert.equal(W.workspaceLabel({ ...base, address: "code", name: "special:code" }), "c");
    assert.equal(W.workspaceLabel({ ...base, address: "code", name: "special:code", capitalisation: "upper" }), "C");
    assert.equal(W.workspaceLabel({ ...base, address: "code", name: "Code", capitalisation: "lower" }), "c");
});

test("ignored tags and special workspace selection", () => {
    const ipc = { class: "kitty", mapped: true, tags: ["foo*", "bar"] };
    assert.equal(W.isIgnoredToplevel(ipc, ["foo"]), true);
    assert.equal(W.isIgnoredToplevel(ipc, ["baz"]), false);
    assert.equal(W.isIgnoredToplevel({ class: "", mapped: true }, ["foo"]), true);
    assert.equal(W.isIgnoredToplevel({ class: "kitty", mapped: false }, ["foo"]), true);
    assert.equal(W.isIgnoredToplevel(null, ["foo"]), true);
    assert.equal(W.isSpecialWorkspace({ lastIpcObject: { type: "special" } }), true);
    assert.equal(W.isSpecialWorkspace({ lastIpcObject: { type: "workspace" } }), false);
    assert.equal(W.isSpecialWorkspace(null), false);
    const list = [
        { address: "s1", monitor: "DP-1", lastIpcObject: { type: "special" } },
        { address: "s2", monitor: "HDMI-A-1", lastIpcObject: { type: "special" } },
        { address: "1", monitor: "DP-1", lastIpcObject: { type: "workspace" } }
    ];
    assert.deepEqual(Array.from(W.specialWorkspaces(list, "DP-1", true)).map(w => w.address), ["s1"]);
    assert.deepEqual(Array.from(W.specialWorkspaces(list, "DP-1", false)).map(w => w.address), ["s1", "s2"]);
});
