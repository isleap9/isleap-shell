import test from "node:test";
import assert from "node:assert";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { loadQmlLibrary } from "../lib/qml-library.mjs";

const dir = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../../quickshell/services");
const H = loadQmlLibrary(path.join(dir, "PopoutHelpers.js"), [
    "isValidPopoutName", "statusPopoutName", "activeWindowPopoutMode", "filterTrayEntries",
    "resolveTrayIcon", "editPassword", "canConnectPassword", "formatDuration",
    "sortNetworksForPopout", "sortBluetoothDevices", "shouldCloseOnLeave", "fallbackAnchor",
    "popoutWidth", "hasMenuEntries"
]);

test("popout names and status gating", () => {
    assert.equal(H.isValidPopoutName("network"), true);
    assert.equal(H.isValidPopoutName("traymenu"), true);
    assert.equal(H.isValidPopoutName("winfo"), false);
    const cfg = { bar: { popouts: { statusIcons: true, activeWindow: true, tray: true }, activeWindow: { showOnHover: false } } };
    assert.equal(H.statusPopoutName("lockStatus", cfg), "lockstatus");
    assert.equal(H.statusPopoutName("kbLayout", cfg), "kblayout");
    assert.equal(H.statusPopoutName("microphone", cfg), "audio");
    assert.equal(H.statusPopoutName("audio", cfg), "audio");
    assert.equal(H.statusPopoutName("network", cfg), "network");
    assert.equal(H.statusPopoutName("bluetooth", cfg), "bluetooth");
    assert.equal(H.statusPopoutName("battery", cfg), "battery");
    assert.equal(H.statusPopoutName("unknown", cfg), "");
    assert.equal(H.statusPopoutName("network", { bar: { popouts: { statusIcons: false } } }), "");
    assert.equal(H.activeWindowPopoutMode(cfg), "click");
    cfg.bar.activeWindow.showOnHover = true;
    assert.equal(H.activeWindowPopoutMode(cfg), "hover");
    cfg.bar.popouts.activeWindow = false;
    assert.equal(H.activeWindowPopoutMode(cfg), "off");
});

test("tray filtering and icon descriptors", () => {
    const entries = [
        { id: "a", passive: false, hasMenu: true },
        { id: "b", passive: true, hasMenu: true },
        { id: "c", passive: false, hasMenu: false },
        { id: "d", passive: false, hasMenu: true }
    ];
    assert.deepEqual(H.filterTrayEntries(entries, ["d"]).map(e => e.id), ["a", "c"]);
    assert.deepEqual(Array.from(H.filterTrayEntries([], ["x"])), []);
    assert.deepEqual(H.resolveTrayIcon("spot", "x", [{ id: "spot", image: "/tmp/s.png" }]), { source: "image", value: "/tmp/s.png" });
    assert.deepEqual(H.resolveTrayIcon("spot", "x", [{ id: "spot", icon: "spotify" }]), { source: "icon", value: "spotify" });
    assert.deepEqual(H.resolveTrayIcon("x", "/usr/share/icons/hicolor/32x32/apps/spotify.png?path=/usr/share/icons/hicolor/32x32/apps", []),
        { source: "themed", themed: "spotify.png", fallback: "/usr/share/icons/hicolor/32x32/apps/spotify.png" });
    assert.deepEqual(H.resolveTrayIcon("x", "discord", []), { source: "icon", value: "discord" });
    assert.deepEqual(H.resolveTrayIcon("x", "image://icon/spotify", []), { source: "raw", value: "image://icon/spotify" });
    assert.deepEqual(H.resolveTrayIcon("x", "/usr/share/icons/app.png", []), { source: "raw", value: "/usr/share/icons/app.png" });
    assert.deepEqual(H.resolveTrayIcon("x", "file:///tmp/jar.png", []), { source: "raw", value: "file:///tmp/jar.png" });
    assert.deepEqual(H.resolveTrayIcon("x", "spot", [{ id: "x", icon: "image://icon/custom" }]), { source: "raw", value: "image://icon/custom" });
});

test("empty menu guard understands Qt object models", () => {
    assert.equal(H.hasMenuEntries(null), false);
    assert.equal(H.hasMenuEntries(undefined), false);
    assert.equal(H.hasMenuEntries({ values: [] }), false);
    assert.equal(H.hasMenuEntries({ values: [{ isSeparator: true }] }), false);
    assert.equal(H.hasMenuEntries({ values: [{ text: "Open" }] }), true);
    assert.equal(H.hasMenuEntries([{ text: "Open" }]), true);
    assert.equal(H.hasMenuEntries([]), false);
});

