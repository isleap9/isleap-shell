import test from "node:test";
import assert from "node:assert";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { loadQmlLibrary } from "../lib/qml-library.mjs";

const dir = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../../quickshell/services");
const T = loadQmlLibrary(path.join(dir, "WallpaperTransition.js"), ["normalize", "getOptions"]);
const O = loadQmlLibrary(path.join(dir, "WallpaperOwnership.js"), [
    "mediaKind", "inShellActive", "desiredAwwwOutputs"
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
});
