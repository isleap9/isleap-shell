import test from "node:test";
import assert from "node:assert";
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../..");
const read = rel => fs.readFileSync(path.join(root, rel), "utf8");

test("audio popout is implemented and registered", () => {
    const popout = read("quickshell/modules/popouts/AudioPopout.qml");
    const host = read("quickshell/modules/popouts/PopoutHost.qml");
    assert.match(popout, /Audio\.sinks/);
    assert.match(popout, /Audio\.sources/);
    assert.match(popout, /Audio\.setVolume/);
    assert.match(popout, /Open settings/);
    assert.match(host, /AudioPopout/);
    assert.match(host, /case "audio"/);
});

test("active window popout and window info are implemented and registered", () => {
    const popout = read("quickshell/modules/popouts/ActiveWindowPopout.qml");
    const winfo = read("quickshell/modules/popouts/windowinfo/WindowInfo.qml");
    const preview = read("quickshell/modules/popouts/windowinfo/WindowPreview.qml");
    const details = read("quickshell/modules/popouts/windowinfo/WindowDetails.qml");
    const actions = read("quickshell/modules/popouts/windowinfo/WindowActions.qml");
    const host = read("quickshell/modules/popouts/PopoutHost.qml");
    assert.match(popout, /ScreencopyView/);
    assert.match(popout, /Popouts\.detach\("winfo"\)/);
    assert.match(winfo, /WindowPreview/);
    assert.match(winfo, /WindowDetails/);
    assert.match(winfo, /WindowActions/);
    assert.match(preview, /ScreencopyView/);
    assert.match(details, /Fullscreen state/);
    assert.match(actions, /moveWindowToWorkspace/);
    assert.match(host, /ActiveWindowPopout/);
    assert.match(host, /case "activewindow"/);
    assert.match(host, /WindowInfo/);
});

test("network and wireless password popouts are implemented and registered", () => {
    const popout = read("quickshell/modules/popouts/NetworkPopout.qml");
    const wireless = read("quickshell/modules/popouts/NetworkWirelessList.qml");
    const ethernet = read("quickshell/modules/popouts/NetworkEthernetList.qml");
    const password = read("quickshell/modules/popouts/WirelessPasswordPopout.qml");
    const host = read("quickshell/modules/popouts/PopoutHost.qml");
    assert.match(popout, /PasswordRequired/);
    assert.match(wireless, /rescanWifi/);
    assert.match(wireless, /openPassword/);
    assert.match(ethernet, /connectEthernet/);
    assert.match(password, /editPassword/);
    assert.match(password, /Popouts\.backToNetwork/);
    assert.match(password, /Nmcli\.connect/);
    assert.match(host, /NetworkPopout/);
    assert.match(host, /WirelessPasswordPopout/);
    assert.match(host, /case "network"/);
    assert.match(host, /case "wirelesspassword"/);
});

test("bluetooth and battery popouts are implemented and registered", () => {
    const bluetooth = read("quickshell/modules/popouts/BluetoothPopout.qml");
    const row = read("quickshell/modules/popouts/BluetoothDeviceRow.qml");
    const battery = read("quickshell/modules/popouts/BatteryPopout.qml");
    const host = read("quickshell/modules/popouts/PopoutHost.qml");
    assert.match(bluetooth, /setDiscovering/);
    assert.match(bluetooth, /Open settings/);
    assert.match(row, /device\.forget|forget\(\)/);
    assert.match(row, /Bluetooth\.isLoading/);
    assert.match(battery, /PowerProfiles\.profile/);
    assert.match(battery, /formatDuration/);
    assert.match(battery, /PerformanceDegradationReason/);
    assert.match(host, /BluetoothPopout/);
    assert.match(host, /BatteryPopout/);
    assert.match(host, /case "bluetooth"/);
    assert.match(host, /case "battery"/);
});

