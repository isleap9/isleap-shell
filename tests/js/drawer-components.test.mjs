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

test("media visuals, beat tracker, gif and position tick are wired", () => {
    const vis = read("quickshell/modules/drawers/dashboard/widgets/CoverVisualiser.qml");
    const bt = read("quickshell/services/BeatTracker.qml");
    const audio = read("quickshell/services/Audio.qml");
    const mini = read("quickshell/modules/drawers/dashboard/widgets/MediaMiniCard.qml");
    const details = read("quickshell/modules/drawers/dashboard/widgets/MediaDetails.qml");
    const player = read("quickshell/services/Player.qml");
    const dashboard = read("quickshell/modules/drawers/Dashboard.qml");
    assert.match(vis, /Audio\.cava\.acquire\("dashboard-visualiser"\)/);
    assert.match(vis, /Audio\.cava\.release\("dashboard-visualiser"\)/);
    assert.match(vis, /Audio\.cava\.values/);
    assert.match(bt, /BeatEstimate/);
    assert.match(bt, /acquire\("dashboard-beat"\)/);
    assert.match(bt, /release\("dashboard-beat"\)/);
    assert.match(audio, /beatTracker/);
    assert.match(dashboard, /BeatTracker\.active/);
    assert.match(mini, /mediaGif/);
    assert.match(mini, /mediaGifSpeedAdjustment/);
    assert.match(mini, /Audio\.beatTracker\.bpm/);
    assert.match(details, /mediaUpdateInterval/);
    assert.match(details, /Player\.refreshPosition/);
    assert.match(player, /function refreshPosition/);
});
