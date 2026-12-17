import test from "node:test";
import assert from "node:assert";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { loadQmlLibrary } from "../lib/qml-library.mjs";

const dir = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../../quickshell/services");
const T = loadQmlLibrary(path.join(dir, "ToolCheck.js"), ["findTools", "hasTool"]);

test("findTools maps probed command lines", () => {
    assert.deepEqual(T.findTools("cava\nnmcli\n"), { cava: true, nmcli: true });
    assert.deepEqual(T.findTools(""), {});
    assert.deepEqual(T.findTools("cava\r\n  \nnmcli\n"), { cava: true, nmcli: true });
});

test("hasTool checks exact tool names", () => {
    assert.equal(T.hasTool("cava\n", "cava"), true);
    assert.equal(T.hasTool("cava\n", "nmcli"), false);
    assert.equal(T.hasTool("", "cava"), false);
});