test("keyboard layout and tray menu popouts are implemented and registered", () => {
    const kb = read("quickshell/modules/popouts/KbLayoutPopout.qml");
    const tray = read("quickshell/modules/popouts/TrayMenuPopout.qml");
    const host = read("quickshell/modules/popouts/PopoutHost.qml");
    assert.match(kb, /switchToLayout/);
    assert.match(kb, /XKB limitation: maximum 4 layouts allowed/);
    assert.match(kb, /refreshLayouts/);
    assert.match(tray, /QsMenuOpener/);
    assert.match(tray, /popSubmenu/);
    assert.match(tray, /handleBackspace/);
    assert.match(host, /KbLayoutPopout/);
    assert.match(host, /TrayMenuPopout/);
    assert.match(host, /case "kblayout"/);
    assert.match(host, /case "traymenu"/);
    assert.match(tray, /hasMenuEntries/);
});

test("popout host gates per-screen rendering, unloads content and clips overflow", () => {
    const host = read("quickshell/modules/popouts/PopoutHost.qml");
    assert.match(host, /winfoLoader[\s\S]*?active:\s*root\.activeHere\s*&&\s*Popouts\.detachedMode === "winfo"/);
    assert.match(host, /id: contentLoader[\s\S]*?active:\s*root\.activeHere\s*\|\|\s*root\.closing/);
    assert.match(host, /Flickable/);
    assert.match(host, /clip:\s*true/);
});

test("popout host animates close before unloading content", () => {
    const host = read("quickshell/modules/popouts/PopoutHost.qml");
    assert.match(host, /property bool closing: false/);
    assert.match(host, /visible:\s*root\.activeHere\s*\|\|\s*root\.closing/);
    assert.match(host, /closingTimer/);
    assert.match(host, /interval:\s*Math\.max\(1,\s*Appearance\.anim\.defaultSpatial\)/);
});

test("popout host keeps displayed content while closing", () => {
    const host = read("quickshell/modules/popouts/PopoutHost.qml");
    const sync = host.match(/function syncDisplayed\(\): void \{([\s\S]*?)\n    \}/);
    assert.ok(sync, "syncDisplayed function present");
    assert.match(sync[1], /Popouts\.currentName\s*===\s*""|Popouts\.currentName\.length\s*===\s*0/);
    assert.match(host, /function onCurrentNameChanged\(\)\s*\{[\s\S]*?Popouts\.currentName\s*!==\s*""/);
});

test("tray menu waits for asynchronous children before empty-menu close", () => {
    const tray = read("quickshell/modules/popouts/TrayMenuPopout.qml");
    assert.match(tray, /id:\s*emptyCheckTimer/);
    assert.match(tray, /scheduleEmptyCheck/);
    assert.ok(!tray.includes("Qt.callLater(root.closeIfEmpty)"));
});

test("tray menu keeps its content displayed during the closing animation", () => {
    const tray = read("quickshell/modules/popouts/TrayMenuPopout.qml");
    assert.match(tray, /property var heldItem: null/);
    assert.match(tray, /readonly property var trayItem: root\.heldItem/);
});

test("popout host grows from the bar/anchor with clamped edges fixed", () => {
    const host = read("quickshell/modules/popouts/PopoutHost.qml");
    const frame = read("quickshell/modules/popouts/PopoutFrame.qml");
    assert.match(host, /readonly property var animGeom:/);
    assert.match(host, /snap:\s*screenTokens\.radii\.flare \* 4/);
    assert.match(host, /const w = Math\.min\(g\.width \* p, root\.cutR - root\.cutL\)/);
    assert.match(host, /y = root\.cutB - h/);
    assert.match(frame, /scale: root\.presence/);
});

test("popout frame merges into every touched frame edge with mirrored flares", () => {
    const frame = read("quickshell/modules/popouts/PopoutFrame.qml");
    assert.match(frame, /touchLeft:/);
    assert.match(frame, /touchRight:/);
    assert.match(frame, /touchTop:/);
    assert.match(frame, /touchBottom:/);
    assert.match(frame, /k\.tv === k\.th/);
    assert.match(frame, /corner: "bottomLeft", x: k\.cx - 1, y: k\.cy - R \+ 1/);
    assert.match(frame, /corner: "bottomRight", x: k\.cx - R \+ 1, y: k\.cy - R \+ 1/);
    assert.ok(!frame.includes("cutoutX - R + 1"));
});
