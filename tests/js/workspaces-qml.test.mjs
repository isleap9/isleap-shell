import test from "node:test";
import assert from "node:assert";
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../..");
const read = rel => fs.readFileSync(path.join(root, rel), "utf8");

test("workspaces use address-keyed parity helpers", () => {
    const ws = read("quickshell/modules/frame/bar/Workspaces.qml");
    const cell = read("quickshell/modules/frame/bar/workspaces/WorkspaceCell.qml");
    const special = read("quickshell/modules/frame/bar/SpecialWorkspaces.qml");
    assert.match(ws, /WorkspaceFormat/);
    assert.match(ws, /Hypr\.toplevelsForWs/);
    assert.match(ws, /SpecialWorkspaces/);
    assert.match(ws, /ignoredTags/);
    assert.match(ws, /toggleSpecial/);
    assert.match(cell, /labelText/);
    assert.match(cell, /iconName/);
    assert.match(cell, /GapMarkers/);
    assert.match(special, /specialWorkspaceIcons/);
    assert.match(special, /showWindowsOnSpecialWorkspaces/);
    assert.ok(fs.existsSync(path.join(root, "quickshell/modules/frame/bar/GapMarkers.qml")));
});
