# Caelestia Parity In-Shell Wallpaper Engine & Transitions Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Render static, video and GIF wallpapers in-shell per screen with pure-QML transitions, coordinate the awww fallback, and expose global wallpaper settings/docs.

**Architecture:** Pure `.pragma library` helpers normalize transition names and compute per-screen awww fallback outputs. New background QML components (`WallpaperWindow`, `WallpaperCanvas`, `WallpaperSlot`) provide a double-buffered per-screen `WlrLayer.Background` renderer with cheap property/clip transitions. `Wallpaper.qml` delegates awww lifecycle to a serialized `WallpaperAwww` coordinator so awww never has a surface on an in-shell output; legacy `WallpaperVideo` remains the fallback for animated screens when the gates are off.

**Tech Stack:** QML / Quickshell 0.3.2 / Qt 6.12 (Qt Quick, QtMultimedia, Wayland layer-shell), pure `.pragma library` JavaScript, Node `node --test tests/js`, bash smoke scripts, existing `awww` CLI/daemon.

**Spec:** `docs/superpowers/specs/2026-12-17-caelestia-parity-wallpaper-engine-design.md`

## Global Constraints

- Pure QML/JS only: no C++ plugin, compiled QML module, build step, or new packages. Verify every Quickshell 0.3.2 / Qt 6.12 API against installed types.
- Follow `AGENTS.md`: fresh code, one concern per file around ≤300 lines, add new foundation files to `tests/js/file-size.test.mjs`, commit each working step staging only that step's files, never edit/stage `AGENTS.md` or `PROMPTS.md`, never modify the real `~/.config/isleap-shell` or state files during tests.
- `qs -p quickshell` must start and run cleanly with no unexpected WARN/ERROR in any smoke.
- Every screen QML file uses `screenCfg = Config.forScreen(windowScreenName)`; no bare global `Config` reads in `quickshell/modules/background` or other migrated surfaces. Keep existing per-monitor config and token conventions.
- Wallpapers are global (`Config.appearance.wallpaper`); `background.enabled`, `background.wallpaperEnabled` and `background.wallpaperTransition` are per-monitor config keys.
- Settings controls added in this slice edit global `Config.background.*` only; per-monitor editing UI remains for Nexus.
- Canonical transition values: `crossfade`, `fade`, `zoom`, `wipe-left`, `wipe-right`, `wipe-up`, `wipe-down`. Aliases map where defined; unknown/empty values normalize to `crossfade` with no console warnings.
- Transition duration uses global `Appearance.anim.large` (already scaled by `Config.appearance.animScale`) with `Appearance.anim.emphasizedCurve`; effective duration `<= 0` swaps instantly. No `ShaderEffect` wallpaper transition suite; no blur implementation.
- awww ownership: all-in-shell/video/GIF → desired outputs empty, do not start daemon and stop a running daemon with `awww kill`; fallback still images → apply only with `awww img --outputs <comma-separated fallback screen names> <path>`, restarting daemon when the output set changes so stale surfaces cannot overlap in-shell screens. CLI behavior when the shell is not running stays unchanged.
- Legacy `WallpaperVideo.qml` stays visible only for animated wallpapers when the screen is not in-shell active; new engine and legacy window never decode the same wallpaper.

## Review Focus

1. **Unknown/aliased transition values:** `background.wallpaperTransition` may contain camelCase/kebab/empty/unknown strings; normalization must map known aliases and fall back to `crossfade` without warnings, and Settings must display the normalized current option. Pinned by Task 1 Node tests and Task 4 static Settings test.
2. **Mixed/per-screen gate changes and awww stale surfaces:** per-monitor `background.enabled`/`wallpaperEnabled` changes and multiple/duplicate screen names must recompute desired awww outputs live, keep only fallback screens, and never leave an old awww surface on a now-in-shell screen. Pinned by Task 1 Node tests and Task 3 fake-awww runtime smoke.
3. **All-in-shell / video / pre-existing daemon ownership:** a running daemon must be stopped when no fallback outputs need awww; no daemon must be spawned for all-in-shell or video/GIF; legacy video window must hide while in-shell is active. Pinned by Task 2 static tests, Task 1 media-kind tests and Task 3 runtime smoke.
4. **Rapid source changes, failed/missing sources and zero animation scale:** latest wallpaper wins, failed incoming visuals keep the current wallpaper without warnings, and `animScale = 0`/zero duration swaps immediately. Pinned by Task 2 static canvas tests and Task 3 runtime smoke switching wallpapers/missing paths/transitions.
5. **Screen-scope and fallback regressions:** new background/service files resolve per-screen config, remain within the ~300-line guard, and existing static/CLI/legacy behavior remains intact. Pinned by Task 1 file-size updates, Task 2 screen-scope/static tests, Task 3 Node/qml/per-screen smoke and Task 4 full suite.

