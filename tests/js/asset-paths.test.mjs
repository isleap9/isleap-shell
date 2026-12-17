import test from "node:test";
import assert from "node:assert";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { loadQmlLibrary } from "../lib/qml-library.mjs";

const dir = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../../quickshell/services");
const A = loadQmlLibrary(path.join(dir, "AssetPaths.js"), ["resolvePath", "assetUrl"]);

test("asset paths expand home and file URLs safely", () => {
    assert.equal(A.resolvePath("~/Pics/a b.gif", "/home/u"), "/home/u/Pics/a b.gif");
    assert.equal(A.resolvePath("~", "/home/u"), "/home/u");
    assert.equal(A.resolvePath("/tmp/a.gif", "/home/u"), "/tmp/a.gif");
    assert.equal(A.resolvePath("file:///tmp/a%20b.gif", "/home/u"), "/tmp/a b.gif");
    assert.equal(A.resolvePath("", "/home/u"), "");
    assert.equal(A.resolvePath("root:/assets/x.gif", "/home/u"), "");
    assert.equal(A.resolvePath("relative/x.gif", "/home/u"), "");
    assert.equal(A.assetUrl("~/a b.gif", "/home/u"), "file:///home/u/a%20b.gif");
    assert.equal(A.assetUrl("", "/home/u"), "");
});
