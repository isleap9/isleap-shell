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
    assert.match(drawers, /cfg\.dashboard\.enabled/);
    assert.match(drawers, /Config\.forScreen\(/);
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

test("stacked OSD, config keys and hover precedence are wired", () => {
    const state = read("quickshell/services/OsdState.qml");
    const osd = read("quickshell/modules/drawers/Osd.qml");
    const panel = read("quickshell/modules/drawers/OsdPanel.qml");
    const sensors = read("quickshell/modules/drawers/DrawerEdgeSensors.qml");
    assert.match(state, /screenCfg\.osd\.enabled/);
    assert.match(state, /hideDelay/);
    assert.match(state, /enableMicrophone|showSource/);
    assert.match(state, /enableBrightness|showBrightness/);
    assert.match(state, /showOnHover|setHovered/);
    assert.match(state, /Drawers\.current/);
    assert.match(panel, /M3Slider/);
    assert.match(panel, /setSourceVolume/);
    assert.match(panel, /setPercent|setBrightness/);
    assert.match(osd, /OsdPanel\s*\{/);
    assert.match(osd, /fullHeight/);
    assert.match(sensors, /osdEdgeSensor/);
    assert.match(sensors, /drawerHoverBlockedByOsdBand/);
    assert.match(sensors, /OsdState\.setHovered/);
});

test("notifications honor config, fullscreen, rich body and action click", () => {
    const notifs = read("quickshell/services/Notifs.qml");
    const card = read("quickshell/modules/drawers/ToastCard.qml");
    const content = read("quickshell/modules/drawers/ToastContent.qml");
    const body = read("quickshell/modules/drawers/NotifBody.qml");
    const row = read("quickshell/modules/drawers/ControlCenterNotification.qml");
    assert.match(notifs, /bodyMarkupSupported:\s*true/);
    assert.match(notifs, /bodyHyperlinksSupported:\s*true/);
    assert.match(notifs, /bodyImagesSupported:\s*true/);
    assert.match(notifs, /NotifRules\.shouldShowPopup/);
    assert.match(notifs, /NotifRules\.expireDelayMs/);
    assert.match(notifs, /hasFullscreenWindow/);
    assert.match(card, /clampClearThreshold/);
    assert.match(card, /clampExpandThreshold/);
    assert.match(card, /Notifs\.expireDelayMs/);
    assert.match(content, /NotifBody\s*\{/);
    assert.match(body, /MarkdownText/);
    assert.match(body, /isMarkdownBody|MarkdownText/);
    assert.match(content, /onLinkActivated/);
    assert.match(content, /actionClickAction/);
    assert.match(content, /openExpanded/);
    assert.match(row, /MarkdownText/);
    assert.match(row, /"default"/);
});

test("power menu uses session config, keys, drag guard and gif", () => {
    const drawers = read("quickshell/services/Drawers.qml");
    const power = read("quickshell/modules/drawers/PowerMenu.qml");
    const card = read("quickshell/modules/drawers/PowerActionCard.qml");
    const host = read("quickshell/modules/drawers/DrawerHost.qml");
    assert.match(drawers, /cfg\.session\.enabled/);
    assert.match(power, /Config\.session\.icons|session\.icons/);
    assert.match(power, /Config\.session\.commands|session\.commands/);
    assert.match(power, /SessionManager\.exec/);
    assert.match(power, /SessionManager\.lock/);
    assert.match(power, /vimKeybinds/);
    assert.match(power, /dragThreshold/);
    assert.match(power, /sessionGif/);
    assert.match(power, /sessionGifSpeed/);
    assert.match(power, /PowerActionCard\s*\{/);
    assert.match(card, /confirming/);
    assert.match(host, /powerContent\.implicitWidth/);
});

test("keyboard focus, dashboard close drag and OSD band gating are wired", () => {
    const frame = read("quickshell/modules/frame/Frame.qml");
    const host = read("quickshell/modules/drawers/DrawerHost.qml");
    const sensors = read("quickshell/modules/drawers/DrawerEdgeSensors.qml");
    const dashboard = read("quickshell/modules/drawers/Dashboard.qml");
    const power = read("quickshell/modules/drawers/PowerMenu.qml");
    assert.match(frame, /DrawerRules\.catcherHandlesDrawer/);
    assert.match(host, /powerContent\.forceActiveFocus/);
    assert.match(power, /forceActiveFocus/);
    assert.match(dashboard, /dashboardCloseDrag/);
    assert.match(dashboard, /DragHandler\s*\{/);
    assert.doesNotMatch(sensors, /DragHandler\s*\{/);
    assert.match(sensors, /function hoverBlockedByOsd[\s\S]{0,400}Drawers\.current === ""/);
});

test("deferred minor fixes are wired", () => {
    const vis = read("quickshell/modules/drawers/dashboard/widgets/CoverVisualiser.qml");
    const mini = read("quickshell/modules/drawers/dashboard/widgets/MediaMiniCard.qml");
    const power = read("quickshell/modules/drawers/PowerMenu.qml");
    const dashboard = read("quickshell/modules/drawers/Dashboard.qml");
    const osd = read("quickshell/modules/drawers/Osd.qml");
    const panel = read("quickshell/modules/drawers/OsdPanel.qml");
    const body = read("quickshell/modules/drawers/NotifBody.qml");
    const rules = read("quickshell/services/DrawerRules.js");
    assert.match(vis, /readonly property bool useCava/);
    assert.match(vis, /if \(!root\.useCava\)/);
    assert.doesNotMatch(mini, /blockLoading:\s*true/);
    assert.doesNotMatch(power, /blockLoading:\s*true/);
    assert.match(dashboard, /FileView\s*\{/);
    assert.match(dashboard, /mediaGifFile/);
    assert.match(dashboard, /onMediaGifConfiguredChanged|onMediaGifExistsChanged/);
    assert.match(power, /DrawerRules\.commandList/);
    assert.match(rules, /function commandList/);
    assert.match(osd, /Behavior on fullHeight/);
    assert.match(panel, /Behavior on implicitHeight/);
    assert.match(panel, /Behavior on opacity/);
    assert.match(body, /enabled: root\.expanded/);
    assert.match(body, /enabled: !root\.expanded/);
});
