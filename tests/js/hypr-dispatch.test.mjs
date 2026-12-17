import test from "node:test";
import assert from "node:assert";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { loadQmlLibrary } from "../lib/qml-library.mjs";

const dir = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../../quickshell/services");
const D = loadQmlLibrary(path.join(dir, "HyprDispatch.js"), [
    "luaString", "normalizeAddress", "focusWorkspace", "toggleSpecial",
    "moveWindowToWorkspace", "toggleWindowFloat", "toggleWindowPin", "killWindow"
]);

test("luaString escapes control chars, backslashes and quotes", () => {
    assert.equal(D.luaString("2"), '"2"');
    assert.equal(D.luaString('a"b'), '"a\\034b"');
    assert.equal(D.luaString("a\\b"), '"a\\092b"');
    assert.equal(D.luaString("\n"), '"\\010"');
});

test("normalizeAddress strips whitespace and one 0x prefix", () => {
    assert.equal(D.normalizeAddress(" 0xABC "), "ABC");
    assert.equal(D.normalizeAddress("abc"), "abc");
    assert.equal(D.normalizeAddress("0x0x1"), "0x1");
    assert.equal(D.normalizeAddress(null), "");
});

test("dispatch strings are exact", () => {
    assert.equal(D.focusWorkspace("2"), 'hl.dsp.focus({ workspace = "2" })');
    assert.equal(D.toggleSpecial("special:code"), 'hl.dsp.workspace.toggle_special("code")');
    assert.equal(D.toggleSpecial("special:"), 'hl.dsp.workspace.toggle_special("")');
    assert.equal(D.moveWindowToWorkspace("0xabc", "3"), 'hl.dsp.window.move({ window = "address:0xabc", workspace = "3", follow = true })');
    assert.equal(D.moveWindowToWorkspace("abc", "3", false), 'hl.dsp.window.move({ window = "address:0xabc", workspace = "3", follow = false })');
    assert.equal(D.toggleWindowFloat("0xabc"), 'hl.dsp.window.float({ window = "address:0xabc" })');
    assert.equal(D.toggleWindowPin("abc"), 'hl.dsp.window.pin({ window = "address:0xabc" })');
    assert.equal(D.killWindow("abc"), 'hl.dsp.window.kill({ window = "address:0xabc" })');
});
