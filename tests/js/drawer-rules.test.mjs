import test from "node:test";
import assert from "node:assert";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { loadQmlLibrary } from "../lib/qml-library.mjs";

const dir = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../../quickshell/services");
const D = loadQmlLibrary(path.join(dir, "DrawerRules.js"), [
    "dashboardHoverEnabled", "dashboardDrag", "sessionCloseDrag",
    "inOsdBand", "drawerHoverBlockedByOsdBand", "catcherHandlesDrawer", "commandList"
]);

test("dashboard hover requires all flags", () => {
    assert.equal(D.dashboardHoverEnabled(true, true, true), true);
    assert.equal(D.dashboardHoverEnabled(true, false, true), false);
    assert.equal(D.dashboardHoverEnabled(true, true, false), false);
    assert.equal(D.dashboardHoverEnabled(false, true, true), false);
});

test("dashboard drag and session close thresholds", () => {
    assert.equal(D.dashboardDrag(50, 50, false), "open");
    assert.equal(D.dashboardDrag(49, 50, false), "none");
    assert.equal(D.dashboardDrag(-50, 50, true), "close");
    assert.equal(D.dashboardDrag(-49, 50, true), "none");
    assert.equal(D.dashboardDrag(100, 50, true), "none");
    assert.equal(D.sessionCloseDrag(30, 30), true);
    assert.equal(D.sessionCloseDrag(29, 30), false);
});

test("key catcher handles only drawers without their own key handling", () => {
    assert.equal(D.catcherHandlesDrawer(""), false);
    assert.equal(D.catcherHandlesDrawer("launcher"), false);
    assert.equal(D.catcherHandlesDrawer("power"), false);
    assert.equal(D.catcherHandlesDrawer("dashboard"), true);
    assert.equal(D.catcherHandlesDrawer("controlcenter"), true);
});

test("command lists reject strings and accept arrays/array-likes", () => {
    assert.deepEqual(D.commandList(["systemctl", "reboot"]), ["systemctl", "reboot"]);
    assert.deepEqual(D.commandList({ 0: "a", 1: "b", length: 2 }), ["a", "b"]);
    assert.deepEqual(D.commandList("systemctl reboot"), []);
    assert.deepEqual(D.commandList(null), []);
    assert.deepEqual(D.commandList(42), []);
});

test("shared-edge OSD band precedence", () => {
    assert.equal(D.inOsdBand(150, 150, 300), true);
    assert.equal(D.inOsdBand(0, 150, 300), true);
    assert.equal(D.inOsdBand(301, 150, 300), false);
    assert.equal(D.inOsdBand(-1, 150, 300), false);
    assert.equal(D.drawerHoverBlockedByOsdBand(true, true, true, 150, 150, 300), true);
    assert.equal(D.drawerHoverBlockedByOsdBand(true, true, true, -10, 150, 300), false);
    assert.equal(D.drawerHoverBlockedByOsdBand(false, true, true, 150, 150, 300), false);
    assert.equal(D.drawerHoverBlockedByOsdBand(true, false, true, 150, 150, 300), false);
    assert.equal(D.drawerHoverBlockedByOsdBand(true, true, false, 150, 150, 300), false);
});