---

### Task 1: Pure transition and ownership helpers

**Files:**
- Create: `quickshell/services/WallpaperTransition.js`
- Create: `quickshell/services/WallpaperOwnership.js`
- Create/Modify: `tests/js/wallpaper-engine.test.mjs`
- Modify: `tests/js/file-size.test.mjs`

**Interfaces:**
- Consumes: none (pure JS).
- Produces:
  - `WallpaperTransition.js`: `var options` = ordered `[{ value, label }]` for the seven canonical transitions with labels `Crossfade`, `Fade`, `Zoom`, `Wipe left`, `Wipe right`, `Wipe up`, `Wipe down`; `function normalize(value): string`; `function getOptions(): array`.
  - `WallpaperOwnership.js`: `function mediaKind(path): "image" | "video" | "gif" | ""`; `function inShellActive(background): bool`; `function desiredAwwwOutputs(entries, wallpaper): string[]`, where `entries` is an array of `{ name: string, inShell: bool }`.

- [ ] **Step 1: Write the failing Node tests**

Create `tests/js/wallpaper-engine.test.mjs`:

```js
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
```

Update `tests/js/file-size.test.mjs` to add `"quickshell/services/WallpaperTransition.js"` and `"quickshell/services/WallpaperOwnership.js"` to the foundation `files` array.

- [ ] **Step 2: Run tests to verify they fail**

Run: `node --test tests/js/wallpaper-engine.test.mjs tests/js/file-size.test.mjs`
Expected: FAIL because the helper files/functions are missing (or file-size reports missing files).

- [ ] **Step 3: Implement the helpers**

`WallpaperTransition.js` (`.pragma library`):

```js
var options = [
    { value: "crossfade", label: "Crossfade" },
    { value: "fade", label: "Fade" },
    { value: "zoom", label: "Zoom" },
    { value: "wipe-left", label: "Wipe left" },
    { value: "wipe-right", label: "Wipe right" },
    { value: "wipe-up", label: "Wipe up" },
    { value: "wipe-down", label: "Wipe down" }
];
function getOptions() { return options; }
function normalize(value) { /* lowercase; strip non-[a-z0-9]; alias switch; default "crossfade" */ }
```

Alias keys after stripping non-alphanumerics: `fade`/`fadecolour`/`fadecolor` → `fade`; `zoom`/`zoomblurpull`/`zoomblur` → `zoom`; `wipe`/`direction`/`directional`/`directionalwipe`/`wipeleft` → `wipe-left`; `wiperight` → `wipe-right`; `wipeup` → `wipe-up`; `wipedown` → `wipe-down`; `crossfade` → `crossfade`; everything else → `crossfade`.

`WallpaperOwnership.js` (`.pragma library`):
- `mediaKind(path)` trims/converts to string; empty whitespace → `""`; `/\.(mp4|mkv|webm|mov|avi)$/i` → `"video"`; `/\.gif$/i` → `"gif"`; otherwise `"image"`.
- `inShellActive(background)` returns `!!(background && background.enabled && background.wallpaperEnabled)`.
- `desiredAwwwOutputs(entries, wallpaper)` returns `[]` unless `mediaKind(wallpaper) === "image"`; otherwise iterates entries in order, skipping falsy/empty names and `inShell === true`, de-duplicating names with a result-index check.

- [ ] **Step 4: Run tests to verify they pass**

