import test from "node:test";
import assert from "node:assert";
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../..");
const read = rel => fs.readFileSync(path.join(root, rel), "utf8");

test("WallpaperPlayback is a persistent singleton with playing defaulting to true", () => {
    const src = read("quickshell/services/WallpaperPlayback.qml");
    assert.match(src, /^pragma\s+Singleton\b/m);
    assert.match(src, /PersistentProperties\s*\{/);
    assert.match(src, /reloadableId:\s*"background"/);
    assert.match(src, /property\s+alias\s+playing:\s*props\.playing\b/);
    assert.match(src, /property\s+bool\s+playing:\s*true\b/);
});

test("SidebarState is a persistent singleton with an empty expandedNotifs list", () => {
    const src = read("quickshell/services/SidebarState.qml");
    assert.match(src, /^pragma\s+Singleton\b/m);
    assert.match(src, /PersistentProperties\s*\{/);
    assert.match(src, /reloadableId:\s*"sidebar"/);
    assert.match(src, /property\s+alias\s+expandedNotifs:\s*props\.expandedNotifs\b/);
    assert.match(src, /property\s+list<string>\s+expandedNotifs:\s*\[\]\s*$/m);
});

test("WallpaperVideo binds Video and AnimatedImage playback to WallpaperPlayback.playing", () => {
    const src = read("quickshell/modules/WallpaperVideo.qml");
    assert.match(src, /import\s+qs\.services\b/);
    // QtMultimedia's Video (like MediaPlayer) exposes play()/pause() rather
    // than a writable paused property, so playback is synced explicitly.
    assert.match(src, /\bVideo\s*\{[^}]*\bautoPlay:\s*WallpaperPlayback\.playing\b/s);
    assert.match(src, /\bVideo\s*\{[^}]*\bmuted:\s*true\b/s);
    assert.match(src, /if\s*\(\s*WallpaperPlayback\.playing\s*\)\s*video\.play\(\)\s*;\s*else\s*video\.pause\(\)/s);
    assert.match(src, /Connections\s*\{\s*target:\s*WallpaperPlayback\s*function\s+onPlayingChanged\s*\(\s*\)\s*\{\s*root\.syncPlayback\(\)\s*;?\s*\}\s*\}/s);
    assert.match(src, /\bAnimatedImage\s*\{[^}]*\bplaying:\s*root\.isGif\s*&&\s*WallpaperPlayback\.playing\b/s);
});
