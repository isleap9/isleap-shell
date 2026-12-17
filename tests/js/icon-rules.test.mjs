import test from "node:test";
import assert from "node:assert";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { loadQmlLibrary } from "../lib/qml-library.mjs";

const dir = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../../quickshell/services");
const I = loadQmlLibrary(path.join(dir, "IconRules.js"), [
    "matchIconRule", "matchIconRuleList", "bluetoothIcon", "networkIcon",
    "statusNetworkIcon", "batteryIcon", "categoryIcon"
]);

test("icon rules match names and regexes safely", () => {
    assert.equal(I.matchIconRule("firefox", { name: "firefox", icon: "web" }), true);
    assert.equal(I.matchIconRule("firefox-esr", { name: "firefox", icon: "web" }), false);
    assert.equal(I.matchIconRule("Firefox", { regex: "^fire", flags: "i", icon: "web" }), true);
    assert.equal(I.matchIconRule("x", { regex: "[", icon: "web" }), false);
    assert.equal(I.matchIconRule("x", { name: "x" }), false);
    assert.equal(I.matchIconRuleList("firefox", [{ name: "chrome", icon: "web" }, { regex: "fire", icon: "travel_explore" }]), "travel_explore");
    assert.equal(I.matchIconRuleList("x", undefined), "");
});

test("bluetooth, network, battery and category icons", () => {
    assert.equal(I.bluetoothIcon("audio-headset"), "headphones");
    assert.equal(I.bluetoothIcon("audio-card"), "speaker");
    assert.equal(I.bluetoothIcon("phone"), "smartphone");
    assert.equal(I.bluetoothIcon("input-mouse"), "mouse");
    assert.equal(I.bluetoothIcon("input-keyboard"), "keyboard");
    assert.equal(I.bluetoothIcon("unknown"), "bluetooth");
    assert.equal(I.networkIcon(0, false), "signal_wifi_0_bar");
    assert.equal(I.networkIcon(100, false), "network_wifi");
    assert.equal(I.networkIcon(45, true), "network_wifi_2_bar_locked");
    assert.equal(I.networkIcon(0, true), "signal_wifi_0_bar");
    assert.equal(I.networkIcon(-5, false), "signal_wifi_0_bar");
    assert.equal(I.batteryIcon(1, false), "battery_full");
    assert.equal(I.batteryIcon(1, true), "battery_charging_full");
    assert.equal(I.batteryIcon(0.5, false), "battery_3_bar");
    assert.equal(I.batteryIcon(0.5, true), "battery_charging_60");
    assert.equal(I.batteryIcon(0.2, false), "battery_1_bar");
    assert.equal(I.batteryIcon(0.2, true), "battery_charging_30");
    assert.equal(I.batteryIcon(0.7, true), "battery_charging_60");
    assert.equal(I.statusNetworkIcon(true, { signal: 80 }), "cable");
    assert.equal(I.statusNetworkIcon(false, { signal: 60 }), "network_wifi_3_bar");
    assert.equal(I.statusNetworkIcon(false, null), "wifi_off");
    assert.equal(I.categoryIcon("firefox", ["WebBrowser"], [], "terminal"), "web");
    assert.equal(I.categoryIcon("org.kde.dolphin", ["FileManager"], [{ regex: "^org\\.kde\\.dolphin", icon: "dolphin" }], "terminal"), "dolphin");
    assert.equal(I.categoryIcon("kitty", [], [], "terminal"), "terminal");
    assert.equal(I.categoryIcon("mystery", undefined, undefined, "desktop_windows"), "desktop_windows");
});