Run: `node --test tests/js/wallpaper-engine.test.mjs tests/js/file-size.test.mjs`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add quickshell/services/WallpaperTransition.js quickshell/services/WallpaperOwnership.js tests/js/wallpaper-engine.test.mjs tests/js/file-size.test.mjs
git commit -m "Add pure wallpaper transition and ownership helpers"
```

---

### Task 2: In-shell wallpaper window, slot and canvas

**Files:**
- Create: `quickshell/modules/background/WallpaperSlot.qml`
- Create: `quickshell/modules/background/WallpaperCanvas.qml`
- Create: `quickshell/modules/background/WallpaperWindow.qml`
- Modify: `quickshell/shell.qml`
- Modify: `quickshell/modules/WallpaperVideo.qml`
- Modify: `tests/js/wallpaper-engine.test.mjs`

**Interfaces:**
- Consumes: `WallpaperTransition.normalize`/`options`, `WallpaperOwnership.mediaKind`/`inShellActive` from Task 1; existing `Config.forScreen`, `Wallpaper.wallpaper`/`Wallpaper.sourceUrl`, `WallpaperPlayback.playing`, `Appearance.anim.large`/`emphasizedCurve`.
- Produces:
  - `WallpaperSlot.qml` (`Item`): `property string source: ""`, `property string kind: "image"`, `property bool playing: true`, `readonly property bool ready: bool`, `readonly property bool failed: bool`, `function syncPlayback(): void`.
  - `WallpaperCanvas.qml` (`Item`): `property string source: ""`, `property string kind: ""`, `property bool playing: true`, `property string transition: "crossfade"`, `readonly property string normalizedTransition: string`, `readonly property bool transitioning: bool`; double-buffered `WallpaperSlot` visuals and the transitions described in the spec.
  - `WallpaperWindow.qml` (`PanelWindow`): `required property ShellScreen modelData`, `readonly property string windowScreenName: string`, `readonly property var screenCfg: var`, `readonly property bool inShellActive: bool`, `readonly property string wallpaper: string`, `readonly property string sourceUrl: string`, `readonly property string mediaKind: string`.
  - `WallpaperVideo.qml` gains `screenCfg: Config.forScreen(root.modelData ? root.modelData.name : "")` and `visible: root.animated && !(screenCfg.background.enabled && screenCfg.background.wallpaperEnabled)`.
  - `shell.qml` adds `Variants { model: Quickshell.screens; WallpaperWindow {} }`.

- [ ] **Step 1: Add failing static tests**

Append to `tests/js/wallpaper-engine.test.mjs`:

```js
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

    for (const needle of ["Config.forScreen", "WallpaperOwnership.inShellActive", "WallpaperOwnership.mediaKind",
        "Wallpaper.wallpaper", "Wallpaper.sourceUrl", "WallpaperPlayback.playing", "WlrLayer.Background",
        "ExclusionMode.Ignore", "Region {}", "WallpaperCanvas", "visible: root.inShellActive",
        "screenCfg.background.wallpaperTransition"])
        assert.ok(win.includes(needle), `Window missing ${needle}`);
    assert.match(shell, /WallpaperWindow\s*\{/);

    for (const needle of ["Config.forScreen", "screenCfg.background.enabled", "screenCfg.background.wallpaperEnabled",
        "visible: root.animated && !"])
        assert.ok(legacy.includes(needle), `Legacy video gate missing ${needle}`);
});
```

Add `import fs from "node:fs";` to the imports at the top of `tests/js/wallpaper-engine.test.mjs` (it already has `path` and `fileURLToPath`).

- [ ] **Step 2: Run tests to verify they fail**

Run: `node --test tests/js/wallpaper-engine.test.mjs`
Expected: FAIL because the new QML files and wiring are missing.

- [ ] **Step 3: Implement `WallpaperSlot.qml`**

Root `Item`. Add:
- `Image { id: image; anchors.fill: parent; visible: root.kind === "image" && root.source.length > 0; source: root.kind === "image" ? root.source : ""; fillMode: Image.PreserveAspectCrop; asynchronous: true; cache: false; smooth: true }`
- `Video { id: video; anchors.fill: parent; visible: root.kind === "video" && root.source.length > 0; source: root.kind === "video" ? root.source : ""; loops: MediaPlayer.Infinite; muted: true; autoPlay: root.kind === "video" && root.playing && root.source.length > 0; fillMode: VideoOutput.PreserveAspectCrop }`
- `AnimatedImage { id: gif; anchors.fill: parent; visible: root.kind === "gif" && root.source.length > 0; source: root.kind === "gif" ? root.source : ""; fillMode: Image.PreserveAspectCrop; cache: false; playing: root.kind === "gif" && root.playing && root.source.length > 0 }`

`syncPlayback()`: if kind is video and source non-empty, call `video.play()` when `playing`, else `video.pause()`; call it from `Component.onCompleted` and `onPlayingChanged`. `ready`: image/gif use `Image.Ready` status for the active kind; video uses `source.length > 0 && video.error === MediaPlayer.NoError && (video.hasVideo || video.playbackState !== MediaPlayer.StoppedState || !root.playing)`. `failed`: active kind is image with `image.status === Image.Error`, gif with `gif.status === Image.Error`, or video with `source.length > 0 && video.error !== MediaPlayer.NoError`.

- [ ] **Step 4: Implement `WallpaperCanvas.qml`**

Use relative imports `import "../../services/WallpaperOwnership.js" as WallpaperOwnership` and `import "../../services/WallpaperTransition.js" as WallpaperTransition`, plus `qs.config`, `qs.services`, `qs.components` as needed. Imports include `Appearance`.

Behavior:
- `transition` input normalized via `WallpaperTransition.normalize(root.transition)` in `normalizedTransition`.
- Two reveal containers `slotAReveal`/`slotBReveal`, each clipped (`clip: true`) and sized to root; each contains a `WallpaperSlot` whose geometry is fixed at root's full `width`/`height` while the reveal container changes (`x`/`width` or `y`/`height`). Track current/incoming slot roles and `currentSource`/`currentKind`.
- On `source` change:
  - Empty source: stop/clear both slots and hide; no animation.
  - No current source: load into the current slot, make visible without transition when ready (or show when ready); no transition on startup.
  - Existing current source: load incoming into the other slot, keep outgoing visible/playing. When incoming becomes `ready`, run the normalized transition; if incoming `failed`, clear it and keep current. If `source` changes mid-transition, commit the incoming visual immediately as current (stop/hide/clear old outgoing), then start a transition from it to the new latest source.
- Duration: `Appearance.anim.large`; easing `Easing.BezierSpline` with `Appearance.anim.emphasizedCurve`; if duration `<= 0` perform the swap immediately. Use `NumberAnimation`/`SequentialAnimation`/`ParallelAnimation` or equivalent scripted animations; update `progress`/`transitioning` and clean up bindings on completion.
- Recipes:
  - `crossfade`: incoming opacity `0 → 1` over outgoing.
  - `fade`: outgoing opacity `1 → 0` then incoming opacity `0 → 1` (two halves of duration) over the black canvas background.
  - `zoom`: incoming opacity `0 → 1` and scale `1.06 → 1` around center over outgoing.
  - `wipe-left`: incoming reveal container starts at right edge with width `0`, grows to root width moving left over outgoing (`x: root.width - width`). `wipe-right`: grows rightward from left edge (`x: 0`). `wipe-up`: grows upward from bottom edge (`y: root.height - height`). `wipe-down`: grows downward from top edge (`y: 0`).
- After completion: commit incoming as current, hide/clear outgoing's `source` to `""`, stop any video, reset incoming opacity/scale to `1`, reset reveal container full size, set `transitioning: false` and `progress: 1`. Both slots forward `playing` from the canvas; new video/GIF waits for incoming `ready`/`failed` with the same rules.

- [ ] **Step 5: Implement `WallpaperWindow.qml` and wire `shell.qml`/legacy gate**

`WallpaperWindow.qml`:
```qml
import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.config
import qs.services
import "../../services/WallpaperOwnership.js" as WallpaperOwnership
```
- `required property ShellScreen modelData`.
- `readonly property string windowScreenName: root.modelData ? String(root.modelData.name ?? "") : ""`
- `readonly property var screenCfg: Config.forScreen(windowScreenName)`
- `readonly property bool inShellActive: WallpaperOwnership.inShellActive(screenCfg.background)`
- `readonly property string wallpaper: Wallpaper.wallpaper || ""`
- `readonly property string sourceUrl: root.wallpaper.length > 0 ? Wallpaper.sourceUrl : ""`
- `readonly property string mediaKind: WallpaperOwnership.mediaKind(root.wallpaper)`
- `PanelWindow` root with `screen: modelData`, `color: "black"`, all edges anchored, `exclusionMode: ExclusionMode.Ignore`, `WlrLayershell.layer: WlrLayer.Background`, `WlrLayershell.namespace: "isleap-wallpaper"`, `mask: Region {}`, `visible: root.inShellActive && root.wallpaper.length > 0`.
- `Loader { anchors.fill: parent; active: root.visible; sourceComponent: canvasComp }`
- `Component { id: canvasComp; WallpaperCanvas { anchors.fill: parent; source: root.sourceUrl; kind: root.mediaKind; playing: WallpaperPlayback.playing; transition: root.screenCfg.background.wallpaperTransition } }`

Add `Variants { model: Quickshell.screens; WallpaperWindow {} }` in `quickshell/shell.qml` alongside the existing background/video variants.

In `quickshell/modules/WallpaperVideo.qml`, add `readonly property var screenCfg: Config.forScreen(root.modelData ? root.modelData.name : "")` and change `visible: root.animated` to `visible: root.animated && !(screenCfg.background.enabled && screenCfg.background.wallpaperEnabled)`.

- [ ] **Step 6: Run tests and shell smoke**

Run: `node --test tests/js/wallpaper-engine.test.mjs tests/js/screen-scope.test.mjs tests/js/file-size.test.mjs`
Run: `tests/qml-smoke.sh`
Expected: all PASS/clean (no unexpected WARN/ERROR).

- [ ] **Step 7: Commit**

```bash
git add quickshell/modules/background/WallpaperSlot.qml quickshell/modules/background/WallpaperCanvas.qml quickshell/modules/background/WallpaperWindow.qml quickshell/shell.qml quickshell/modules/WallpaperVideo.qml tests/js/wallpaper-engine.test.mjs
git commit -m "Add per-screen in-shell wallpaper engine and transitions"
```

---

### Task 3: Shell-coordinated awww ownership and runtime smoke

**Files:**
- Create: `quickshell/services/WallpaperAwww.qml`
- Create: `tests/wallpaper-smoke.sh` (executable)
- Modify: `quickshell/services/Wallpaper.qml`
- Modify: `tests/js/wallpaper-engine.test.mjs`
- Modify: `tests/js/file-size.test.mjs`

**Interfaces:**
- Consumes: `WallpaperOwnership.desiredAwwwOutputs`/`mediaKind` from Task 1; `WallpaperTransition` from Task 1; Task 2 engine/legacy gating; `Quickshell.screens`, `Quickshell.execDetached`.
- Produces:
  - `WallpaperAwww.qml` (`Scope`): `property string path: ""`, `property var outputs: []`, `function requestSync(): void`. Serialized desired-state reconciliation over `awww query`/`awww kill`/`awww-daemon`/`awww img --outputs`; properties changes and `requestSync()` coalesce to the latest desired state.
  - `Wallpaper.qml`: keeps existing public properties/methods/IPC/CLI contract, adds `readonly property var screenEntries` and `readonly property var fallbackOutputs`, owns a `WallpaperAwww` child bound to `path: root.wallpaper`, `outputs: root.fallbackOutputs`, and calls `requestSync()` from `ensureStarted()`.
  - `tests/wallpaper-smoke.sh`: isolated HOME/XDG runtime smoke with logging fake `awww`/`awww-daemon` shims and generated still/GIF fixtures.

- [ ] **Step 1: Write the failing runtime smoke and static tests**

Append static assertions to `tests/js/wallpaper-engine.test.mjs`:

```js
test("Wallpaper service resolves per-screen fallback outputs and delegates awww ownership", () => {
    const wp = read("quickshell/services/Wallpaper.qml");
    const awww = read("quickshell/services/WallpaperAwww.qml");
    for (const needle of ["WallpaperOwnership.js", "Config.forScreen", "screenEntries",
        "desiredAwwwOutputs", "fallbackOutputs", "WallpaperAwww", "awww.requestSync()"])
        assert.ok(wp.includes(needle), `Wallpaper.qml missing ${needle}`);
    for (const needle of ["awww", "query", "kill", "img", "--outputs", "execDetached([\"awww-daemon\"])",
        "requestSync", "property string path", "property var outputs"])
        assert.ok(awww.includes(needle), `WallpaperAwww.qml missing ${needle}`);
});
```

Update `tests/js/file-size.test.mjs` foundation `files` to add `"quickshell/services/Wallpaper.qml"` and `"quickshell/services/WallpaperAwww.qml"`.

Create `tests/wallpaper-smoke.sh` with this exact test flow (isolated temp HOME/XDG, symlink `$HOME/Documents/GitHub/isleap-shell` to repo, precreate `$HOME/.local/state/isleap-shell/launcher.json` = `{}`):
- Generate two valid tiny PNG files and one valid tiny GIF under `$HOME/Pictures/Wallpapers/` (e.g. Python base64/struct; use names/paths `$WALL_A`, `$WALL_B`, `$TINY_GIF`).
- Precreate `monitors/<name>/config.json` = `{}` for every Hyprland monitor from `hyprctl monitors -j`; export `FOCUSED_MONITOR`.
- Write `config.json` with `general:{}`, `lock:{}`, `utilities:{}`, `background:{"enabled":true,"wallpaperEnabled":true,"wallpaperTransition":"crossfade"}`, `appearance:{"wallpaper":"$WALL_A"}`.
- Create executable fake `awww` and `awww-daemon` in `$TMP/bin`; prepend to `PATH`; export `FAKE_AWWW_LOG` and `FAKE_AWWW_STATE`:
  - `awww query` logs `awww query`, exits 0 iff `$FAKE_AWWW_STATE` exists, else exits 1.
  - `awww kill` logs and removes `$FAKE_AWWW_STATE`; exits 0.
  - `awww img ...` logs exact args and exits 0.
  - `awww-daemon` logs `awww-daemon`, creates `$FAKE_AWWW_STATE`, exits 0.
- Precreate `$FAKE_AWWW_STATE` to simulate a stale daemon.
- Launch `tests/run-shell.sh` with an inner bash script (export all needed paths/env):
  1. Wait until `$FAKE_AWWW_STATE` disappears; assert `grep -q '^awww kill' "$FAKE_AWWW_LOG"` and no `^awww img`/`^awww-daemon` lines yet.
  2. Write overlay `{"background":{"wallpaperEnabled":false}}` to `$HOME/.config/isleap-shell/monitors/$FOCUSED_MONITOR/config.json`; wait until log contains `awww img --outputs $FOCUSED_MONITOR $WALL_A` and `$FAKE_AWWW_STATE` exists; wait until `ipc wallpaper get` returns `$WALL_A`.
  3. Write overlay `{"background":{"wallpaperEnabled":true}}`; wait until `$FAKE_AWWW_STATE` disappears and `grep -c '^awww img' "$FAKE_AWWW_LOG"` is still `1`; no new `img` after returning in-shell.
  4. Write overlay `{"background":{"enabled":false}}`; wait for a second `awww img --outputs $FOCUSED_MONITOR $WALL_A` and state exists; write overlay `{}`; wait state disappears and img count still `2`.
  5. All-in-shell transitions: run `ipc wallpaper set "$WALL_B"`; wait `ipc wallpaper get` equals `$WALL_B`; wait 0.8 s. For each transition value in `fade`, `zoom`, `wipe-left`, `not-a-transition`, update `background.wallpaperTransition` in `config.json` via Python (read/modify/write JSON), alternate `ipc wallpaper set` between `$WALL_A`/`$WALL_B`, wait 0.8 s; assert fake log still has only the two `img` lines and no daemon state.
  6. Switch to `$TINY_GIF` via `ipc wallpaper set`, wait get equals GIF, sleep 0.5; assert no daemon state and img count still `2`; switch back to `$WALL_A`.
  7. Set `appearance.wallpaper` to `$HOME/Pictures/Wallpapers/missing.png` via `ipc wallpaper set`; wait get equals that path, sleep 0.4; switch back to `$WALL_A`; rely on run-shell clean-log check.
  8. Exit inner script.
- After `run-shell.sh` succeeds, assert: every `awww img` log line starts `awww img --outputs $FOCUSED_MONITOR $WALL_A`; `awww-daemon` was logged at least twice; state file absent; config JSON still has `appearance.wallpaper == $WALL_A`; overlay file parses as `{}`; no files touched outside temp (env isolation).
- `chmod +x tests/wallpaper-smoke.sh`. Before implementing the coordinator, run `tests/wallpaper-smoke.sh` and expect FAIL (old `Wallpaper.qml` applies awww unconditionally to all outputs / does not start with kill).

- [ ] **Step 2: Run tests to verify red**

Run: `node --test tests/js/wallpaper-engine.test.mjs` and `tests/wallpaper-smoke.sh`
Expected: FAIL on missing `WallpaperAwww.qml`/static assertions and runtime fake-awww expectations.

- [ ] **Step 3: Implement `WallpaperAwww.qml` reconciliation**

Root `Scope`. Properties `path: ""`, `outputs: []`, `function requestSync(): void`, internal generation/pending/ownership/applied-path/applied-outputs fields and a single `Process` plus a poll `Timer`:
- Desired state: `effectivePath = (WallpaperOwnership.mediaKind(path) === "image" && outputs.length > 0) ? path : ""`; `joinedOutputs = outputs.length > 0 ? outputs.join(",") : ""`. Wait: if mediaKind is gif/video, desired path must be empty and desired outputs empty. Compute desired outputs string from `outputs` only when `mediaKind(path) === "image"`, else `""`.
- `requestSync()` increments generation, stores latest desired state, and if no chain is running starts `_reconcile(gen)`. If a chain is running it sets pending; after each process/timer callback checks generation mismatch and abandons stale work (restarting reconciliation for the latest desired state only when no process is mid-flight).
- Reconciliation running `Process` commands in order:
  1. Run `["awww", "query"]`.
  2. If desired outputs/images empty: if query succeeded, run `["awww", "kill"]` (ignore nonzero exit); then mark ownership false/applied empty and finish. If query failed, finish without spawning/killing.
  3. If desired non-empty: determine clean daemon state. If query failed, start daemon with `Quickshell.execDetached(["awww-daemon"])` and poll query on Timer every 200 ms up to 10 attempts. If query succeeded and (`!ownership` or `joinedOutputs !== appliedOutputs`), run `["awww", "kill"]`, then start daemon/poll. If query succeeded and owned with same outputs, reuse daemon.
  4. Apply with `["awww", "img", "--outputs", joinedOutputs, path]`; on exit 0 mark `ownership = true`, `appliedOutputs = joinedOutputs`, `appliedPath = path`; on nonzero reset applied state so the next request retries. If daemon never answers query polls, finish with ownership false/applied empty (no endless retry).
  5. If already clean/owned with same outputs and same applied path, finish with no process.
- Connect `onPathChanged: root.requestSync()`, `onOutputsChanged: root.requestSync()`, `Component.onCompleted: root.requestSync()`.
- Keep file ~≤300 lines; no console warnings on errors (`printErrors` default not used; process errors suppressed by not logging stdout/stderr).

- [ ] **Step 4: Refactor `Wallpaper.qml` to use the coordinator**

Import `"WallpaperOwnership.js" as WallpaperOwnership`.
- Add `readonly property var screenEntries` computed from `Quickshell.screens` (loop `Quickshell.screens ?? []`, for each `const screenName = String(screen.name ?? "")`; `const background = Config.forScreen(screenName).background`; push `{ name: screenName, inShell: WallpaperOwnership.inShellActive(background) }`).
- Add `readonly property var fallbackOutputs: WallpaperOwnership.desiredAwwwOutputs(root.screenEntries, root.wallpaper)`.
- Instantiate `WallpaperAwww { id: awww; path: root.wallpaper; outputs: root.fallbackOutputs }`.
- Remove old `applyWallpaper`, `queuedWallpaper`, `daemonAttempts`, `awwwQuery`, `daemonTimer` logic and the `applyWallpaper` calls from `Component.onCompleted`, `setWallpaper`, `ensureStarted`, and `Connections.onWallpaperChanged`. In `ensureStarted()` call `root.awww.requestSync()` (in addition to `if (root.wallpaper.length > 0) root.schedule()`). Keep scheme debounce/regenerate, folder listing, IPC `wallpaper list/get/set`, `refreshFolder`, `sourceUrl`, `previewSource`, `animatedWallpaper`, `busy`, `pending`, `lastExitCode`, `schedule` behavior and CLI contract. Keep file ≤300 lines.

- [ ] **Step 5: Run tests and smokes to verify green**

Run: `node --test tests/js/wallpaper-engine.test.mjs tests/js/screen-scope.test.mjs tests/js/file-size.test.mjs`
Run: `tests/wallpaper-smoke.sh`
Run: `tests/qml-smoke.sh` and `tests/per-screen-smoke.sh`
Expected: all PASS/clean with no unexpected WARN/ERROR.

- [ ] **Step 6: Commit**

```bash
git add quickshell/services/WallpaperAwww.qml quickshell/services/Wallpaper.qml tests/wallpaper-smoke.sh tests/js/wallpaper-engine.test.mjs tests/js/file-size.test.mjs
git commit -m "Coordinate awww fallback with the in-shell wallpaper engine"
```

---

### Task 4: Settings controls, docs and final verification

**Files:**
- Modify: `quickshell/modules/settings/pages/WallpaperPage.qml`
- Modify: `quickshell/modules/settings/SettingsPages.js`
- Modify: `quickshell/modules/settings/SettingsSearch.js`
- Modify: `README.md`
- Modify: `tests/js/wallpaper-engine.test.mjs`

**Interfaces:**
- Consumes: global `Config.background.wallpaperEnabled`/`wallpaperTransition`, `WallpaperTransition.options`/`normalize`, `Defaults.background`, existing `SettingRow`/`SettingDropdown`/`M3Switch` and search entry format.
- Produces: global settings controls in “Rendering” card (switch + transition dropdown with canonical writes), `resetPage()` restoring `Defaults.background.wallpaperEnabled`/`wallpaperTransition`, settings search entries for in-shell wallpaper & transition, keywords/subtitle updates, and README documentation of engine/transition/awww fallback.

- [ ] **Step 1: Add failing static/docs tests**

Append to `tests/js/wallpaper-engine.test.mjs`:

```js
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
```

- [ ] **Step 2: Run test to verify red**

Run: `node --test tests/js/wallpaper-engine.test.mjs`
Expected: FAIL on missing settings controls/docs assertions.

- [ ] **Step 3: Implement settings controls and copy**

In `WallpaperPage.qml`:
- Add imports: `import qs.modules.settings` and `import "../../../services/WallpaperTransition.js" as WallpaperTransition`.
- Update `resetPage()` to restore `Config.appearance.wallpaperDir = ""`, `Config.background.wallpaperEnabled = Defaults.background.wallpaperEnabled`, `Config.background.wallpaperTransition = Defaults.background.wallpaperTransition`, then `Wallpaper.refreshFolder()`.
- Update current/wallpaper library subtitles to describe shell rendering with awww fallback (remove `"Set with awww"` / `"set it with awww"` wording).
- Add a new `Card` (e.g. title `"Rendering"`, subtitle `"The shell renders wallpapers with transitions. Disable in-shell rendering to fall back to awww for still images and the legacy video window."`) containing:
  - `SettingRow { Layout.fillWidth: true; label: "In-shell wallpaper"; description: "Render static, video and GIF wallpapers inside the shell with transitions."; M3Switch { checked: Config.background.wallpaperEnabled; onToggled: checked => Config.background.wallpaperEnabled = checked } }`
  - `SettingRow { Layout.fillWidth: true; label: "Transition"; description: "Animation used when the wallpaper changes. Unsupported names fall back to Crossfade."; SettingDropdown { implicitWidth: 180; options: WallpaperTransition.options; current: WallpaperTransition.normalize(Config.background.wallpaperTransition); onSelected: value => Config.background.wallpaperTransition = value } }`

In `SettingsPages.js` update the wallpaper page `subtitle`/`keywords` to include in-shell rendering/transition keywords (`in-shell`, `engine`, `transition`, `crossfade`, `fade`, `zoom`, `wipe`, `awww`, `fallback`).

In `SettingsSearch.js` add entries:

```js
{ page: "wallpaper", title: "In-shell wallpaper", description: "Render static, video and GIF wallpapers inside the shell", keywords: "wallpaper in-shell engine render background video gif awww fallback" },
{ page: "wallpaper", title: "Wallpaper transition", description: "Crossfade, fade, zoom or wipe animation between wallpapers", keywords: "wallpaper transition animation crossfade fade zoom wipe left right up down" },
```

- [ ] **Step 4: Update README**

Update all stale awww-only/in-shell-limitation copy:
- Replace the Background overlay bullet limitation (`background.wallpaperEnabled`/`wallpaperTransition` “not wired in this slice”) with the new engine description: per-screen `WallpaperWindow` at `WlrLayer.Background` gated by `background.enabled && background.wallpaperEnabled`; static/video/GIF rendering; pure-QML double-buffered transitions with supported canonical values and fallback; animation tokens/animScale=0; `Wallpaper.qml` shell awww coordinator (`awww-daemon` stopped when no fallback, scoped `awww img --outputs` for fallback screens, legacy `WallpaperVideo` animated fallback, CLI behavior when shell not running unchanged); Settings → Wallpaper global controls; `black`/missing fallback graceful; blur flags still accepted-but-ignored; no C++/shader suite.
- Update earlier wallpaper lines (top overview “Wallpapers are applied with awww”, CLI example/comments, architecture paragraph about `services/Wallpaper.qml`/awww) to mention in-shell rendering/fallback accurately.
- Keep `background.wallpaperEnabled`, `background.wallpaperTransition`, `awww`, `WallpaperVideo`, `blur` strings present (existing `tests/js/readme-keybinds.test.mjs` asserts them) and document `ShaderEffect` absence/performance choice.

- [ ] **Step 5: Run full verification**

Run: `node --test tests/js`
Run: `tests/wallpaper-smoke.sh`
Run: `tests/config-runtime-smoke.sh`, `tests/per-screen-smoke.sh`, `tests/qml-smoke.sh`, `tests/launcher-smoke.sh`, `tests/drawers-smoke.sh`, `tests/popouts-smoke.sh`, `tests/notifs-smoke.sh`, `tests/sidebar-utilities-smoke.sh`
Expected: all tests/smokes exit 0 with no unexpected WARN/ERROR; `git diff --check` clean; `git status --short` shows only intended files (user `AGENTS.md`/`PROMPTS.md` remain untouched/unstaged if present).

- [ ] **Step 6: Commit**

```bash
git add quickshell/modules/settings/pages/WallpaperPage.qml quickshell/modules/settings/SettingsPages.js quickshell/modules/settings/SettingsSearch.js README.md tests/js/wallpaper-engine.test.mjs
git commit -m "Add wallpaper engine settings and documentation"
```