test("password reducer, duration and list sorting", () => {
    assert.equal(H.editPassword("", { type: "append", text: "a" }), "a");
    assert.equal(H.editPassword("a", { type: "append", text: "b" }), "ab");
    assert.equal(H.editPassword("ab", { type: "backspace" }), "a");
    assert.equal(H.editPassword("ab", { type: "backspace", ctrl: true }), "");
    assert.equal(H.editPassword("", { type: "backspace" }), "");
    assert.equal(H.editPassword("abc", { type: "clear" }), "");
    assert.equal(H.canConnectPassword("", false), false);
    assert.equal(H.canConnectPassword("x", false), true);
    assert.equal(H.canConnectPassword("x", true), false);
    assert.equal(H.formatDuration(0), "");
    assert.equal(H.formatDuration(59), "");
    assert.equal(H.formatDuration(60), "1 min");
    assert.equal(H.formatDuration(180), "3 mins");
    assert.equal(H.formatDuration(3600), "1 hour");
    assert.equal(H.formatDuration(3660), "1 hour, 1 min");
    assert.equal(H.formatDuration(86400), "1 day");
    assert.equal(H.formatDuration(90061), "1 day, 1 hour, 1 min");
    assert.equal(H.formatDuration(172800), "2 days");
    const nets = [{ ssid: "b", active: false, signal: 80 }, { ssid: "c", active: true, signal: 20 }, { ssid: "a", active: false, signal: 50 }];
    assert.deepEqual(H.sortNetworksForPopout(nets).map(n => n.ssid), ["c", "b", "a"]);
    assert.equal(nets[0].ssid, "b");
    assert.deepEqual(H.sortNetworksForPopout([]), []);
});

test("popout widths match the Caelestia content widths", () => {
    assert.equal(H.popoutWidth("activewindow"), 400);
    assert.equal(H.popoutWidth("audio"), 320);
    assert.equal(H.popoutWidth("network"), 320);
    assert.equal(H.popoutWidth("wirelesspassword"), 400);
    assert.equal(H.popoutWidth("bluetooth"), 300);
    assert.equal(H.popoutWidth("battery"), 250);
    assert.equal(H.popoutWidth("kblayout"), 320);
    assert.equal(H.popoutWidth("lockstatus"), 220);
    assert.equal(H.popoutWidth("traymenu"), 300);
    assert.equal(H.popoutWidth("unknown"), 0);
});

test("bluetooth sort, close policy and fallback anchors", () => {
    const devs = [
        { name: "Zed", deviceName: "Zed", address: "z", connected: true, paired: true },
        { name: "Beta", deviceName: "Beta", address: "b", connected: false, paired: false },
        { name: "Alpha", deviceName: "Alpha", address: "a", connected: false, paired: true },
        { name: "", deviceName: "", address: "m", connected: false, paired: false },
        { name: "Nameless", deviceName: "", address: "n", connected: false, paired: false }
    ];
    assert.deepEqual(H.sortBluetoothDevices(devs).map(d => d.name), ["Zed", "Alpha", "Beta", "", "Nameless"]);
    assert.deepEqual(H.sortBluetoothDevices([null, undefined]), []);
    assert.equal(H.shouldCloseOnLeave({ pinned: false, keyboardActive: false, detached: false, trayDepth: 0 }), true);
    assert.equal(H.shouldCloseOnLeave({ pinned: true, keyboardActive: false, detached: false, trayDepth: 0 }), false);
    assert.equal(H.shouldCloseOnLeave({ pinned: false, keyboardActive: true, detached: false, trayDepth: 0 }), false);
    assert.equal(H.shouldCloseOnLeave({ pinned: false, keyboardActive: false, detached: true, trayDepth: 0 }), false);
    assert.equal(H.shouldCloseOnLeave({ pinned: false, keyboardActive: false, detached: false, trayDepth: 2 }), false);
    assert.equal(H.shouldCloseOnLeave({ pinned: false, keyboardActive: false, detached: false, trayDepth: 1 }), true);
    assert.deepEqual(H.fallbackAnchor("left", 1920, 1080), { x: 0, y: 540 });
    assert.deepEqual(H.fallbackAnchor("top", 1920, 1080), { x: 960, y: 0 });
    assert.deepEqual(H.fallbackAnchor("left", 0, 0), { x: 0, y: 0 });
});
