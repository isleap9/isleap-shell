import test from "node:test";
import assert from "node:assert";
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { loadQmlLibrary } from "../lib/qml-library.mjs";

const dir = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../../quickshell/services");
const T = loadQmlLibrary(path.join(dir, "WallpaperTransition.js"), ["normalize", "getOptions", "visualState"]);
const O = loadQmlLibrary(path.join(dir, "WallpaperOwnership.js"), [
    "mediaKind", "inShellActive", "desiredAwwwOutputs", "pathToUrl"
]);

test("WallpaperTransition exposes canonical options and normalizes aliases", () => {
    assert.deepEqual(T.getOptions().map(o => o.value),
        ["crossfade", "fade", "zoom", "wipe-left", "wipe-right", "wipe-up", "wipe-down"]);
    assert.deepEqual(T.getOptions().map(o => o.label),
        ["Crossfade", "Fade", "Zoom", "Wipe left", "Wipe right", "Wipe up", "Wipe down"]);
    for (const [input, expected] of [
        ["crossfade", "crossfade"], ["Crossfade", "crossfade"],
        ["fade", "fade"], ["FadeColour", "fade"], ["FadeColor", "fade"],
        ["zoom", "zoom"], ["ZoomBlurPull", "zoom"], ["ZoomBlur", "zoom"],
        ["directional", "wipe-left"], ["DirectionalWipe", "wipe-left"], ["Wipe", "wipe-left"],
        ["wipe left", "wipe-left"], ["WipeRight", "wipe-right"],
        ["wipe-right", "wipe-right"], ["wipe_up", "wipe-up"], ["wipe-down", "wipe-down"],
        ["", "crossfade"], ["unknown-shader", "crossfade"], [null, "crossfade"], [42, "crossfade"]
    ])
        assert.equal(T.normalize(input), expected, String(input));
});

test("WallpaperTransition visualState computes cheap transition progress", () => {
    assert.deepEqual(T.visualState("crossfade", 0), {
        transition: "crossfade", progress: 0, currentOpacity: 1, incomingOpacity: 0,
        incomingScale: 1, x: 0, y: 0, width: 1, height: 1
    });
    assert.equal(T.visualState("Crossfade", 0.25).incomingOpacity, 0.25);
    assert.deepEqual(T.visualState("crossfade", -1).progress, 0);
    assert.deepEqual(T.visualState("crossfade", 5).progress, 1);
    assert.deepEqual(T.visualState("unknown", "bad"), {
        transition: "crossfade", progress: 0, currentOpacity: 1, incomingOpacity: 0,
        incomingScale: 1, x: 0, y: 0, width: 1, height: 1
    });

    assert.deepEqual(T.visualState("fade", 0.25), {
        transition: "fade", progress: 0.25, currentOpacity: 0.5, incomingOpacity: 0,
        incomingScale: 1, x: 0, y: 0, width: 1, height: 1
    });
    assert.deepEqual(T.visualState("fade", 0.5), {
        transition: "fade", progress: 0.5, currentOpacity: 0, incomingOpacity: 0,
        incomingScale: 1, x: 0, y: 0, width: 1, height: 1
    });
    assert.deepEqual(T.visualState("fade", 0.75), {
        transition: "fade", progress: 0.75, currentOpacity: 0, incomingOpacity: 0.5,
        incomingScale: 1, x: 0, y: 0, width: 1, height: 1
    });

    const zoom = T.visualState("ZoomBlurPull", 0.5);
    assert.equal(zoom.transition, "zoom");
    assert.equal(zoom.incomingOpacity, 0.5);
    assert.equal(zoom.incomingScale, 1.03);
    assert.equal(T.visualState("zoom", 1).incomingScale, 1);

    const left = T.visualState("wipe-left", 0.25);
    assert.equal(left.x, 0.75);
    assert.equal(left.width, 0.25);
    assert.equal(left.y, 0);
    assert.equal(left.height, 1);
    const right = T.visualState("wipe-right", 0.25);
    assert.equal(right.x, 0);
    assert.equal(right.width, 0.25);
    const up = T.visualState("wipe-up", 0.25);
    assert.equal(up.y, 0.75);
    assert.equal(up.height, 0.25);
    assert.equal(up.width, 1);
    const down = T.visualState("wipe-down", 0.25);
    assert.equal(down.y, 0);
    assert.equal(down.height, 0.25);
});

