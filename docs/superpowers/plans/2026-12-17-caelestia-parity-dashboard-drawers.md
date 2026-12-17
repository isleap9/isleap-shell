# Caelestia Parity Dashboard & Drawers Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Bring the dashboard drawer and the other drawers to Caelestia v2.6.0 parity — dashboard guards/hover/drag, real Cava visualiser + pure-QML BPM estimate + optional GIFs, stacked frame-attached OSD, rich/configurable notification toasts, configurable power/session drawer with keyboard/drag/GIF — inside isleap's frame-attached geometry.

**Architecture:** Pure `.pragma library` JS helpers (`BeatEstimate`, `NotifRules`, `DrawerRules`, `AssetPaths`) own testable calculations. QML services (`Drawers`, `OsdState`, `BeatTracker`, `Notifs`, `Audio`, `Player`) wrap state/lifecycle, and drawer components (`DrawerHost`/new `DrawerEdgeSensors`, `Osd`/new `OsdPanel`, `PowerMenu`/new `PowerActionCard`) stay small and focused. Existing dashboard widgets/control center are reused with targeted edits.

**Tech Stack:** QML / Quickshell 0.3.2 / Qt 6, Node 26 (`node --test tests/js`), bash smoke scripts (`tests/run-shell.sh`), Quickshell HoverHandler/MouseArea/DragHandler/NotificationServer/AnimatedImage, `cava`, `audio`/PipeWire, `Brightness`, Open-Meteo weather, Hyprland fullscreen detection.

**Spec:** `docs/superpowers/specs/2026-12-17-caelestia-parity-dashboard-drawers-design.md`

## Global Constraints

- Follow `AGENTS.md`: fresh code (Caelestia GPL-3.0 is reference only), verify Quickshell 0.3.2 APIs in `.qmltypes`, one concern per file ~≤300 lines, `qs -p quickshell` starts with no new WARN/ERROR, commit each working step.
- Do not install packages. Never stage or edit `AGENTS.md` / `PROMPTS.md` (user edits). Do not edit the user's `~/.config/isleap-shell/config.json` or state files during tests. Leave concurrent popout files untouched unless explicitly in this plan.
- No new or renamed config keys: use existing `dashboard.{enabled,openOnHover,showOnHover,dragThreshold,mediaUpdateInterval,performance.*,resources.*,weather.*}`, `osd.{enabled,hideDelay,enableBrightness,enableMicrophone,showOnHover}`, `session.{enabled,dragThreshold,vimKeybinds,icons.*,commands.*}`, `notifications.{position,timeoutMs,doNotDisturb,expire,fullscreen,fullscreenExpireTimeout,actionOnClick,clearThreshold,expandThreshold,openExpanded}`, `paths.{mediaGif,sessionGif}`, `general.{mediaGifSpeedAdjustment,sessionGifSpeed}`, `services.{maxVolume,audioIncrement,brightnessIncrement,visualiserBars}`.
- Keep isleap frame-attached geometry/flares/masks, four-corner `notifications.position`, control center extension and launcher behavior. UI text English. Use `Colors.*`, `Appearance.*`, `MaterialIcon`/`DIcon`, `StyledRect`, `StateLayer`/`DashState`, `Anim`/`CAnim`, `M3Slider`.
- Pure JS helpers are `.pragma library`, no `.import`, loaded via `loadQmlLibrary(path, names)` in Node tests. Static QML wiring tests live in `tests/js/drawer-components.test.mjs`; all QML must still load cleanly via `tests/qml-smoke.sh`.
- Stage only files named in each task; commit with the given message.

## Review Focus

1. **Shared-edge hover conflict** — with the bar on top/bottom, OSD edge and dashboard/launcher edge coincide; the centered OSD hover band must win without arming the drawer timer, drag gestures must still work, and opening any drawer must suppress/dismiss the OSD (Task 1 `DrawerRules` tests, Task 2/4 static tests + smoke).
2. **Missing/empty/invalid GIF paths & missing Cava** — empty/unreadable GIF paths must hide the slot with no warnings; missing Cava must keep the visualiser alive with its fallback and BPM at 120 (Task 1 `AssetPaths`/`BeatEstimate` tests, Task 3 static tests + shell smoke).
3. **Notification edge cases** — DND, fullscreen `on`/`off`, `expire=false`, missing/single actions, markdown/links, 0/out-of-range thresholds and hover-pause must not throw, hang, or leave stuck toasts (Task 1 `NotifRules` tests, Task 5 static tests).
4. **Power/session config & commands** — disabled session must refuse/open-close; custom/unknown commands fall back to detached argv without shell interpolation; rapid confirm/keyboard/drag must not misfire; missing GIF hides cleanly (Task 1 `DrawerRules` tests, Task 6 static tests + smoke).
5. **Hover-opened vs pinned dashboard & focus-grab** — hover-opened dashboard auto-closes on pointer leave, explicit bar/IPC/drag opens stay until outside click/Esc, and sensors never cover dashboard content or search/result rows (Task 1 `DrawerRules`, Task 2 static tests + smoke).

---

### Task 1: Pure helpers — `BeatEstimate.js`, `NotifRules.js`, `DrawerRules.js`, `AssetPaths.js`

**Files:**
- Create: `quickshell/services/BeatEstimate.js`
- Create: `quickshell/services/NotifRules.js`
- Create: `quickshell/services/DrawerRules.js`
- Create: `quickshell/services/AssetPaths.js`
- Test: `tests/js/beat-estimate.test.mjs`
- Test: `tests/js/notif-rules.test.mjs`
- Test: `tests/js/drawer-rules.test.mjs`
- Test: `tests/js/asset-paths.test.mjs`

