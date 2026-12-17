import test from "node:test";
import assert from "node:assert";
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../..");
const read = rel => fs.readFileSync(path.join(root, rel), "utf8");

test("dashboard opening guards and edge sensors are wired", () => {
    const drawers = read("quickshell/services/Drawers.qml");
    const host = read("quickshell/modules/drawers/DrawerHost.qml");
    const sensors = read("quickshell/modules/drawers/DrawerEdgeSensors.qml");
    const user = read("quickshell/modules/drawers/dashboard/widgets/UserCard.qml");
    const calendar = read("quickshell/modules/drawers/dashboard/widgets/CalendarCard.qml");
    assert.match(drawers, /Config\.dashboard\.enabled/);
    assert.match(drawers, /dashboardHoverActive/);
    assert.match(drawers, /function openHover\s*\(/);
    assert.match(sensors, /dashboardHoverSensor/);
    assert.match(sensors, /launcherHoverSensor/);
    assert.match(sensors, /dashboardAreaHover/);
    assert.match(sensors, /dragThreshold/);
    assert.match(sensors, /showOnHover/);
    assert.match(sensors, /dashboardLeaveTimer/);
    assert.match(host, /DrawerEdgeSensors\s*\{/);
    assert.match(user, /Drawers\.close\(\)/);
    assert.match(calendar, /MiddleButton/);
});