test("WallpaperOwnership classifies media, gates and fallback outputs", () => {
    assert.equal(O.mediaKind(""), "");
    assert.equal(O.mediaKind("   "), "");
    assert.equal(O.mediaKind("/walls/a.png"), "image");
    assert.equal(O.mediaKind("/walls/a.JPG"), "image");
    assert.equal(O.mediaKind("/walls/a.webp"), "image");
    assert.equal(O.mediaKind("/walls/a.gif"), "gif");
    assert.equal(O.mediaKind("/walls/a.GIF"), "gif");
    for (const video of ["/w/a.mp4", "/w/a.mkv", "/w/a.webm", "/w/a.mov", "/w/a.avi"])
        assert.equal(O.mediaKind(video), "video", video);

    assert.equal(O.inShellActive({ enabled: true, wallpaperEnabled: true }), true);
    assert.equal(O.inShellActive({ enabled: false, wallpaperEnabled: true }), false);
    assert.equal(O.inShellActive({ enabled: true, wallpaperEnabled: false }), false);
    assert.equal(O.inShellActive(null), false);
    assert.equal(O.inShellActive({}), false);

    const entries = [
        { name: "DP-1", inShell: true },
        { name: "HDMI-A-1", inShell: false },
        { name: "DP-2", inShell: false },
        { name: "", inShell: false },
        { name: "DP-2", inShell: false }
    ];
    assert.deepEqual(O.desiredAwwwOutputs(entries, "/walls/a.png"), ["HDMI-A-1", "DP-2"]);
    assert.deepEqual(O.desiredAwwwOutputs(entries, "/walls/a.gif"), []);
    assert.deepEqual(O.desiredAwwwOutputs(entries, "/walls/a.mp4"), []);
    assert.deepEqual(O.desiredAwwwOutputs(entries, ""), []);
    assert.deepEqual(O.desiredAwwwOutputs(null, "/walls/a.png"), []);
    assert.deepEqual(O.desiredAwwwOutputs([{ name: "DP-1", inShell: true }], "/walls/a.png"), []);
    assert.equal(O.pathToUrl(""), "");
    assert.equal(O.pathToUrl("/tmp/a.png"), "file:///tmp/a.png");
    assert.equal(O.pathToUrl("/tmp/a #1?.png"), "file:///tmp/a%20%231%3F.png");
    assert.equal(O.pathToUrl("/tmp/é 100%.png"), "file:///tmp/%C3%A9%20100%25.png");
});

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../..");
const read = rel => fs.readFileSync(path.join(root, rel), "utf8");