**Interfaces:**
- Produces:
  - `BeatEstimate.initialState() -> {bpm, energy, energyAvg, onsets, lastOnset, lastTime}`
  - `BeatEstimate.update(state, values, nowMs) -> state` (returns new state; no throws on bad input; bpm clamped 60–200, default 120; silence > 2000 ms resets to default + empty onsets)
  - `NotifRules.shouldShowPopup(dnd, fullscreenMode, fullscreenActive) -> bool`
  - `NotifRules.expireDelayMs({appTimeoutMs, expire, fullscreenActive, timeoutMs, fullscreenExpireTimeout}) -> real` (`0` means never auto-dismiss)
  - `NotifRules.actionClickAction(actions, actionOnClick, button) -> object|null` (ignores `identifier === "default"`; only single remaining action and left click)
  - `NotifRules.clampClearThreshold(value) -> real` (0.05..1, default 0.3)
  - `NotifRules.clampExpandThreshold(value) -> real` (1..200 px, default 20)
  - `NotifRules.isMarkdownBody(body) -> bool` (true when body contains any of `<*_`#[]`)
  - `DrawerRules.dashboardHoverEnabled(enabled, openOnHover, showOnHover) -> bool` (AND; falsy any -> false)
  - `DrawerRules.dashboardDrag(deltaY, threshold, isOpen) -> "open"|"close"|"none"` (`deltaY` positive downward; open if closed and `deltaY >= threshold`; close if open and `deltaY <= -threshold`)
  - `DrawerRules.sessionCloseDrag(deltaY, threshold) -> bool` (`deltaY >= threshold`, positive downward)
  - `DrawerRules.inOsdBand(position, center, size) -> bool`
  - `DrawerRules.drawerHoverBlockedByOsdBand(osdEnabled, osdShowOnHover, sharedEdge, position, center, size) -> bool`
  - `AssetPaths.resolvePath(value, home) -> string` (expands `~`/`~/`, decodes `file://`, accepts absolute path only; empty/`root:/`/other -> `""`)
  - `AssetPaths.assetUrl(value, home) -> string` (`""` when resolvePath is empty, else `file://` + `encodeURI(path)`)

- [ ] **Step 1: Write failing tests**

`tests/js/beat-estimate.test.mjs`:
```js
import test from "node:test";
import assert from "node:assert";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { loadQmlLibrary } from "../lib/qml-library.mjs";

const dir = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../../quickshell/services");
const B = loadQmlLibrary(path.join(dir, "BeatEstimate.js"), ["initialState", "update"]);

const quiet = new Array(20).fill(0.04);
const loud = new Array(20).fill(0.9);

test("beat estimate defaults to 120 and converges on regular pulses", () => {
    let state = B.initialState();
    assert.equal(state.bpm, 120);
    // 100 BPM = one beat every 600 ms, sampled every 100 ms
    for (let i = 0; i < 60; i++) {
        const pulse = i % 6 === 0;
        state = B.update(state, pulse ? loud : quiet, i * 100);
    }
    assert.ok(state.bpm >= 85 && state.bpm <= 118, `bpm=${state.bpm}`);
    assert.ok(state.onsets.length > 0);
});

test("beat estimate resets after silence and clamps bpm", () => {
    let state = B.initialState();
    for (let i = 0; i < 20; i++)
        state = B.update(state, i % 2 === 0 ? loud : quiet, i * 150); // 200 BPM-ish
    assert.ok(state.bpm >= 60 && state.bpm <= 200);
    state = B.update(state, quiet, 5000);
    assert.equal(state.bpm, 120);
    assert.equal(state.onsets.length, 0);
});

test("beat estimate tolerates empty and malformed frames", () => {
    let state = B.initialState();
    state = B.update(state, [], 100);
    state = B.update(state, null, 200);
    state = B.update(state, ["x", NaN, -5, 99], 300);
    assert.ok(isFinite(state.bpm) && state.bpm >= 60 && state.bpm <= 200);
    assert.equal(B.update(null, [], 0).bpm, 120);
});
```

`tests/js/notif-rules.test.mjs`:
```js
import test from "node:test";
import assert from "node:assert";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { loadQmlLibrary } from "../lib/qml-library.mjs";

const dir = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../../quickshell/services");
const N = loadQmlLibrary(path.join(dir, "NotifRules.js"), [
    "shouldShowPopup", "expireDelayMs", "actionClickAction",
    "clampClearThreshold", "clampExpandThreshold", "isMarkdownBody"
]);

test("popup suppression respects dnd and fullscreen mode", () => {
    assert.equal(N.shouldShowPopup(false, "on", true), true);
    assert.equal(N.shouldShowPopup(false, "off", true), false);
    assert.equal(N.shouldShowPopup(false, "off", false), true);
    assert.equal(N.shouldShowPopup(true, "on", false), false);
});

test("expiry delay matrix", () => {
    const base = { appTimeoutMs: -1, expire: true, fullscreenActive: false, timeoutMs: 6000, fullscreenExpireTimeout: 2000 };
    assert.equal(N.expireDelayMs(base), 6000);
    assert.equal(N.expireDelayMs({ ...base, fullscreenActive: true }), 2000);
    assert.equal(N.expireDelayMs({ ...base, appTimeoutMs: 1500 }), 1500);
    assert.equal(N.expireDelayMs({ ...base, expire: false }), 0);
    assert.equal(N.expireDelayMs({ ...base, expire: false, fullscreenActive: true }), 2000);
    assert.equal(N.expireDelayMs({ ...base, expire: false, fullscreenActive: true, appTimeoutMs: 900 }), 900);
});

test("action click rule and threshold clamps", () => {
    const a = { identifier: "open", invoke() {} };
    const def = { identifier: "default", invoke() {} };
    assert.equal(N.actionClickAction([a], true, "left"), a);
    assert.equal(N.actionClickAction([def, a], true, "left"), a);
    assert.equal(N.actionClickAction([a, { identifier: "two" }], true, "left"), null);
    assert.equal(N.actionClickAction([a], false, "left"), null);
    assert.equal(N.actionClickAction([a], true, "right"), null);
    assert.equal(N.clampClearThreshold(0), 0.05);
    assert.equal(N.clampClearThreshold(2), 1);
    assert.equal(N.clampClearThreshold(undefined), 0.3);
    assert.equal(N.clampExpandThreshold(0), 1);
    assert.equal(N.clampExpandThreshold(999), 200);
    assert.equal(N.clampExpandThreshold(20), 20);
});

test("markdown body heuristic", () => {
    assert.equal(N.isMarkdownBody("plain text"), false);
    assert.equal(N.isMarkdownBody("**bold**"), true);
    assert.equal(N.isMarkdownBody("<b>hi</b>"), true);
    assert.equal(N.isMarkdownBody("[link](https://example.com)"), true);
    assert.equal(N.isMarkdownBody(""), false);
});
```

`tests/js/drawer-rules.test.mjs`:
```js
import test from "node:test";
import assert from "node:assert";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { loadQmlLibrary } from "../lib/qml-library.mjs";

const dir = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../../quickshell/services");
const D = loadQmlLibrary(path.join(dir, "DrawerRules.js"), [
    "dashboardHoverEnabled", "dashboardDrag", "sessionCloseDrag",
    "inOsdBand", "drawerHoverBlockedByOsdBand"
]);

test("dashboard hover requires all flags", () => {
    assert.equal(D.dashboardHoverEnabled(true, true, true), true);
    assert.equal(D.dashboardHoverEnabled(true, false, true), false);
    assert.equal(D.dashboardHoverEnabled(true, true, false), false);
    assert.equal(D.dashboardHoverEnabled(false, true, true), false);
});

test("dashboard drag and session close thresholds", () => {
    assert.equal(D.dashboardDrag(50, 50, false), "open");
    assert.equal(D.dashboardDrag(49, 50, false), "none");
    assert.equal(D.dashboardDrag(-50, 50, true), "close");
    assert.equal(D.dashboardDrag(-49, 50, true), "none");
    assert.equal(D.dashboardDrag(100, 50, true), "none"); // already open; positive drag does not re-open
    assert.equal(D.sessionCloseDrag(30, 30), true);
    assert.equal(D.sessionCloseDrag(29, 30), false);
});

test("shared-edge OSD band precedence", () => {
    assert.equal(D.inOsdBand(150, 150, 300), true);
    assert.equal(D.inOsdBand(0, 150, 300), true);
    assert.equal(D.inOsdBand(301, 150, 300), false);
    assert.equal(D.inOsdBand(-1, 150, 300), false);
    assert.equal(D.drawerHoverBlockedByOsdBand(true, true, true, 150, 150, 300), true);
    assert.equal(D.drawerHoverBlockedByOsdBand(true, true, true, 20, 150, 300), false);
    assert.equal(D.drawerHoverBlockedByOsdBand(false, true, true, 150, 150, 300), false);
    assert.equal(D.drawerHoverBlockedByOsdBand(true, false, true, 150, 150, 300), false);
    assert.equal(D.drawerHoverBlockedByOsdBand(true, true, false, 150, 150, 300), false);
});
```

`tests/js/asset-paths.test.mjs`:
```js
import test from "node:test";
import assert from "node:assert";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { loadQmlLibrary } from "../lib/qml-library.mjs";

const dir = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../../quickshell/services");
const A = loadQmlLibrary(path.join(dir, "AssetPaths.js"), ["resolvePath", "assetUrl"]);

test("asset paths expand home and file URLs safely", () => {
    assert.equal(A.resolvePath("~/Pics/a b.gif", "/home/u"), "/home/u/Pics/a b.gif");
    assert.equal(A.resolvePath("~", "/home/u"), "/home/u");
    assert.equal(A.resolvePath("/tmp/a.gif", "/home/u"), "/tmp/a.gif");
    assert.equal(A.resolvePath("file:///tmp/a%20b.gif", "/home/u"), "/tmp/a b.gif");
    assert.equal(A.resolvePath("", "/home/u"), "");
    assert.equal(A.resolvePath("root:/assets/x.gif", "/home/u"), "");
    assert.equal(A.resolvePath("relative/x.gif", "/home/u"), "");
    assert.equal(A.assetUrl("~/a b.gif", "/home/u"), "file:///home/u/a%20b.gif");
    assert.equal(A.assetUrl("", "/home/u"), "");
});
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `node --test tests/js/beat-estimate.test.mjs tests/js/notif-rules.test.mjs tests/js/drawer-rules.test.mjs tests/js/asset-paths.test.mjs`
Expected: FAIL (missing modules).

- [ ] **Step 3: Implement the four helpers**

- `BeatEstimate.js`: energy = average of first half/all finite clamped values (0..1), exponential energy average, thresholded rising onset with 180 ms refractory, keep last 8 intervals between 250–1000 ms, target = clamp(60000/median, 60, 200), smooth `bpm += (target - bpm) * 0.5`, reset after >2000 ms without onset (and on silence), return fresh state with `bpm, energy, energyAvg, onsets, lastOnset, lastTime`.
- `NotifRules.js`: exact tests above; `expireDelayMs` returns 0 when `!expire && !fullscreenActive`; otherwise app timeout > 0, else fullscreenActive ? fullscreenExpireTimeout (positive else 2000) : timeoutMs (positive else 6000); `actionClickAction` filters default actions, returns sole action only for `actionOnClick && button === "left"`; clamps as documented; `isMarkdownBody` regex `/[<*_`#\[\]]/`.
- `DrawerRules.js`: as documented; `inOsdBand` uses `Math.abs(position - center) <= Math.max(0, Number(size) || 0) / 2`; `drawerHoverBlockedByOsdBand` requires all three booleans truthy and band match.
- `AssetPaths.js`: trim input; `file:` prefix strip and `decodeURIComponent` safely; `~`/`~/` expand home; only leading `/` accepted; `assetUrl` returns `file://` + `encodeURI(path)`.

- [ ] **Step 4: Verify tests pass**

Run: `node --test tests/js/beat-estimate.test.mjs tests/js/notif-rules.test.mjs tests/js/drawer-rules.test.mjs tests/js/asset-paths.test.mjs`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add quickshell/services/BeatEstimate.js quickshell/services/NotifRules.js quickshell/services/DrawerRules.js quickshell/services/AssetPaths.js tests/js/beat-estimate.test.mjs tests/js/notif-rules.test.mjs tests/js/drawer-rules.test.mjs tests/js/asset-paths.test.mjs
git commit -m "Add dashboard and drawer helper logic"
```

---

### Task 2: Dashboard opening, guards, hover/drag sensors and small widget polish

**Files:**
- Modify: `quickshell/services/Drawers.qml`
- Create: `quickshell/modules/drawers/DrawerEdgeSensors.qml`
- Modify: `quickshell/modules/drawers/DrawerHost.qml`
- Modify: `quickshell/modules/drawers/dashboard/widgets/UserCard.qml`
- Modify: `quickshell/modules/drawers/dashboard/widgets/CalendarCard.qml`
- Create: `tests/js/drawer-components.test.mjs`
- Modify: `tests/js/launcher-components.test.mjs` (sensor assertions now read `DrawerEdgeSensors.qml` too)

**Interfaces:**
- Consumes: `DrawerRules.dashboardHoverEnabled`, `DrawerRules.dashboardDrag`, `DrawerRules.inOsdBand` (Task 1).
- Produces:
  - `Drawers.dashboardHoverActive: bool`, `Drawers.openHover(name: string, screenName: string)`; `openOn`/`toggle` clear `dashboardHoverActive`; dashboard guarded by `Config.dashboard.enabled`, closed when disabled.
  - `DrawerEdgeSensors` root `Item` (anchors fill parent) properties: `screenName: string`, `isTarget: bool`, `cutoutX/Y/Right/Bottom: real`, `edgeTop/edgeBottom/edgeLeft/edgeRight: real`, `dashboardX/dashboardTop/dashboardWidth/dashboardHeight: real`, `osdEdge: string` (default `""`), `osdBandSize: real` (default `0`; wired in Task 4), containing `dashboardHoverSensor`, `launcherHoverSensor`, drag MouseAreas and timers.
  - Dashboard auto-close grace timer (~200 ms) while `Drawers.dashboardHoverActive`; explicit opens do not auto-close.
  - `UserCard` closes dashboard before opening its FilePicker; `CalendarCard` resets to today on middle click via `DrawerRules`? no helper needed.

- [ ] **Step 1: Write failing static test additions**

Add to `tests/js/drawer-components.test.mjs`:
```js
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
```
In `tests/js/launcher-components.test.mjs`, update the opening test to load `const sensors = read("quickshell/modules/drawers/DrawerEdgeSensors.qml");` and use `assert.ok(sensors.includes("launcherHoverSensor")); assert.match(sensors, /dragThreshold/); assert.match(sensors, /showOnHover/);` instead of requiring those in Frame/DrawerHost (keep `host` for other checks if any).

Run: `node --test tests/js/drawer-components.test.mjs tests/js/launcher-components.test.mjs`
Expected: FAIL (missing DrawerEdgeSensors, dashboardHoverActive, etc.).

- [ ] **Step 2: Implement Drawers dashboard guards/hover origin**

In `Drawers.qml`:
- Add `property bool dashboardHoverActive: false`.
- In `toggle(name)` return unless enabled for both launcher and dashboard; in `openOn(name, screenName)` guard both enabled flags.
- Add `function openHover(name, screenName)`: validate; guard launcher/dashboard enabled; set target via focused-screen helper; `root.dashboardHoverActive = name === "dashboard"`; `root.current = name`. Have `openOn` set `root.dashboardHoverActive = false` before assigning current.
- `close()` sets `root.dashboardHoverActive = false`.
- `Connections { target: Config.dashboard; function onEnabledChanged(): void { if (!Config.dashboard.enabled && root.current === "dashboard") root.close(); } }`.

- [ ] **Step 3: Create `DrawerEdgeSensors.qml` and wire `DrawerHost.qml`**

Move dashboard and launcher edge sensors + hover timers out of `DrawerHost.qml` into `DrawerEdgeSensors.qml` (preserve `launcherHoverSensor` behavior and existing launcher drag open/close). Add:
- Dashboard hover:
  - effective condition `DrawerRules.dashboardHoverEnabled(Config.dashboard.enabled, Config.dashboard.openOnHover, Config.dashboard.showOnHover) && Config.bar.edge !== "top"` (import `"../../services/DrawerRules.js" as DrawerRules`).
  - HoverHandler on top strip (`x: cutoutX, y: 0, width: cutoutWidth, height: max(1, edgeTop)`); respect OSD band exclusion via `DrawerRules.drawerHoverBlockedByOsdBand(...)` when `osdEdge === "top"` (Task 4 provides populated props; before that defaults empty/0 safe). On hovered and not blocked and `Drawers.current === ""`: restart `dashboardHoverTimer`; else stop. Timer `drawerDelay = max(0, Config.drawers.hoverDelayMs)`, onTriggered if still enabled/not blocked/no drawer open -> `Drawers.openHover("dashboard", root.screenName)`.
  - Drag MouseArea on top strip, enabled `Config.dashboard.enabled && Config.bar.edge !== "top"`, `acceptedButtons: Qt.LeftButton`, `preventStealing: true`, track `pressY`, compute `deltaY = mouse.y - pressY`; use `DrawerRules.dashboardDrag(deltaY, max(1, Config.dashboard.dragThreshold || 50), Drawers.current === "dashboard")`: if `"open"` and `Drawers.current === ""` -> `Drawers.openOn("dashboard", root.screenName)`; if `"close"` and current dashboard && root.isTarget -> `Drawers.close()`.
  - Auto-close: `dashboardEdgeHovered`/`dashboardAreaHovered` booleans from top-strip HoverHandler and a `dashboardAreaHover` Item (`x: root.dashboardX, y: root.dashboardTop, width: root.dashboardWidth, height: root.dashboardHeight`, `visible: Drawers.current === "dashboard" && root.isTarget`, HoverHandler) calling `updateDashboardLeave()`; timer `dashboardLeaveTimer` 200 ms: if still `Drawers.dashboardHoverActive && Drawers.current === "dashboard" && root.isTarget && !dashboardEdgeHovered && !dashboardAreaHovered` -> `Drawers.close()`. Also update on `Connections target: Drawers` for `currentChanged`/`dashboardHoverActiveChanged` and when hovered changes.
- Add `Connections`/function updates for hovered state. In `DrawerHost.qml`, replace old dashboard/launcher sensor + timer blocks with:
```qml
DrawerEdgeSensors {
    anchors.fill: parent
    screenName: root.screenName
    isTarget: root.isTarget
    cutoutX: root.cutoutX
    cutoutY: root.cutoutY
    cutoutRight: root.cutoutRight
    cutoutBottom: root.cutoutBottom
    edgeTop: root.edgeTop
    edgeBottom: root.edgeBottom
    edgeLeft: root.edgeLeft
    edgeRight: root.edgeRight
    dashboardX: root.dashboardX
    dashboardTop: root.dashboardTop
    dashboardWidth: root.dashboardWidth
    dashboardHeight: root.dashboardAreaHeight
}
```
(Task 4 adds the `osdEdge`/`osdBandSize` bindings.) Place instantiation near old sensor location (after dashboard clip, before control-center clip); ensure top/bottom edge strips don't overlap drawer content.
- `UserCard.qml`: in avatar MouseArea `onClicked: { Drawers.close(); avatarDialog.open(); }`.
- `CalendarCard.qml`: add a full-area `MouseArea { anchors.fill: parent; acceptedButtons: Qt.MiddleButton; onClicked: root.goToday() }` as the first child (behind content) so middle click resets to today without blocking left-click controls.

- [ ] **Step 4: Verify**

Run: `node --test tests/js/drawer-components.test.mjs tests/js/launcher-components.test.mjs && tests/qml-smoke.sh && tests/launcher-smoke.sh`
Expected: PASS, clean logs. Check `wc -l` on DrawerHost/DrawerEdgeSensors (aim DrawerHost <300; if still >300, move the launcher/dashboard sensor timers remaining cleanly).

- [ ] **Step 5: Commit**

```bash
git add quickshell/services/Drawers.qml quickshell/modules/drawers/DrawerEdgeSensors.qml quickshell/modules/drawers/DrawerHost.qml quickshell/modules/drawers/dashboard/widgets/UserCard.qml quickshell/modules/drawers/dashboard/widgets/CalendarCard.qml tests/js/drawer-components.test.mjs tests/js/launcher-components.test.mjs
git commit -m "Add dashboard opening guards, hover auto-close and drag"
```

---

### Task 3: Media visuals — real Cava bars, beat tracker, GIFs, position ticks

**Files:**
- Create: `quickshell/services/BeatTracker.qml`
- Modify: `quickshell/services/Audio.qml`
- Modify: `quickshell/modules/drawers/dashboard/widgets/CoverVisualiser.qml`
- Modify: `quickshell/modules/drawers/dashboard/widgets/MediaMiniCard.qml`
- Modify: `quickshell/modules/drawers/dashboard/widgets/MediaDetails.qml`
- Modify: `quickshell/services/Player.qml`
- Modify: `quickshell/modules/drawers/Dashboard.qml`
- Test: `tests/js/drawer-components.test.mjs` (append test)

**Interfaces:**
- Consumes: `BeatEstimate.initialState/update`, `AssetPaths.assetUrl`, `Cava.acquire/release`, `Audio.cava.values`, `Config.dashboard.mediaUpdateInterval`, `Config.paths.mediaGif`, `Config.general.mediaGifSpeedAdjustment`, `Config.services.visualiserBars`.
- Produces:
  - `BeatTracker.active: bool`, `BeatTracker.bpm: real` (default 120); acquires/releases `"dashboard-beat"` on active changes; consumes `Audio.cava.values` only while active; resets state/bpm on inactive/destruction.
  - `Audio.beatTracker` (reference to BeatTracker singleton).
  - `Player.refreshPosition()`.
  - `CoverVisualiser` acquires/releases `"dashboard-visualiser"` on `paneActive` and renders `Audio.cava.values` with procedural fallback when Cava unavailable.
  - `MediaMiniCard` optional `AnimatedImage` using resolved media GIF and `Audio.beatTracker.bpm / max(1, mediaGifSpeedAdjustment)`.

- [ ] **Step 1: Write failing static test addition**

Append to `tests/js/drawer-components.test.mjs`:
```js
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
```
Run: `node --test tests/js/drawer-components.test.mjs`
Expected: FAIL (missing BeatTracker etc.).

- [ ] **Step 2: Implement `BeatTracker.qml` and expose it on `Audio`**

`BeatTracker.qml` singleton:
- `property bool active: false`, `property real bpm: 120`, `property var _state: BeatEstimate.initialState()`.
- `onActiveChanged`: active -> `Audio.cava.acquire("dashboard-beat")` and reset `_state`/bpm; inactive -> `Audio.cava.release("dashboard-beat")`, reset `_state = BeatEstimate.initialState()`, `bpm = 120`.
- `Connections { target: Audio.cava; function onValuesChanged(): void { if (!root.active) return; root._state = BeatEstimate.update(root._state, Audio.cava.values, Date.now()); root.bpm = root._state.bpm; } }`.
- `Component.onDestruction`: release `"dashboard-beat"` (guarded or just release).
- `Audio.qml`: add `readonly property var beatTracker: BeatTracker` next to `cava`.

- [ ] **Step 3: Wire dashboard active state, visualiser, GIF and ticks**

- `Dashboard.qml`: import `Quickshell` and `../../services/AssetPaths.js` as `AssetPaths`; in `syncServices()` set `BeatTracker.active = on && root.activeTabId === "dashboard" && AssetPaths.assetUrl(Config.paths.mediaGif, Quickshell.env("HOME")) !== ""`; also set false in `Component.onCompleted`/when tabs empty via syncServices.
- `CoverVisualiser.qml`:
  - import `qs.services` already; functions `updateCava()` calling `Audio.cava.acquire("dashboard-visualiser")` when `root.paneActive` else release; call on `paneActiveChanged`, `Component.onCompleted`, and release in `Component.onDestruction`.
  - `barCount: Math.max(8, Config.services.visualiserBars || 60)`; Canvas paint: if `Audio.cava.available && Audio.cava.values.length > 0`, magnitude = clamp(values[i % len], 0.01, 1); else use existing procedural formula with phase. Keep timer 33 ms running while `root.playing`, repaint each tick; `phase` only advances when using fallback (or always harmless; data path ignores phase when available). Preserve Cookie9 cover shape/rotation, color and art changes.
- `MediaMiniCard.qml`: import `Quickshell` and `../../../../services/AssetPaths.js` as AssetPaths; `readonly property string mediaGifUrl: AssetPaths.assetUrl(Config.paths.mediaGif, Quickshell.env("HOME"))`; in the existing lower area under controls add `AnimatedImage { visible: root.mediaGifUrl !== ""; source: root.mediaGifUrl; playing: Player.playing; speed: Audio.beatTracker.bpm / Math.max(1, Config.general.mediaGifSpeedAdjustment); asynchronous: true; fillMode: Image.PreserveAspectFit; sourceSize.width: 160; anchors... }`; empty path leaves layout unchanged.
- `MediaDetails.qml`: add `Timer { interval: Math.max(100, Config.dashboard.mediaUpdateInterval || 500); repeat: true; running: root.paneActive && Player.playing; onTriggered: Player.refreshPosition() }`.
- `Player.qml`: add `function refreshPosition(): void { if (root.player) root.player.positionChanged(); root.tick++; }`; update existing 1 s timer onTriggered to call `root.refreshPosition()`.

- [ ] **Step 4: Verify**

Run: `node --test tests/js && tests/qml-smoke.sh`
Expected: PASS, clean logs (Cava missing/file absent must not warn). Manual/read checks: media tab acquires/releases Cava; main tab with configured GIF acquires `"dashboard-beat"`; missing GIF path hidden.

- [ ] **Step 5: Commit**

```bash
git add quickshell/services/BeatTracker.qml quickshell/services/Audio.qml quickshell/modules/drawers/dashboard/widgets/CoverVisualiser.qml quickshell/modules/drawers/dashboard/widgets/MediaMiniCard.qml quickshell/modules/drawers/dashboard/widgets/MediaDetails.qml quickshell/services/Player.qml quickshell/modules/drawers/Dashboard.qml tests/js/drawer-components.test.mjs
git commit -m "Wire real Cava visualiser, beat tracker and media GIF"
```

---

### Task 4: Stacked frame-attached OSD with config, wheel and hover precedence

**Files:**
- Modify: `quickshell/services/OsdState.qml`
- Create: `quickshell/modules/drawers/OsdPanel.qml`
- Modify: `quickshell/modules/drawers/Osd.qml`
- Modify: `quickshell/modules/drawers/DrawerEdgeSensors.qml`
- Modify: `quickshell/modules/drawers/DrawerHost.qml`
- Test: `tests/js/drawer-components.test.mjs` (append test)

**Interfaces:**
- Consumes: `DrawerRules.inOsdBand`/`drawerHoverBlockedByOsdBand`, `Audio.{volume,muted,sourceVolume,sourceMuted,sourceAvailable,icon,micIcon,setVolume,setSourceVolume,incrementSourceVolume,decrementSourceVolume}`, `Brightness.{available,percent,setPercent}` and per-monitor APIs, `M3Slider`, `Config.osd.*`, `Config.services.{maxVolume,audioIncrement,brightnessIncrement}`.
- Produces:
  - `OsdState`: `active`, `hovered`, `progress`, `volume`, `muted`, `sourceVolume`, `sourceMuted`, `brightness`, `visibleRowCount`, `showVolume`, `showSource`, `showBrightness`; `show()`, `dismiss()`, `setHovered(bool)`; suppressed/dismissed when `Drawers.current !== ""`. Remove the legacy single-channel `kind/value/percent/icon/label/fillFraction` API (only `Osd.qml` used it).
  - `OsdPanel.qml`: anchors-filled Item laying out M3Slider rows (volume, microphone, brightness).
  - `Osd` properties `edge`, `fullWidth` (300), `fullHeight` (dynamic), `mask*` unchanged names/contract; `DrawerEdgeSensors.osdEdgeSensor` along OSD edge + shared-edge exclusion.

- [ ] **Step 1: Write failing static test addition**

Append to `tests/js/drawer-components.test.mjs`:
```js
test("stacked OSD, config keys and hover precedence are wired", () => {
    const state = read("quickshell/services/OsdState.qml");
    const osd = read("quickshell/modules/drawers/Osd.qml");
    const panel = read("quickshell/modules/drawers/OsdPanel.qml");
    const sensors = read("quickshell/modules/drawers/DrawerEdgeSensors.qml");
    assert.match(state, /Config\.osd\.enabled/);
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
```
Run: `node --test tests/js/drawer-components.test.mjs`
Expected: FAIL.

- [ ] **Step 2: Rewrite `OsdState.qml`**

- `blockedByDrawer: Drawers.current !== ""`.
- Properties: `active`, `hovered`, `progress: active ? 1 : 0` with existing spatial behavior; `volume`, `muted`, `sourceVolume`, `sourceMuted`, `brightness`; `showVolume: true`, `showSource: Config.osd.enableMicrophone && Audio.sourceAvailable`, `showBrightness: Config.osd.enableBrightness && Brightness.available`; `visibleRowCount: (showVolume?1:0)+(showSource?1:0)+(showBrightness?1:0)`.
- `hideTimer.interval: Math.max(100, Config.osd.hideDelay || 2000)`, non-repeating; onTriggered if `!root.hovered` -> `root.active = false`.
- `show()`: return if `!Config.osd.enabled || blockedByDrawer`; snapshot all fields from Audio/Brightness; `active = true`; if `!hovered` restart hideTimer.
- `dismiss()`: `active=false; hideTimer.stop(); hovered=false`.
- `setHovered(value)`: if same return; `hovered = value`; if value && Config.osd.enabled && !blockedByDrawer: if `!active` snapshot & active=true; hideTimer.stop(); else if active && !value: hideTimer.restart().
- Connections:
  - Audio: `onVolumeChanged`/`onMutedChanged` -> if armed, update snapshot and `show()`; source volume/mute changes -> if armed && Config.osd.enableMicrophone, update snapshot and `show()`; availability changes seed last values. Keep 1500 ms arming timer and last-value guards from current code so startup doesn't show OSD; reuse existing `lastVolume/lastMuted/lastBrightness` pattern and add `lastSourceVolume/lastSourceMuted`.
  - Brightness `onPercentChanged` -> existing armed/last guard then snapshot & `show()` (if `Config.osd.enableBrightness`).
  - Drawers `onCurrentChanged`: if `blockedByDrawer` call `dismiss()`.
- Snapshot brightness as `Brightness.percent / 100`.

- [ ] **Step 3: Create `OsdPanel.qml`, rewrite `Osd.qml`, add hover sensor/precedence**

`OsdPanel.qml`:
```qml
ColumnLayout {
    id: root
    spacing: 10
    M3Slider {
        Layout.fillWidth: true; Layout.preferredHeight: 52
        icon: Audio.icon
        showValue: true
        interactive: Audio.available
        value: Math.max(0, Math.min(1, OsdState.volume / Math.max(0.01, Config.services.maxVolume || 1)))
        onMoved: value => Audio.setVolume(value * (Config.services.maxVolume || 1))
    }
    M3Slider {
        Layout.fillWidth: true; Layout.preferredHeight: 52
        visible: OsdState.showSource
        icon: Audio.micIcon
        showValue: true
        interactive: Audio.sourceAvailable
        value: Math.max(0, Math.min(1, OsdState.sourceVolume))
        onMoved: value => Audio.setSourceVolume(value)
    }
    M3Slider {
        Layout.fillWidth: true; Layout.preferredHeight: 52
        visible: OsdState.showBrightness
        icon: "brightness_" + Math.max(1, Math.min(7, Math.round(OsdState.brightness * 6) + 1))
        showValue: true
        interactive: Brightness.available
        value: Math.max(0, Math.min(1, OsdState.brightness))
        onMoved: value => Brightness.setPercent(Math.round(value * 100))
    }
}
```
Use `Column { spacing: 10 }` instead of ColumnLayout if hidden rows spacing handling; either ensure hidden rows collapse. Add wheel handlers per slider via M3Slider's built-in wheel with `stepSize: Config.services.audioIncrement` / brightnessIncrement (M3Slider's onWheel calls `moved(current ± stepSize)`).

`Osd.qml`:
- Keep geometry/background/flare/mask contract and opposite-bar edge logic.
- `readonly property int rowCount: Math.max(1, OsdState.visibleRowCount)`; `readonly property real fullHeight: 24 + rowCount * 52 + Math.max(0, rowCount - 1) * 10`; `fullWidth: 300`.
- Card size still `fullWidth - 24` x `fullHeight - 24`; replace old icon/text/bar content with `OsdPanel { anchors.fill: parent }` inside card; card radius e.g. `Appearance.radii.cardLarge`/24; keep backgrounds/flares/mask/area geometry.
- Attach `HoverHandler` to card (enabled root.shown) -> `OsdState.setHovered(hovered)`; when `shown` becomes false, call `OsdState.setHovered(false)` (guard to avoid loop when hidden by dismiss; only if `root.shown` false and state hovered? use property change handler with `if (!root.shown) OsdState.setHovered(false)` careful dismissing resets hovered anyway).
- If `!Config.osd.enabled` or rowCount? mask functions return 0 because not active (OsdState never active); ensure `shown` also requires `Config.osd.enabled` and `progress > 0.0001`.

`DrawerEdgeSensors.qml`:
- Add `osdEdgeSensor` Item with geometry along edge opposite bar centered band:
  - top: x = cutoutX + (cutoutWidth - osdBandSize)/2, y=0, width=osdBandSize, height=max(1,edgeTop)
  - bottom: same x, y=cutoutBottom, height=max(1,edgeBottom)
  - left: x=0, y=cutoutY + (cutoutHeight - osdBandSize)/2, width=max(1,edgeLeft), height=osdBandSize
  - right: x=cutoutRight, y same, width=max(1,edgeRight), height=osdBandSize
  - enabled/visible when `Config.osd.enabled && Config.osd.showOnHover && Drawers.current === ""`; HoverHandler `onHoveredChanged: OsdState.setHovered(hovered)`; on disabled/current change ensure `OsdState.setHovered(false)` if not hovered (Connections Drawers.currentChanged).
  - Shared-edge exclusion: in dashboard and launcher HoverHandlers, check if `osdEdge === "top"` (dashboard) or `osdEdge === "bottom"` (launcher) and `DrawerRules.drawerHoverBlockedByOsdBand(Config.osd.enabled, Config.osd.showOnHover, true, localPos, sensor.width/2, osdBandSize)`; if blocked, stop drawer hover timer and don't open; on `pointChanged` re-evaluate (start timer if moved out of band while hovered; stop if moved in). For top/bottom sensors local position along edge is `point.position.x`.
  - In `DrawerHost.qml`, add `readonly property string osdEdge` (opposite `Config.bar.edge`) and `readonly property real osdBandSize: (root.osdEdge === "top" || root.osdEdge === "bottom") ? osd.fullWidth : osd.fullHeight`; pass `osdEdge: root.osdEdge` and `osdBandSize: root.osdBandSize` to the `DrawerEdgeSensors` instantiation added in Task 2. `osd.fullHeight` depends only on `OsdState`, so there is no binding loop; id resolution works regardless of declaration order.
- Verify `DrawerHost` sensor placement/cutout unchanged; OSD mask follows new fullHeight; no overlap with open drawers since OsdState dismisses.

- [ ] **Step 4: Verify**

Run: `node --test tests/js && tests/qml-smoke.sh && tests/launcher-smoke.sh`
Expected: PASS, clean logs. Check `Osd.qml`, `OsdPanel.qml`, `OsdState.qml` ≤300 lines (split further if needed).

- [ ] **Step 5: Commit**

```bash
git add quickshell/services/OsdState.qml quickshell/modules/drawers/Osd.qml quickshell/modules/drawers/OsdPanel.qml quickshell/modules/drawers/DrawerEdgeSensors.qml quickshell/modules/drawers/DrawerHost.qml tests/js/drawer-components.test.mjs
git commit -m "Add configurable stacked OSD with hover precedence"
```

---

### Task 5: Notification rules in server/toasts and rich body rendering

**Files:**
- Modify: `quickshell/services/Notifs.qml`
- Modify: `quickshell/modules/drawers/ToastCard.qml`
- Modify: `quickshell/modules/drawers/ToastContent.qml`
- Create: `quickshell/modules/drawers/NotifBody.qml`
- Modify: `quickshell/modules/drawers/ControlCenterNotification.qml`
- Test: `tests/js/drawer-components.test.mjs` (append test)

**Interfaces:**
- Consumes: `NotifRules` (Task 1), `Hypr.focusedMonitor`/`Hypr.hasFullscreenWindow`, `NotificationServer`, Quickshell `Notification` fields/actions.
- Produces:
  - `Notifs.fullscreenActive: bool`, `Notifs.shouldShowPopup()`, `Notifs.expireDelayMs(notification) -> real` (0 = no auto-dismiss); server capabilities markup/hyperlinks/images true; DND/fullscreen suppression at toast creation.
  - `ToastCard`: uses clamped thresholds, `Notifs.expireDelayMs`, initial `openExpanded` via ToastContent.
  - `NotifBody` (new, keeps ToastContent under ~300 lines): props `string body`, `bool expanded`; signal `linkActivated(string link)`; renders markdown/plain preview + expanded body with fade opacity.
  - `ToastContent`: markdown/plain body via `NotifBody`, link activation opens URL + removes toast without dismissing, left-click actionOnClick invokes single non-default action, middle-click closes; expanded default from config.
  - `ControlCenterNotification`: markdown body + filtered default actions.

- [ ] **Step 1: Write failing static test addition**

Append to `tests/js/drawer-components.test.mjs`:
```js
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
```
Run: `node --test tests/js/drawer-components.test.mjs`
Expected: FAIL.

- [ ] **Step 2: Implement Notifs rules/server capabilities**

In `Notifs.qml`:
- Import `"NotifRules.js" as NotifRules`.
- Add `readonly property bool fullscreenActive: Hypr.focusedMonitor ? Hypr.hasFullscreenWindow(Hypr.focusedMonitor) : false` (import qs.services same dir implicit; Hypr accessible; if dependency tracking needs, also reference in handleNotification fresh via function; fine).
- Add:
```qml
function shouldShowPopup(): bool {
    return NotifRules.shouldShowPopup(root.doNotDisturb, Config.notifications.fullscreen, root.fullscreenActive);
}
function expireDelayMs(notification): real {
    return NotifRules.expireDelayMs({
        appTimeoutMs: notification ? notification.expireTimeout : -1,
        expire: Config.notifications.expire,
        fullscreenActive: root.fullscreenActive,
        timeoutMs: Config.notifications.timeoutMs,
        fullscreenExpireTimeout: Config.notifications.fullscreenExpireTimeout
    });
}
```
- `handleNotification`: mark tracked & closed connection as now; `if (root.shouldShowPopup()) root.addToast(notification);`.
- Server capabilities: set `bodyMarkupSupported: true`, `bodyHyperlinksSupported: true`, `bodyImagesSupported: true`; keep actions/image/body supported and keepOnReload.
- Remove/replace old `timeoutSeconds` (keep only if referenced; update ToastCard).

- [ ] **Step 3: Update ToastCard, ToastContent, ControlCenterNotification**

`ToastCard.qml`:
- Import `../../services/NotifRules.js` as NotifRules.
- `readonly property real clearThreshold: NotifRules.clampClearThreshold(Config.notifications.clearThreshold)`; `readonly property real expandThreshold: NotifRules.clampExpandThreshold(Config.notifications.expandThreshold)`.
- `remainingMs: Notifs.expireDelayMs(root.notification)`; timeoutTimer `running: !root.hovered && !root.dragging && !root.removing && root.remainingMs > 0`; timer triggers decrement and requestClose(false) at 0. (If 0, never auto-closes; swipe/middle click still work.)
- Replace `0.3` dismiss checks with `root.clearThreshold`; replace `translation.y > 20` with `Math.abs(translation.y) > root.expandThreshold` then `content.expanded = translation.y > 0`.
- Keep existing swipe animation/slide/etc.

Create `NotifBody.qml` (moved bodyPreview/bodyText from ToastContent):
- Imports QtQuick, qs.components, qs.config, qs.services, `../../services/NotifRules.js` as NotifRules.
- Props `string body`, `bool expanded`, signal `linkActivated(string link)`; `readonly property int bodyTextFormat: NotifRules.isMarkdownBody(root.body) ? Text.MarkdownText : Text.PlainText`; renders collapsed one-line body preview (elided, opacity expanded?0:1) and expanded wrapped body text (opacity expanded?1:0, `textFormat: root.bodyTextFormat`, `onLinkActivated: link => root.linkActivated(link)`); `implicitHeight` covers both heights as current layout; keeps exact positioning/behaviour so ToastContent can place it at `x: root.textX; y: summaryRow.y + summaryRow.height; width: ...`.

`ToastContent.qml`:
- Import `../../services/NotifRules.js` as NotifRules.
- `property bool expanded: Config.notifications.openExpanded`.
- Replace old bodyPreview + bodyText blocks with:
```qml
NotifBody {
    id: bodyItem
    x: root.textX
    y: summaryRow.y + summaryRow.height + (root.expanded ? root.bodyTopMargin : 0)
    width: Math.max(0, inner.textWidth - root.chevronSize - Appearance.spacing.sm)
    body: root.body
    expanded: root.expanded
    onLinkActivated: link => {
        if (!root.expanded)
            return;
        Qt.openUrlExternally(link);
        root.closeRequested(false);
    }
}
```
NotifBody's `implicitHeight` is the visible preview/body height (0 when body is empty), and `actionsRow.y` becomes `bodyItem.y + bodyItem.implicitHeight + root.actionsGap`; collapsed/expanded sizing stays equivalent to before.
- Root MouseArea: `acceptedButtons: Qt.LeftButton | Qt.MiddleButton`; `onClicked: mouse => { if (mouse.button === Qt.MiddleButton) { root.closeRequested(true); return; } const action = NotifRules.actionClickAction(root.actions, Config.notifications.actionOnClick, "left"); if (action && typeof action.invoke === "function") action.invoke(); }`. Ensure cursor/expand buttons still intercept (they are later children above).
- Keep actions filtering of default identifier.

`ControlCenterNotification.qml`:
- Import `../../services/NotifRules.js` as NotifRules; filter actions: `Array.from(notification.actions ?? []).filter(a => a && a.identifier !== "default")`.
- Add `readonly property int bodyFormat: NotifRules.isMarkdownBody(root.body) ? Text.MarkdownText : Text.PlainText`; set `textFormat: root.bodyFormat` on summary/body Text (summary may include markup? use for both).

- [ ] **Step 4: Verify**

Run: `node --test tests/js && tests/qml-smoke.sh`
Expected: PASS, clean logs. Check files ≤300 lines (split ToastContent body if needed).

- [ ] **Step 5: Commit**

```bash
git add quickshell/services/Notifs.qml quickshell/modules/drawers/ToastCard.qml quickshell/modules/drawers/ToastContent.qml quickshell/modules/drawers/ControlCenterNotification.qml tests/js/drawer-components.test.mjs
git commit -m "Honor notification config, fullscreen and rich bodies"
```

---

### Task 6: Configurable power/session drawer with keys, drag and GIF

**Files:**
- Modify: `quickshell/services/Drawers.qml`
- Modify: `quickshell/modules/drawers/PowerMenu.qml`
- Create: `quickshell/modules/drawers/PowerActionCard.qml` (extract card delegate)
- Modify: `quickshell/modules/drawers/DrawerHost.qml` (power width)
- Test: `tests/js/drawer-components.test.mjs` (append test)

**Interfaces:**
- Consumes: `Config.session.{enabled,dragThreshold,vimKeybinds,icons,commands}`, `SessionManager.{exec,lock}`, `AssetPaths.assetUrl`, `Config.paths.sessionGif`, `Config.general.sessionGifSpeed`, `DrawerRules.sessionCloseDrag`, `Quickshell.execDetached`.
- Produces:
  - `Drawers.toggle/openOn` refuse `"power"` when `!Config.session.enabled`; close open power when disabled.
  - `PowerMenu`: card model Lock (fixed) + Hibernate/Log out/Reboot/Shut down from session config; `SessionManager.exec` fallback detached; second-click confirm; optional GIF; keyboard focus/navigation; drag-down close via `session.dragThreshold`.
  - `PowerActionCard`: props `action`, `index`, `focused`, `confirming`; signals `activated(int index)`, `hovered(int index)` (or equivalent).
  - `DrawerHost.powerFullWidth` adapts to `powerContent.implicitWidth + padding*2`, clamped to viewport.

- [ ] **Step 1: Write failing static test addition**

Append to `tests/js/drawer-components.test.mjs`:
```js
test("power menu uses session config, keys, drag guard and gif", () => {
    const drawers = read("quickshell/services/Drawers.qml");
    const power = read("quickshell/modules/drawers/PowerMenu.qml");
    const card = read("quickshell/modules/drawers/PowerActionCard.qml");
    const host = read("quickshell/modules/drawers/DrawerHost.qml");
    assert.match(drawers, /Config\.session\.enabled/);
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
```
Run: `node --test tests/js/drawer-components.test.mjs`
Expected: FAIL.

- [ ] **Step 2: Guard session disabled in Drawers**

Add to `toggle`/`openOn`: `if (name === "power" && !Config.session.enabled) return;`. Add `Connections { target: Config.session; function onEnabledChanged(): void { if (!Config.session.enabled && root.current === "power") root.close(); } }`.

- [ ] **Step 3: Refactor PowerMenu + PowerActionCard**

`PowerActionCard.qml`:
- Reuse current card visuals from `PowerMenu.qml` (backend, Column icon+label, StateLayer, MouseArea) with properties `var action`, `int index`, `bool focused`, `bool confirming`; colors: confirming -> error_container/on_error_container; focused (and not confirming) -> secondary_container/on_secondary_container; hover -> surface_container_high; else surface_container. Scale pressed 0.95. Icon confirming ? "check" : action.icon; label confirming ? "Confirm" : action.label. Emits `activated(int index)` and `hovered(int index)`; state layer hidden when confirming.

`PowerMenu.qml`:
- Imports: QtQuick, QtQuick.Layouts, Quickshell, qs.components, qs.config, qs.services, `../../services/AssetPaths.js` as AssetPaths.
- `readonly property string sessionGifUrl: AssetPaths.assetUrl(Config.paths.sessionGif, Quickshell.env("HOME"))`.
- `readonly property var actions: [ {id:"lock", icon:"lock", label:"Lock", confirm:false, lock:true, command:[]}, {id:"hibernate", icon: Config.session.icons.hibernate || "downloading", label:"Hibernate", confirm:true, command: Config.session.commands.hibernate ?? ["hibernate"]}, {id:"logout", icon: Config.session.icons.logout || "logout", label:"Log out", confirm:true, command: Config.session.commands.logout ?? ["logout"]}, {id:"reboot", icon: Config.session.icons.reboot || "cached", label:"Reboot", confirm:true, command: Config.session.commands.reboot ?? ["reboot"]}, {id:"shutdown", icon: Config.session.icons.shutdown || "power_settings_new", label:"Shut down", confirm:true, command: Config.session.commands.shutdown ?? ["poweroff"]} ]`.
- `property int focusedIndex: 0`; `onActiveChanged`: if active reset confirm, focusedIndex=0, `root.forceActiveFocus()`; else confirm reset.
- `implicitWidth: 616 + (root.sessionGifUrl !== "" ? 78 : 0)`.
- `trigger(index)`: keep confirm behavior (if action.confirm && confirmIndex !== index -> confirmIndex=index, confirmTimer.restart(); return); reset; `Drawers.close()`; if `action.lock` -> `SessionManager.lock()`; else `const cmd = Array.from(action.command ?? []).map(v => String(v)); if (cmd.length > 0 && !SessionManager.exec(cmd)) Quickshell.execDetached(cmd);`.
- Keys on root (`focus: true`? set focus via onActiveChanged): Left -> focus prev; Right -> focus next; Tab/Backtab always prev/next; when `Config.session.vimKeybinds`, Ctrl+J/N next and Ctrl+K/P prev; Enter/Return/Space -> trigger(focusedIndex); Escape -> Drawers.close(). Accept events.
- Drag down close: `DragHandler { id: closeDrag; target: null; xAxis.enabled: false; property real lastY: 0; property bool wasActive: false; onActiveChanged: { if (active) { wasActive = true; lastY = 0; } else if (wasActive) { wasActive = false; if (DrawerRules.sessionCloseDrag(lastY, Math.max(1, Config.session.dragThreshold || 30))) Drawers.close(); } } onTranslationChanged: if (active) lastY = translation.y }` (import DrawerRules). Alternatively MouseArea; ensure card clicks remain unaffected.
- RowLayout: Repeater model actions -> `PowerActionCard { Layout.fillWidth: true; Layout.fillHeight: true; action: modelData; index: index; focused: root.active && root.focusedIndex === index; confirming: root.confirmIndex === index; onActivated: root.trigger(index); onHovered: root.focusedIndex = index }`; GIF tile between Log out (index 2) and Reboot (index 3): either render two Repeaters split actions [0..2] and [3..4] or make model entries include gif marker; use `Repeater` indices with an inline `AnimatedImage` placed between using two Repeaters or `Row { }`; ensure `AnimatedImage { visible: root.sessionGifUrl !== ""; Layout.preferredWidth: visible ? 72 : 0; Layout.preferredHeight: 72; Layout.alignment: Qt.AlignVCenter; source: root.sessionGifUrl; playing: root.active; speed: Config.general.sessionGifSpeed; asynchronous: true; fillMode: Image.PreserveAspectFit }`.
- Confirmation timeout 3500 preserved; on active false reset.

`DrawerHost.qml`:
- Change `powerFullWidth` from hardcoded 640 to `Math.min(760, Math.max(640, powerContent.implicitWidth + root.contentPadding * 2))` (or just `powerContent.implicitWidth + root.contentPadding * 2`, clamped by cutout width in powerWidth) and ensure behavior/geometry still fine.

- [ ] **Step 4: Verify**

Run: `node --test tests/js && tests/qml-smoke.sh && tests/launcher-smoke.sh`
Expected: PASS, clean logs. Check PowerMenu/PowerActionCard ≤300 lines.

- [ ] **Step 5: Commit**

```bash
git add quickshell/services/Drawers.qml quickshell/modules/drawers/PowerMenu.qml quickshell/modules/drawers/PowerActionCard.qml quickshell/modules/drawers/DrawerHost.qml tests/js/drawer-components.test.mjs
git commit -m "Make power menu configurable with keys, drag and GIF"
```

---

### Task 7: Drawer smoke test, file-size guard, docs and final verification

**Files:**
- Create: `tests/drawers-smoke.sh`
- Modify: `tests/js/file-size.test.mjs`
- Modify: `README.md`
- Test: final verification commands

**Interfaces:**
- Consumes all prior tasks.
- Produces clean branch with docs and smoke coverage.

- [ ] **Step 1: Add `tests/drawers-smoke.sh` and run it (expect pass after prior work)**

```bash
#!/usr/bin/env bash
set -euo pipefail
exec "$(dirname "$0")/run-shell.sh" <<'EOF'
ipc drawers list | grep -q dashboard || { echo "dashboard missing" >&2; exit 1; }
ipc drawers list | grep -q power || { echo "power missing" >&2; exit 1; }
ipc drawers open dashboard
sleep 0.5
[ "$(ipc drawers isOpen dashboard)" = "true" ] || { echo "dashboard did not open" >&2; exit 1; }
ipc dashboard tab weather
[ "$(ipc dashboard current)" = "weather" ] || { echo "dashboard tab did not switch" >&2; exit 1; }
ipc drawers open power
sleep 0.5
[ "$(ipc drawers isOpen power)" = "true" ] || { echo "power did not open" >&2; exit 1; }
ipc drawers close
sleep 0.3
[ "$(ipc drawers isOpen power)" = "false" ] || { echo "power did not close" >&2; exit 1; }
ipc drawers open controlcenter
sleep 0.5
[ "$(ipc drawers isOpen controlcenter)" = "true" ] || { echo "controlcenter did not open" >&2; exit 1; }
ipc drawers close
sleep 0.3
[ "$(ipc drawers isOpen controlcenter)" = "false" ] || { echo "controlcenter did not close" >&2; exit 1; }
EOF
```
`chmod +x tests/drawers-smoke.sh`; run `tests/drawers-smoke.sh` and expected clean (check any timing flake; adjust sleeps if needed).

- [ ] **Step 2: Extend file-size test**

Update `tests/js/file-size.test.mjs` to include all new helpers/services/components (e.g. `BeatEstimate.js`, `NotifRules.js`, `DrawerRules.js`, `AssetPaths.js`, `BeatTracker.qml`, `OsdState.qml`, `DrawerEdgeSensors.qml`, `Osd.qml`, `OsdPanel.qml`, `PowerMenu.qml`, `PowerActionCard.qml`, `Notifs.qml`, `ToastCard.qml`, `ToastContent.qml`, `NotifBody.qml`, `ControlCenterNotification.qml`, `Dashboard.qml`, `DrawerHost.qml` if ≤300). Do not add pre-existing oversized widget files (`WallpaperGrid.qml`, `CalendarCard.qml`, `WeatherTab.qml`, `LyricsPanel.qml`). Fix any split needed so every listed file is ≤300 lines. Run `node --test tests/js/file-size.test.mjs`.

- [ ] **Step 3: Update README**

Expand the Dashboard and drawer features in `README.md`:
- Dashboard: hover requires `openOnHover` + `showOnHover`; top-edge drag threshold; hover auto-close vs pinned bar/IPC opens; enabled guard.
- Media: real Cava visualiser, pure-QML BPM estimate, optional `paths.mediaGif` / `sessionGif` with speed settings, `mediaUpdateInterval`.
- OSD: stacked volume/microphone/brightness sliders, `osd.*` config keys, hover/wheel/hide delay, shared-edge hover precedence.
- Notifications: fullscreen/DND/expire/timeout/actionOnClick/clearThreshold/expandThreshold/openExpanded, markdown/links/images; notify persistence/sidebar grouping remains future.
- Power/session: configurable `session.icons/commands`, Lock extra, `SessionManager`, keyboard/vim, drag close, optional GIF, enabled guard.
Mention no bundled GIF assets (empty paths hide slots).

- [ ] **Step 4: Final verification**

Run:
```bash
node --test tests/js
tests/qml-smoke.sh
tests/launcher-smoke.sh
tests/drawers-smoke.sh
tests/popouts-smoke.sh
git diff --check
git status --short
```
Expected: all tests pass; all shell scripts exit 0 with clean logs; git status shows only pre-existing `M AGENTS.md` and `M PROMPTS.md` (and any concurrent user edits untouched).

- [ ] **Step 5: Commit**

```bash
git add tests/drawers-smoke.sh tests/js/file-size.test.mjs README.md
git commit -m "Finish dashboard and drawers parity: docs and verification"
```