test("in-shell wallpaper engine files and wiring follow screen-scope and transition rules", () => {
    const slot = read("quickshell/modules/background/WallpaperSlot.qml");
    const canvas = read("quickshell/modules/background/WallpaperCanvas.qml");
    const win = read("quickshell/modules/background/WallpaperWindow.qml");
    const shell = read("quickshell/shell.qml");
    const legacy = read("quickshell/modules/WallpaperVideo.qml");

    for (const needle of ["Image", "Video", "AnimatedImage", "MediaPlayer.Infinite", "PreserveAspectCrop",
        "property string source", "property string kind", "property bool playing", "readonly property bool ready",
        "readonly property bool failed", "function syncPlayback"])
        assert.ok(slot.includes(needle), `Slot missing ${needle}`);

    for (const needle of ["WallpaperSlot", "WallpaperTransition.normalize", "Appearance.anim.large",
        "emphasizedCurve", "property string source", "property string kind", "property bool playing",
        "property string transition", "readonly property bool transitioning", "clip: true"])
        assert.ok(canvas.includes(needle), `Canvas missing ${needle}`);
    assert.ok(!canvas.includes("ShaderEffect"));

    assert.ok(win.startsWith("pragma ComponentBehavior: Bound"), "Window missing pragma ComponentBehavior: Bound");
    for (const needle of ["Config.forScreen", "WallpaperOwnership.inShellActive", "WallpaperOwnership.mediaKind",
        "Wallpaper.wallpaper", "Wallpaper.sourceUrl", "WallpaperPlayback.playing", "WlrLayer.Background",
        "ExclusionMode.Ignore", "Region {}", "WallpaperCanvas", "visible: root.inShellActive",
        "screenCfg.background.wallpaperTransition"])
        assert.ok(win.includes(needle), `Window missing ${needle}`);
    assert.match(shell, /WallpaperWindow\s*\{/);

    for (const needle of ["Config.forScreen", "screenCfg.background.enabled", "screenCfg.background.wallpaperEnabled",
        "readonly property bool legacyActive", "visible: root.legacyActive",
        "source: root.isVideo && root.legacyActive", "source: root.isGif && root.legacyActive"])
        assert.ok(legacy.includes(needle), `Legacy video gate missing ${needle}`);
});

test("Wallpaper service resolves per-screen fallback outputs and delegates awww ownership", () => {
    const wp = read("quickshell/services/Wallpaper.qml");
    const legacy = read("quickshell/modules/WallpaperVideo.qml");
    const awww = read("quickshell/services/WallpaperAwww.qml");
    for (const needle of ["WallpaperOwnership.js", "WallpaperOwnership.pathToUrl", "Config.forScreen",
        "screenEntries", "desiredAwwwOutputs", "fallbackOutputs", "WallpaperAwww", "awww.requestSync()"])
        assert.ok(wp.includes(needle), `Wallpaper.qml missing ${needle}`);
    assert.ok(legacy.includes("Wallpaper.sourceUrl"), "Legacy video should use encoded Wallpaper.sourceUrl");
    for (const needle of ["awww", "query", "kill", "img", "--outputs", "execDetached([\"awww-daemon\"])",
        "requestSync", "property string path", "property var outputs"])
        assert.ok(awww.includes(needle), `WallpaperAwww.qml missing ${needle}`);
});

test("Wallpaper settings and docs expose in-shell rendering and transitions", () => {
    const page = read("quickshell/modules/settings/pages/WallpaperPage.qml");
    for (const needle of ["qs.modules.settings", "WallpaperTransition.js", "SettingRow", "SettingDropdown",
        "M3Switch", "Config.background.wallpaperEnabled", "Config.background.wallpaperTransition",
        "WallpaperTransition.normalize", "WallpaperTransition.options",
        "Defaults.background.wallpaperEnabled", "Defaults.background.wallpaperTransition",
        "In-shell wallpaper", "Transition", "fall back"])
        assert.ok(page.includes(needle), `WallpaperPage missing ${needle}`);
    assert.ok(!page.includes("Set with awww"));

    const search = read("quickshell/modules/settings/SettingsSearch.js");
    for (const needle of ["In-shell wallpaper", "Wallpaper transition", "wipe-left", "crossfade"])
        assert.ok(search.includes(needle), `SettingsSearch missing ${needle}`);

    const pages = read("quickshell/modules/settings/SettingsPages.js");
    for (const needle of ["transition", "in-shell", "crossfade", "fade", "zoom", "wipe"])
        assert.ok(pages.toLowerCase().includes(needle), `SettingsPages missing ${needle}`);

    const readme = read("README.md");
    for (const needle of ["in-shell", "background.wallpaperEnabled", "background.wallpaperTransition",
        "crossfade", "fade", "zoom", "wipe-left", "wipe-right", "wipe-up", "wipe-down",
        "awww-daemon", "--outputs", "WallpaperVideo", "ShaderEffect"])
        assert.ok(readme.includes(needle), `README missing ${needle}`);
    assert.ok(!readme.includes("not wired in this slice"));
});
