# Caelestia Parity — Sidebar, Utilities & Background Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Bring isleap's notification sidebar, utilities panel + status toasts, and desktop clock + audio visualiser background overlay to Caelestia v2.6.0 parity using the existing frame-drawer model and slice-1 services.

**Architecture:** Pure `.pragma library` JS helpers own geometry, notification grouping/storage, recorder formatting and visualiser math (Node-tested). QML singletons/services wrap persistence (`SidebarState`, `WallpaperPlayback`) and the notification history model (`NotifEntry` + `Notifs`). New frame-attached drawer components (`SidebarDrawer`, `UtilitiesDrawer`, `SidebarUtilitiesSensors`, `StatusToasts`) plug into the existing `Drawers`/`DrawerHost`/`Frame` system, and a transparent `WlrLayer.Bottom` `PanelWindow` hosts the clock and cava visualiser.

**Tech Stack:** QML / Quickshell 0.3.2 / Qt 6, Node 26 (`node --test tests/js`), bash smoke tests (`tests/run-shell.sh`, `tests/qml-smoke.sh`, `tests/launcher-smoke.sh`, `tests/popouts-smoke.sh`, new `tests/sidebar-utilities-smoke.sh`), `cava`, `gpu-screen-recorder`, `nmcli`/BlueZ/PipeWire via existing services.

**Spec:** `docs/superpowers/specs/2026-12-17-caelestia-parity-sidebar-utilities-background-design.md`

## Global Constraints

- Follow `AGENTS.md`: fresh code (Caelestia GPL-3.0 is behavioural reference only), never invent Quickshell APIs (verify installed 0.3.2 `.qmltypes` in `/usr/lib/qt6/qml`), one concern per file ~≤300 lines, English UI strings, use `Colors.*` / `Appearance.*` tokens, `MaterialIcon`, `StyledRect`, `StateLayer`, `Anim`/`CAnim`, existing components.
- Work in this branch/worktree (`caelestia-parity-sidebar-utilities-background`, based on `main`). Do not merge or depend on slice-4 commits; do not create slice-4-only pieces (`NotifRules.js`, `DrawerEdgeSensors.qml`, `Drawers.openHover`, `BeatTracker.qml`, OSD/power changes). If shared files change underneath you, re-read before editing and integrate additively.
- Never edit/stage `AGENTS.md` or `PROMPTS.md`. Never edit the user's `~/.config/isleap-shell/config.json` or state files during tests. New config keys are forbidden — use the keys already declared in `Config.qml`.
- Shell tests always launch with `qs -p "$REPO/quickshell"` through the helpers (`tests/run-shell.sh`), never `qs -c isleap`. Baseline tolerated log lines are those already excluded in `tests/run-shell.sh`; any new WARN/ERROR fails the test.
- Pure helpers have no `.import` lines so `loadQmlLibrary` can evaluate them. Node tests import `{ loadQmlLibrary } from "../lib/qml-library.mjs"`.
- Commit after every task with the exact message in the task, staging only that task's files. Run `git diff --check` before committing.

## Review Focus

1. **Malformed/empty background config** — invalid `desktopClock.position`, missing monitor/workspace, non-numeric visualiser values or zero width: clock falls back to bottom-right with finite coordinates; bar layout returns `[]` rather than NaN/negative sizes.
2. **Hostile notification data** — corrupt/oversized `notifs.json`, notifications with missing `appName`/`body`/`actions`, restored entries without a live notification, locks during close animation: grouping/storage never throw, missing app name groups under `Other`, restored entries degrade to close/copy only.
3. **Missing tools/services** — absent `cava`, `gpu-screen-recorder`, recordings folder, `nmcli`, Bluetooth adapter, VPN provider, audio source: visualiser hidden/zero, cards still render with safe off/disabled state, no warnings or stuck timers.
4. **Drawer geometry and masks** — tiny cutout, bar on right/bottom edge, hover/close mid-animation, disabling a drawer while open, utilities/status-toast masks zero when hidden, background window mask completely empty, bottom-right hover belongs to utilities not launcher.
5. **Toast stacking and lifecycle** — `maxToasts` caps non-closed visible cards, fullscreen modes `off|important|all` filter correctly, hover locks prevent expiry, status toasts render only on the focused screen, bottom-right notification popups lift above utilities and status toasts stack above both.

---

### Task 1: Background geometry and visualiser math helpers

**Files:**
- Create: `quickshell/services/BackgroundLayout.js`
- Create: `quickshell/services/VisualiserMath.js`
- Test: `tests/js/background-layout.test.mjs`
- Test: `tests/js/visualiser-math.test.mjs`

**Interfaces:**
- Consumes: nothing.
- Produces:
  - `BackgroundLayout.cutoutGeometry({ width, height, frameThickness, barEdge, barThickness, barHidden }) -> { x, y, right, bottom, width, height, edgeLeft, edgeRight, edgeTop, edgeBottom }`
  - `BackgroundLayout.clockAnchor(position, cutout, itemWidth, itemHeight, margin = 24) -> { x, y }`
  - `BackgroundLayout.clockUseContainerColors(mode, invertColors) -> bool`
  - `BackgroundLayout.visualiserShouldShow(enabled, autoHide, workspace) -> bool`
  - `VisualiserMath.advance(values, targets, dtMs, duration) -> { values: number[], settled: bool }`
  - `VisualiserMath.barRects({ width, height, count, spacing, rounding, centerGap, values }) -> Array<{ x, y, width, height, radius }>`

- [ ] **Step 1: Write failing background-layout test**

`tests/js/background-layout.test.mjs`:

```js
import test from "node:test";
import assert from "node:assert";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { loadQmlLibrary } from "../lib/qml-library.mjs";

const dir = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../../quickshell/services");
const B = loadQmlLibrary(path.join(dir, "BackgroundLayout.js"), [
    "cutoutGeometry", "clockAnchor", "clockUseContainerColors", "visualiserShouldShow"
]);

test("cutout geometry matches frame edges for all bar positions and hidden bars", () => {
    const base = { width: 1920, height: 1080, frameThickness: 12, barThickness: 64, barHidden: false };
    assert.deepEqual(B.cutoutGeometry({ ...base, barEdge: "left" }),
        { x: 64, y: 12, right: 1908, bottom: 1068, width: 1844, height: 1056, edgeLeft: 64, edgeRight: 12, edgeTop: 12, edgeBottom: 12 });
    assert.deepEqual(B.cutoutGeometry({ ...base, barEdge: "right", barHidden: true }),
        { x: 12, y: 12, right: 1908, bottom: 1068, width: 1896, height: 1056, edgeLeft: 12, edgeRight: 12, edgeTop: 12, edgeBottom: 12 });
    const top = B.cutoutGeometry({ ...base, barEdge: "top", barThickness: 40 });
    assert.equal(top.y, 40);
    assert.equal(top.edgeTop, 40);
    const tiny = B.cutoutGeometry({ width: 10, height: 10, frameThickness: 12, barEdge: "bottom", barThickness: 64, barHidden: false });
    assert.equal(tiny.width, 0);
    assert.equal(tiny.height, 0);
});

test("clock anchors cover all nine positions and fall back safely", () => {
    const cut = { x: 64, y: 12, right: 1908, bottom: 1068, width: 1844, height: 1056 };
    assert.deepEqual(B.clockAnchor("top-left", cut, 200, 100, 24), { x: 88, y: 36 });
    assert.deepEqual(B.clockAnchor("middle-center", cut, 200, 100, 24), { x: 886, y: 490 });
    assert.deepEqual(B.clockAnchor("bottom-right", cut, 200, 100, 24), { x: 1684, y: 944 });
    assert.deepEqual(B.clockAnchor("bogus", cut, 200, 100, 24), B.clockAnchor("bottom-right", cut, 200, 100, 24));
    const clamped = B.clockAnchor("top-left", { x: 0, y: 0, right: 50, bottom: 50, width: 50, height: 50 }, 200, 100, 24);
    assert.ok(Number.isFinite(clamped.x) && Number.isFinite(clamped.y));
    assert.deepEqual(B.clockAnchor("bottom-right", null, 200, 100), { x: 0, y: 0 });
});

test("clock colour set flips with mode and invertColors", () => {
    assert.equal(B.clockUseContainerColors("dark", false), false);
    assert.equal(B.clockUseContainerColors("dark", true), true);
    assert.equal(B.clockUseContainerColors("light", false), true);
    assert.equal(B.clockUseContainerColors("light", true), false);
});

test("visualiser autoHide shows only on empty or all-floating workspaces", () => {
    assert.equal(B.visualiserShouldShow(false, false, null), false);
    assert.equal(B.visualiserShouldShow(true, false, null), true);
    assert.equal(B.visualiserShouldShow(true, true, null), true);
    const ws = toplevels => ({ toplevels: { values: toplevels } });
    assert.equal(B.visualiserShouldShow(true, true, ws([])), true);
    assert.equal(B.visualiserShouldShow(true, true, ws([{ lastIpcObject: { floating: true } }])), true);
    assert.equal(B.visualiserShouldShow(true, true, ws([{ lastIpcObject: { floating: true } }, { lastIpcObject: { floating: false } }])), false);
    assert.equal(B.visualiserShouldShow(true, true, ws([{ ipc: {} }])), false);
    assert.equal(B.visualiserShouldShow(true, true, { toplevels: [{ floating: true }] }), true);
});
```

- [ ] **Step 2: Run it and verify it fails**

Run: `node --test tests/js/background-layout.test.mjs`
Expected: FAIL because `BackgroundLayout.js` does not exist.

- [ ] **Step 3: Implement `quickshell/services/BackgroundLayout.js`**

`.pragma library`. Pure helpers:

```js
function cutoutGeometry(opts) {
    opts = opts || {};
    const width = Math.max(0, Number(opts.width) || 0);
    const height = Math.max(0, Number(opts.height) || 0);
    const frame = Math.max(0, Number(opts.frameThickness) || 0);
    const bar = Math.max(0, Number(opts.barThickness) || frame);
    const edge = opts.barHidden ? frame : bar;
    const edgeLeft = opts.barEdge === "left" ? edge : frame;
    const edgeRight = opts.barEdge === "right" ? edge : frame;
    const edgeTop = opts.barEdge === "top" ? edge : frame;
    const edgeBottom = opts.barEdge === "bottom" ? edge : frame;
    const x = edgeLeft;
    const y = edgeTop;
    const right = Math.max(x, width - edgeRight);
    const bottom = Math.max(y, height - edgeBottom);
    return { x, y, right, bottom, width: right - x, height: bottom - y, edgeLeft, edgeRight, edgeTop, edgeBottom };
}
```

`clockAnchor` parses `${vertical}-${horizontal}` where vertical ∈ `top|middle|bottom`, horizontal ∈ `left|center|right`; unknown/null cutout returns `{ x: 0, y: 0 }`; unknown position behaves as `bottom-right`; margin defaults to 24; clamp coordinates to finite and not outside cutout when item is larger (clamp `x`/`y` to cutout bounds using `Math.max(0, ...)` at least; center uses `(cutout.width - itemWidth) / 2`). `clockUseContainerColors(mode, invertColors)` returns `String(mode).toLowerCase() === "light" !== !!invertColors`. `visualiserShouldShow(enabled, autoHide, workspace)`: false if `!enabled`; true if `!autoHide`; extract toplevels from `workspace?.toplevels`: if array use it, else if `values` use `Array.from(values || [])`, else `[]`; return every toplevel has truthy `toplevel?.lastIpcObject?.floating` (or `toplevel?.floating` for plain arrays).

- [ ] **Step 4: Write failing visualiser-math test**

`tests/js/visualiser-math.test.mjs` asserting:
- `advance([], [0.5, 1], 100, 300)` returns values length 2 with each `> 0` and `< target`, `settled === false`; repeated calls until convergence return values equal targets and `settled === true`.
- `advance([], [], 16, 300)` → `{ values: [], settled: true }`; `advance([0], [NaN], 16, 300)` treats NaN as 0 (finite values, settled true); `advance([0], [2], 16, 0)` clamps target to 1 with finite output; `advance` handles mismatched lengths by padding/truncating to `targets.length`; negative `dtMs` behaves as no movement and stays finite.
- `barRects({ width: 4000, height: 400, count: 20, spacing: 4, rounding: 12, centerGap: 0.2, values: Array(20).fill(0.5) })` returns 40 rectangles (20 per side), each `height === 80` (`0.4 * 400 * 0.5`), `width === 76`, `radius === 12`, right-side offset `4000 - 1600 = 2400` (first right bar x `2400`), left side offset `0` (first left bar x `0`); widths positive.
- `barRects` with zero/negative width, zero count, or spacing so large that `barWidth <= 0` returns `[]`; values >1 or <0 are clamped; `centerGap` clamps to 0..1; missing values produce no bars on that side.

- [ ] **Step 5: Implement `quickshell/services/VisualiserMath.js`**

`advance(values, targets, dtMs, duration)`: sanitize targets: `len = Array.isArray(targets) ? targets.length : 0`; `out` initialized from `values[i]` (finite number else 0) truncated/padded to `len`; if `len === 0` return `{ values: [], settled: true }`. `t = Math.max(0, Math.min(1, Number(targets[i]) || 0))`; `dt = Number(dtMs) > 0 ? Number(dtMs) : 0`; `dur = Number(duration) > 0 ? Number(duration) : 1`; `alpha = 1 - Math.exp(-dt / (dur / 3))`; for each index: `diff = t - out[i]`; if `Math.abs(diff) > 0.001` then `out[i] += diff * alpha` else `out[i] = t`; `settled` is true when all pre-update diffs were `<= 0.001` (after snapping). Return `{ values: out, settled }`.

`barRects(opts)`: validate finite `width > 0`, `height > 0`, integer `count = Math.floor(Number(count)) > 0`; `spacing = Math.max(0, Number(spacing) || 0)`, `rounding = Math.max(0, Number(rounding) || 0)`, `centerGap = clamp(Number(centerGap) || 0, 0, 1)`. Compute `sideWidth = width * (1 - centerGap) / 2`, `slotWidth = sideWidth / count`, `barWidth = slotWidth - spacing`; if `barWidth <= 0` return `[]`. `maxBarHeight = height * 0.4`. For side in `[left, right]` (left first): right side `offset = width - sideWidth`, `valueIndex = i`; left side `offset = 0`, `valueIndex = count - i - 1`; `v = clamp(Number(values?.[valueIndex]) || 0, 0, 1)`, `h = v * maxBarHeight`; skip if `h <= 0`; push `{ x: offset + i * slotWidth, y: height - h, width: barWidth, height: h, radius: Math.min(rounding, barWidth / 2, h) }`.

- [ ] **Step 6: Run tests and commit**

Run: `node --test tests/js/background-layout.test.mjs tests/js/visualiser-math.test.mjs`
Expected: PASS.
```bash
git add quickshell/services/BackgroundLayout.js quickshell/services/VisualiserMath.js tests/js/background-layout.test.mjs tests/js/visualiser-math.test.mjs
git commit -m "Add background layout and visualiser math helpers"
```

---

### Task 2: Background overlay (desktop clock + audio visualiser)

**Files:**
- Create: `quickshell/modules/background/Background.qml`
- Create: `quickshell/modules/background/DesktopClock.qml`
- Create: `quickshell/modules/background/VisualiserBars.qml`
- Create: `quickshell/modules/background/Visualiser.qml`
- Modify: `quickshell/shell.qml`
- Test: `tests/js/background-components.test.mjs`

**Interfaces:**
- Consumes: `BackgroundLayout.*`, `VisualiserMath.*` from Task 1; `Time`, `Units`, `Audio.cava`, `Hypr`, `Config.background.*`, `Colors`, `Appearance`.
- Produces: `Background { required property ShellScreen modelData }`; `DesktopClock { property var cutout: null }`; `Visualiser { required property ShellScreen screen; property var cutout: null }`; `VisualiserBars` props `values`, `primaryColor`, `secondaryColor`, `rounding`, `spacing`, `centerGap`, `animationDuration`, `active`, readonly `settled`, method `advance(dt)`.

- [ ] **Step 1: Write failing static component test**

`tests/js/background-components.test.mjs` reads the four new files + `shell.qml` and asserts:
- `shell.qml` imports `qs.modules.background` and instantiates `Background {}` inside a `Variants { model: Quickshell.screens ... }`.
- `Background.qml` sets `WlrLayershell.layer: WlrLayer.Bottom`, `WlrLayershell.namespace: "isleap-background"`, `exclusionMode: ExclusionMode.Ignore`, an empty `mask: Region {}`, transparent color, visibility gated on `Config.background.enabled && (Config.background.desktopClock.enabled || Config.background.visualiser.enabled)`, and uses `BackgroundLayout.cutoutGeometry`.
- `DesktopClock.qml` uses every `Config.background.desktopClock` key (`enabled`, `scale`, `position`, `invertColors`, `background.enabled`, `background.opacity`, `shadow.enabled`, `shadow.opacity`, `shadow.blur`), `BackgroundLayout.clockAnchor`, `BackgroundLayout.clockUseContainerColors`, `Time` and `Units.twelveHourClock`, and renders month/day/weekday plus hour/minute/colon.
- `Visualiser.qml` uses `Config.background.visualiser` keys (`enabled`, `autoHide`, `rounding`, `spacing`, `centerGap`), `BackgroundLayout.visualiserShouldShow`, `Hypr.monitorFor`, and calls `Audio.cava.acquire` / `Audio.cava.release` with an owner containing `"background:"` and the screen name (both in lifecycle handlers/`Component.onDestruction`).
- `VisualiserBars.qml` imports `VisualiserMath`, uses `VisualiserMath.barRects` and `VisualiserMath.advance`, `Canvas`, `FrameAnimation`, and gradient colors `Colors.primary`/`Colors.inverse_primary` with alpha `0.7` passed from `Visualiser.qml`.

- [ ] **Step 2: Run it and verify it fails**

Run: `node --test tests/js/background-components.test.mjs`
Expected: FAIL (files missing).

- [ ] **Step 3: Implement `Background.qml`**

`PanelWindow` with `required property ShellScreen modelData`, `screen: modelData`, all four anchors true, `color: "transparent"`, `exclusionMode: ExclusionMode.Ignore`, `WlrLayershell.layer: WlrLayer.Bottom`, `WlrLayershell.namespace: "isleap-background"`, `mask: Region {}`, `visible: Config.background.enabled && (Config.background.desktopClock.enabled || Config.background.visualiser.enabled)`. Compute:

```qml
readonly property var cutout: BackgroundLayout.cutoutGeometry({
    width: root.width,
    height: root.height,
    frameThickness: Config.appearance.frameThickness,
    barEdge: Config.bar.edge,
    barThickness: Config.bar.thickness,
    barHidden: (Config.monitors.barHidden ?? []).includes(root.modelData.name)
})
```

Children: `DesktopClock { visible: Config.background.desktopClock.enabled; cutout: root.cutout }` and `Visualiser { visible: Config.background.visualiser.enabled; screen: root.modelData; cutout: root.cutout }`.

- [ ] **Step 4: Implement `DesktopClock.qml`**

Properties `var cutout: null`; `readonly property real clockScale: Math.max(0.25, Number(Config.background.desktopClock.scale) || 1)`. Build content with `id: content` inside a shadow-wrapped `Item`; compute `implicitWidth`/`implicitHeight` from the content plus plate padding (`Appearance.spacing.lg * 2 * clockScale`), anchor via `BackgroundLayout.clockAnchor(Config.background.desktopClock.position, root.cutout, root.implicitWidth, root.implicitHeight, 24 * root.clockScale)` assigning `x`/`y`, `Behavior on x/y { Anim { type: Anim.DefaultSpatial } }`.

Content layout: RowLayout with spacing `Appearance.spacing.lg * clockScale` — first `RowLayout` with `Text` hour (`Time.hourStr`, bold, pixelSize `72 * clockScale`, color primary role), colon `Text` (`":"`, tertiary, opacity 0.8, top margin negative), minute `Text` (`Time.minuteStr`, bold, same size, secondary role), and AM/PM `Text` when `Units.twelveHourClock` (`Time.amPmStr`, size `20 * clockScale`, top-aligned); a 4 px wide rounded divider (`primary` role, opacity 0.8, full height, margins `Appearance.spacing.lg * clockScale` top/bottom); a date Column with uppercase month (`new Date().toLocaleString("en-US", { month: "long" }).toUpperCase()` bound to `Time.date`, letterSpacing 4, bold, size `22 * clockScale`, secondary role), day (`String(Time.date.getDate()).padStart(2, "0")`, letterSpacing 2, medium, size `48 * clockScale`, primary role), weekday (`Time.date.toLocaleString("en-US", { weekday: "long" })`, letterSpacing 2, size `16 * clockScale`, secondary role). Choose roles: `useContainer = BackgroundLayout.clockUseContainerColors(Config.appearance.mode, Config.background.desktopClock.invertColors)`; primary = `useContainer ? Colors.primary_container : Colors.primary`, secondary = `useContainer ? Colors.secondary_container : Colors.secondary`, tertiary = `useContainer ? Colors.tertiary_container : Colors.tertiary`.

Plate: a `StyledRect`/`Rectangle` behind content, visible when `desktopClock.background.enabled`, radius `Appearance.radii.cardLarge * clockScale`, color `Colors.surface`, opacity clamped `0..1` of `desktopClock.background.opacity`, fills parent. Ignore the `blur` flag. Shadow: wrap the clock container in an item with `layer.enabled: Config.background.desktopClock.shadow.enabled`, `layer.effect: MultiEffect { shadowEnabled: true; shadowColor: Colors.shadow; shadowOpacity: clamped opacity; shadowBlur: clamped blur }` (`import QtQuick.Effects`); verify the import loads cleanly in Step 6.

- [ ] **Step 5: Implement `VisualiserBars.qml` and `Visualiser.qml`**

`VisualiserBars.qml`:
- `Canvas` anchored fill (`antialiasing: true`), `onPaint` reads `root.displayValues` + `VisualiserMath.barRects({ width, height, count: values.length, spacing: root.spacing, rounding: root.rounding, centerGap: root.centerGap, values: root.displayValues })`; for each rect build a rounded-top bar path clipped to the rect, fill with a vertical `createLinearGradient(0, 0, 0, height)` from `root.primaryColor` at top (`0`) to `root.secondaryColor` at bottom (`1`) (Caelestia maps the gradient over the max bar height; using full-height normalized gradient with stops is acceptable, or compute stops as `height/root.maxBarHeight` — keep colors from root).
- Properties `values: []` (targets), `displayValues: []`, `primaryColor`, `secondaryColor`, `rounding: Appearance.radii.medium`, `spacing: 4`, `centerGap: 0.2`, `animationDuration: Appearance.anim.defaultEffects`, `active: true`, `settled: true`. `onValuesChanged` copies targets to a sanitized JS array and sets `settled = false` (unless active is false). `function advance(dt)`: if not active or values empty return; call `VisualiserMath.advance(displayValues, values, dt * 1000, animationDuration)`; assign result values and settled; call `canvas.requestPaint()` when values or settled change. `FrameAnimation { running: root.active && !root.settled; onTriggered: root.advance(frameTime) }`. Repaint on size/color/geometry changes.

`Visualiser.qml`:
- Props `required property ShellScreen screen`, `var cutout: null`; `readonly property string owner: "background:" + (root.screen ? root.screen.name : "")`.
- `readonly property bool shouldBeActive: BackgroundLayout.visualiserShouldShow(Config.background.enabled && Config.background.visualiser.enabled, Config.background.visualiser.autoHide, Hypr.monitorFor(root.screen)?.activeWorkspace)`.
- `onShouldBeActiveChanged`: acquire when true (`Audio.cava.acquire(root.owner)`), release when false (`Audio.cava.release(root.owner)`); `Component.onCompleted` acquire if active; `Component.onDestruction` release; `Connections { target: Config.background.visualiser; function onEnabledChanged() { ... } }` ensure config toggle reflected by re-evaluated binding calling acquire/release (use a `function sync()` invoked from `onShouldBeActiveChanged` and `Component.onCompleted`).
- Opacity `shouldBeActive ? 1 : 0`, offset transform `translateY` `shouldBeActive ? 0 : root.cutout.height * 0.2` with `Anim` behaviors (`Anim.DefaultEffects` opacity, `Anim.DefaultSpatial`? use `Anim { type: Anim.DefaultEffects }` for opacity and `Anim { type: Anim.DefaultSpatial }` for y translation). Position `VisualiserBars` over cutout: x = `cutout.x + 4 * root.spacingValue`, y = cutout.y, width = max(0, cutout.width - 4 * spacingValue), height = cutout.height; anchors not needed since absolute x/y; bind `values: Audio.cava.values`, `primaryColor: Qt.alpha(Colors.primary, 0.7)`, `secondaryColor: Qt.alpha(Colors.inverse_primary, 0.7)`, `rounding: Appearance.radii.medium * visualiser.rounding`, `spacing: 4 * visualiser.spacing`, `centerGap: visualiser.centerGap`, `active: root.shouldBeActive && root.opacity > 0.01`, `animationDuration: Appearance.anim.defaultEffects`. Ignore `blur`.

- [ ] **Step 6: Modify `shell.qml`, run tests and smoke**

Add `import qs.modules.background` and after `WallpaperVideo` Variants:
```qml
Variants {
    model: Quickshell.screens
    Background {}
}
```
Run:
```
node --test tests/js/background-layout.test.mjs tests/js/visualiser-math.test.mjs tests/js/background-components.test.mjs
tests/qml-smoke.sh
```
Expected: all pass, shell starts with no unexpected WARN/ERROR (verify MultiEffect import compiles; if `QtQuick.Effects` is unavailable, use a soft rectangle shadow with surface/shadow colors instead and note it).
Commit:
```bash
git add quickshell/modules/background/Background.qml quickshell/modules/background/DesktopClock.qml quickshell/modules/background/VisualiserBars.qml quickshell/modules/background/Visualiser.qml quickshell/shell.qml tests/js/background-components.test.mjs
git commit -m "Add desktop clock and cava visualiser background overlay"
```

---

### Task 3: Recorder and utilities pure helpers

**Files:**
- Create: `quickshell/services/RecorderFormat.js`
- Create: `quickshell/services/UtilitiesHelpers.js`
- Test: `tests/js/recorder-format.test.mjs`
- Test: `tests/js/utilities-helpers.test.mjs`

**Interfaces:**
- Consumes: nothing.
- Produces:
  - `RecorderFormat.parseRecordingName(name) -> { valid: boolean, date: Date|null }`
  - `RecorderFormat.sortRecordingNames(input) -> string[]`
  - `RecorderFormat.formatRecordingLabel(name, twelveHour) -> string`
  - `RecorderFormat.formatElapsed(seconds) -> string`
  - `RecorderFormat.recordModeArgs(mode) -> string[]`
  - `UtilitiesHelpers.visibleQuickToggles(rawList, vpnAvailable) -> Array<{ id, enabled }>`
  - `UtilitiesHelpers.formatActiveSince(timestampMs, twelveHour) -> string`
  - `UtilitiesHelpers.limitToasts(entries, maxToasts) -> array`

- [ ] **Step 1: Write failing tests**

`tests/js/recorder-format.test.mjs` assertions:
- `parseRecordingName("recording_20261217_14-05-09.mp4").valid === true` with `date.getFullYear() === 2026` etc.; invalid names (`recording_x.mp4`, `clip.mp4`, `recording_20261340_99-99-99.mp4`, null) return `{ valid: false, date: null }` (reject out-of-range month/day/hour/min/sec by round-tripping Date fields).
- `sortRecordingNames("recording_20261217_14-05-09.mp4\nrecording_20261216_09-00-00.mp4\ngarbage.mp4\n")` returns the two valid names newest first; also accepts an array and ignores non-strings.
- `formatRecordingLabel("recording_20261217_14-05-09.mp4", false)` → `"Recording at Dec 17, 14:05"`; with `true` → `"Recording at Dec 17, 2:05 PM"`; invalid → `""`.
- `formatElapsed(0) === "0:00"`, `formatElapsed(65) === "1:05"`, `formatElapsed(3661) === "1:01:01"`, negative/NaN → `"0:00"`.
- `recordModeArgs("fullscreen")` → `[]`, `"region"` → `["-r"]`, `"fullscreen-sound"` → `["-s"]`, `"region-sound"` → `["-sr"]`, unknown/null → `[]` (fresh array each call).

`tests/js/utilities-helpers.test.mjs` assertions:
- `visibleQuickToggles([{ id: "wifi", enabled: true }, { id: "wifi", enabled: true }, { id: "bluetooth", enabled: false }, { id: "bogus", enabled: true }, { id: "vpn", enabled: true }], false)` → `[{ id: "wifi", enabled: true }]`; with `vpnAvailable=true` includes `{ id: "vpn", enabled: true }`; accepts `{ values: [...] }`; null/empty returns `[]`; skips entries with `enabled === false`.
- `formatActiveSince(new Date(2026, 11, 17, 14, 5).getTime(), false) === "Active since 14:05"`; `true` → `"Active since 2:05 PM"`; `0`/`null`/NaN → `""`.
- `limitToasts([{closed:false},{closed:false},{closed:true},{closed:false}], 2)` returns first two open entries (length 2); with max `1` returns first entry; max `0`/NaN treated as `1`; closed preview entries after the last open entry are omitted. Specifically: entries `[A(open), B(closed), C(open), D(open)]`, max 2 → `[A, B, C]` (closed entries before the last counted open entry stay for animation); max 1 → `[A, B]`.

- [ ] **Step 2: Run failing tests**

Run: `node --test tests/js/recorder-format.test.mjs tests/js/utilities-helpers.test.mjs`
Expected: FAIL (missing files).

- [ ] **Step 3: Implement `RecorderFormat.js`**

`.pragma library`. Regex `^recording_(\d{4})(\d{2})(\d{2})_(\d{2})-(\d{2})-(\d{2})\.mp4$`; build `new Date(y, m-1, d, hh, mm, ss)`, verify each component matches the original numbers (rejects overflow such as month 13 / hour 99); accept basename or path? `parseRecordingName` uses the last path segment if `/` present (`String(name).split("/").pop()`). `formatRecordingLabel`: month short names `["Jan","Feb","Mar","Apr","May","Jun","Jul","Aug","Sep","Oct","Nov","Dec"]`; 24h `"HH:mm"`, 12h `h:mm AM/PM` (hour `h = hours % 12 || 12`); returns `""` if invalid. `recordModeArgs` returns new arrays. `formatElapsed`: floor non-negative seconds; `hours > 0 ? h + ":" + pad(m) + ":" + pad(s) : m + ":" + pad(s)`.

- [ ] **Step 4: Implement `UtilitiesHelpers.js`**

`.pragma library`. `visibleQuickToggles`: normalize input via `Array.isArray(rawList) ? rawList : (rawList && rawList.values ? Array.from(rawList.values) : [])`; iterate: skip null/not object, skip `enabled === false || enabled === 0`, id string; skip duplicate ids; skip unknown? Keep any id except skip `"vpn"` when `!vpnAvailable`; return entries `{ id, enabled: true }` (do not hardcode the known-id list here; UI switch ignores unknown ids). `formatActiveSince`: invalid/<=0 returns `""`; Date local; 12h format `h:mm AM/PM`, 24h `HH:mm`; returns `"Active since " + time`. `limitToasts`: keep entries in order, count non-closed (treat missing `closed` as open? Toaster entries have boolean `closed`; use `!entry.closed`), stop once count reaches `max = Math.max(1, Math.floor(Number(maxToasts) || 1))`; include the entry that reached the limit and any trailing closed entries until the next open? Simplify to Caelestia logic: loop and push entries while `count < max` or entry.closed; break when count reaches max and next entry is not closed — concrete algorithm:
```
const out = []; let count = 0;
for (const e of entries || []) {
  if (!e) continue;
  if (!e.closed) {
    if (count >= max) break;
    count++;
    out.push(e);
  } else {
    out.push(e);
  }
}
```
This yields `[A,B,C]` for max 2; `[A,B]` for max 1; trailing closed after limit are skipped because loop breaks at next open? Wait after count reaches max, loop continues and pushes closed entries even after reaching max (until next open triggers break). That matches "closed entries before the next open kept for animation" maybe yields `[A,B,C,D?]`: entries [A(open), B(closed), C(open), D(open)] max 2: A count1 push; B closed push; C count2 push; D open count>=2 break → [A,B,C]. Good. For max1: A count1; B closed push; C open count>=1 break → [A,B]. Good.

- [ ] **Step 5: Run tests and commit**

Run: `node --test tests/js/recorder-format.test.mjs tests/js/utilities-helpers.test.mjs`
Expected: PASS.
```bash
git add quickshell/services/RecorderFormat.js quickshell/services/UtilitiesHelpers.js tests/js/recorder-format.test.mjs tests/js/utilities-helpers.test.mjs
git commit -m "Add recorder and utilities helpers"
```

---

### Task 4: Persisted state singletons and wallpaper playback

**Files:**
- Create: `quickshell/services/WallpaperPlayback.qml`
- Create: `quickshell/services/SidebarState.qml`
- Modify: `quickshell/modules/WallpaperVideo.qml`
- Test: `tests/js/persisted-state.test.mjs`

**Interfaces:**
- Produces: `WallpaperPlayback.playing` (persisted bool default `true`); `SidebarState.expandedNotifs` (persisted `list<string>` default `[]`).
- Consumes: `WallpaperVideo` binds video/GIF playback to `WallpaperPlayback.playing`.

- [ ] **Step 1: Write failing static test**

`tests/js/persisted-state.test.mjs` asserts:
- `WallpaperPlayback.qml` is a `pragma Singleton` using `PersistentProperties` with `reloadableId: "background"` and exposes `playing` default `true`.
- `SidebarState.qml` is a `pragma Singleton` using `PersistentProperties` with `reloadableId: "sidebar"` and `expandedNotifs` default `[]`.
- `WallpaperVideo.qml` references `WallpaperPlayback.playing` for both `Video` (`paused: !WallpaperPlayback.playing`) and `AnimatedImage` (`playing: root.isGif && WallpaperPlayback.playing`) and imports `qs.services`.

- [ ] **Step 2: Run it and verify it fails**

Run: `node --test tests/js/persisted-state.test.mjs`
Expected: FAIL (files missing / bindings absent).

- [ ] **Step 3: Implement the singletons**

`WallpaperPlayback.qml`:
```qml
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root
    property alias playing: props.playing
    PersistentProperties {
        id: props
        property bool playing: true
        reloadableId: "background"
    }
}
```
`SidebarState.qml`: same pattern with `property alias expandedNotifs: props.expandedNotifs`, inner `property list<string> expandedNotifs: []`, `reloadableId: "sidebar"`.

- [ ] **Step 4: Wire `WallpaperVideo.qml`**

Add `import qs.services`. Set `Video { paused: !WallpaperPlayback.playing; ... }` and `AnimatedImage { playing: root.isGif && WallpaperPlayback.playing; ... }` (remove `autoPlay: true` or leave `paused` bind; ensure video starts muted autoPlay with paused bound to `!WallpaperPlayback.playing`).

- [ ] **Step 5: Run tests and commit**

Run: `node --test tests/js/persisted-state.test.mjs`
Expected: PASS.
```bash
git add quickshell/services/WallpaperPlayback.qml quickshell/services/SidebarState.qml quickshell/modules/WallpaperVideo.qml tests/js/persisted-state.test.mjs
git commit -m "Add persisted sidebar and wallpaper playback state"
```

---

### Task 5: Notification grouping pure helpers

**Files:**
- Create: `quickshell/services/NotifGrouping.js`
- Test: `tests/js/notif-grouping.test.mjs`

**Interfaces:**
- Produces:
  - `groupByApp(entries) -> Array<{ app: string, entries: object[] }>`
  - `activeNotifs(entries, appName) -> object[]`
  - `groupUrgency(notifs) -> number`
  - `previewSlice(notifs, expanded, previewNum) -> object[]`
  - `formatAge(ageMins) -> string`
  - `formatTime(timestamp, twelveHour) -> string`
  - `clearTargets(entries, appName, limit = 30) -> object[]`
  - `shouldShowToasterToast({ type, fullscreenActive, mode }) -> bool`

- [ ] **Step 1: Write failing test**

`tests/js/notif-grouping.test.mjs` assertions:
- `groupByApp` skips null/closed entries, preserves newest-first group order, falls back missing/blank `appName` to `"Other"`, groups entries of the same app in order.
- `activeNotifs` returns only open entries of that normalized app (works for `"Other"` matching blank appName; unknown app → `[]`).
- `groupUrgency`: empty → `1`; `[0,1]` → `1`; `[0,2,1]` → `2`; missing/NaN urgency treated as `1`.
- `previewSlice([a(open), b(closed), c(open), d(open)], false, 2)` → `[a, b, c]`; `(…, true, 2)` → all four; previewNum 0 or NaN → `[]`; input not mutated.
- `formatAge(0) === "now"`, `formatAge(0.5) === "now"`, `formatAge(1) === "1m"`, `formatAge(90) === "1h"`, `formatAge(60 * 24 * 2 + 5) === "2d"`, negative/NaN → `"now"`.
- `formatTime(new Date(2026, 11, 17, 14, 5).getTime(), false) === "14:05"`, `true` → `"2:05 PM"`; `(new Date(2026, 11, 17, 0, 5).getTime(), true) === "12:05 AM"`; invalid timestamp → `""`.
- `clearTargets` returns up to `limit` non-closed entries matching the normalized app name, ignoring closed and other apps; default limit 30; limit <= 0/NaN returns `[]`.
- `shouldShowToasterToast`: mode `"off"` → false when fullscreenActive true, true when false; mode `"important"` → true for `"warning"`/`"error"` in fullscreen, false for `"info"`/`"success"`/missing in fullscreen, true for all when not fullscreen; mode `"all"`/unknown → true; missing input object → true.

- [ ] **Step 2: Run failing test**

Run: `node --test tests/js/notif-grouping.test.mjs`
Expected: FAIL.

- [ ] **Step 3: Implement `NotifGrouping.js`**

`.pragma library`. Use internal `groupName(entry) { const name = String(entry && entry.appName != null ? entry.appName : "").trim(); return name || "Other"; }`. `groupByApp`: Map preserving insertion order; iterate entries; skip `!entry || entry.closed`; push into group. Return `Array.from(map, ([app, entries]) => ({ app, entries }))`. `activeNotifs`: filter `entry && !entry.closed && groupName(entry) === target` where target = `String(appName ?? "").trim() || "Other"` (if appName is `"Other"` remain `"Other"`). `groupUrgency`: max of normalized urgency `Number.isFinite(Number(e.urgency)) ? Number(e.urgency) : 1`, default `1`. `previewSlice`: copy/return as described (iterate entries; push; break after pushing when open count reaches limit; if expanded return `notifs.slice()`). `formatAge` as specified (use floor days/hours/minutes). `formatTime`: validate finite `timestamp` and date valid; 24h `HH:mm`; 12h `h:mm AM`/`PM` (hours 0 → 12). `clearTargets`: limit = `Math.floor(Number(limit))`; if `!Number.isFinite(limit) || limit <= 0` return `[]`; filter non-closed matching group; slice(0, limit). `shouldShowToasterToast(opts)`: default `{ type: "info", fullscreenActive: false, mode: "off" }`; if `!opts || typeof opts !== "object"` return true; if `!fullscreenActive || mode === "all" || (mode !== "off" && mode !== "important")` return true; if `mode === "off"` return false; mode important returns `type === "warning" || type === "error"`.

- [ ] **Step 4: Run test and commit**

Run: `node --test tests/js/notif-grouping.test.mjs`
Expected: PASS.
```bash
git add quickshell/services/NotifGrouping.js tests/js/notif-grouping.test.mjs
git commit -m "Add notification grouping helpers"
```

---

### Task 6: Notification storage pure helpers

**Files:**
- Create: `quickshell/services/NotifStorage.js`
- Test: `tests/js/notif-storage.test.mjs`

**Interfaces:**
- Produces:
  - `parsePersisted(text) -> Array<EntryData>` (sanitized, capped at 200, invalid → `[]`)
  - `serializeEntries(entries) -> string` (JSON array of non-closed entries with persisted fields only)
- EntryData fields: `{ time: number, id: string, summary: string, body: string, appIcon: string, appName: string, image: string, expireTimeout: number, urgency: number, resident: boolean, hasActionIcons: boolean, desktopEntry: string, actions: Array<{ identifier: string, text: string }> }`.

- [ ] **Step 1: Write failing test**

`tests/js/notif-storage.test.mjs`: corrupt JSON (`"{"`), non-array JSON (`"{}"`), `null`/empty text → `[]`; valid array with missing fields gets defaults (strings `""`, time finite or `Date.now()`? Tests assert `typeof parsed[0].time === "number" && Number.isFinite(...)`, urgency clamped to integer `0..2`, booleans coerced, actions filtered to objects with string `text` or `identifier`); 250 valid entries are capped to 200 keeping newest/first 200; `serializeEntries` skips `closed: true` entries, strips unknown keys and action `invoke` functions, output parses via `parsePersisted` to equivalent data (round-trip); `serializeEntries` with non-array returns `"[]"`.

- [ ] **Step 2: Run failing test**

Run: `node --test tests/js/notif-storage.test.mjs`
Expected: FAIL.

- [ ] **Step 3: Implement `NotifStorage.js`**

`.pragma library`. `MAX_ENTRIES = 200` internal. `str(v) = v == null ? "" : String(v)`. `sanitizeEntry(raw)`: if not object/null skip; `time = Number(raw.time); if (!Number.isFinite(time) || time <= 0) time = Date.now()`; `urgency = Math.max(0, Math.min(2, Math.round(Number(raw.urgency)) || 0))` careful `Number(undefined)` NaN → use `Number.isFinite(n) ? n : 1` then clamp; `expireTimeout = Number.isFinite(Number(raw.expireTimeout)) && Number(raw.expireTimeout) >= 0 ? Number(raw.expireTimeout) : 0`; booleans `!!raw.X`; actions: accept Array or `.values`, map/filter to `{ identifier: str(a.identifier), text: str(a.text) }` dropping non-objects and entries where both empty. `parsePersisted(text)`: try JSON.parse, ensure Array, map sanitize, filter truthy, slice(0, 200). `serializeEntries(entries)`: normalize list via `Array.isArray(entries) ? entries : []`, filter `e && !e.closed`, map to persisted fields (same as sanitize output fields excluding closed), `JSON.stringify(list)`.

- [ ] **Step 4: Run test and commit**

Run: `node --test tests/js/notif-storage.test.mjs`
Expected: PASS.
```bash
git add quickshell/services/NotifStorage.js tests/js/notif-storage.test.mjs
git commit -m "Add notification storage helpers"
```

---

### Task 7: Notification entry and persistent `Notifs` service

**Files:**
- Create: `quickshell/services/NotifEntry.qml`
- Modify: `quickshell/services/Notifs.qml`
- Test: `tests/js/notif-model.test.mjs`
- Create: `tests/notifs-smoke.sh`

**Interfaces:**
- Consumes: `NotifGrouping.*`, `NotifStorage.*`, `Drawers.current`, `Config.notifications.*`.
- Produces on `NotifEntry`: properties `notification` (live Quickshell Notification or null), `id`, `summary`, `body`, `appIcon`, `appName`, `image`, `desktopEntry`, `hints`, `expireTimeout`, `urgency`, `resident`, `hasActionIcons`, `actions`, `time`, `ageMins`, readonly `timeStr`, `popup`, `closed`, `locks`; methods `dismiss()`, `expire()`, `invokeAction(action)`, `lock(owner)`, `unlock(owner)`, `close()`, `updateAge()`; signal `removalRequested()`.
- Produces on `Notifs`: `entries` (newest-first `NotifEntry` list), `items` (active/non-closed entries), `toasts` (oldest-first entries with `popup`), `count` (active count), `doNotDisturb`, `dismiss(entry)`, `expire(entry)`, `clearAll()`, `removeToast(entry)`, `toggleDoNotDisturb()`, `timeoutSeconds(entry)`, `iconSource`, `urlForPath`, `desktopEntryFor`, `appIconSource`, `imageSource`, IPC target `notifs` (`count`, `list`, `clear`, `isDnd`, `toggleDnd`).

- [ ] **Step 1: Write failing static test**

`tests/js/notif-model.test.mjs` asserts:
- `NotifEntry.qml` is a `QtObject` with properties/methods above, reference-counted `lock(owner)`/`unlock(owner)` using an array/Set, connects to `notification` field changes and `closed`, has an age timer (`updateAge`), and `invokeAction` invokes `action.invoke()` when present and closes when `!resident`.
- `Notifs.qml` imports/uses `NotifStorage` + `NotifEntry` + `Drawers.current !== "sidebar"` popup guard; writes `notifs.json` under `Quickshell.env("HOME") + "/.local/state/isleap-shell/notifs.json"` through a `FileView` (`printErrors: false`), debounces saves (~Timer interval 1000), does not call `setText` when the file is not found on initial load (`FileViewError.FileNotFound`), and restores persisted entries with no live `notification` (`popup: false`).
- `Notifs.toasts` stays oldest-first (`[...entries].reverse()` or equivalent) so existing `Toasts.qml` model order works; `removeToast(entry)` sets `entry.popup = false` and keeps the entry in history (does not call `entry.close()`).
- IPC functions remain `count`, `list`, `clear`, `isDnd`, `toggleDnd`.

- [ ] **Step 2: Run failing test**

Run: `node --test tests/js/notif-model.test.mjs`
Expected: FAIL.

- [ ] **Step 3: Implement `NotifEntry.qml`**

`QtObject` with `id: root`, fields above, defaults. Create from Notifs via `Component { id: entryComp; NotifEntry {} }` and `entryComp.createObject(root, {...})` or `Qt.createQmlObject`; avoid dynamic import issues by defining `Component` in Notifs.qml. In `NotifEntry`:
- `property var locks: []`; `lock(owner)`: if owner not in locks push; `unlock(owner)`: remove; if locks empty and closed call `finish()`; `close()`: if closed return; closed = true; if locks.length === 0 finish(); `finish()`: guard `_finished`; if live `notification` and not `_liveClosed` call `notification.dismiss()` (guard errors with typeof); emit `removalRequested()`. On live `closed` signal: set `_liveClosed = true; close()` (close sets closed and finish without calling dismiss again).
- `dismiss()`: if live notification and typeof `notification.dismiss === "function"` call it (its closed signal closes entry), else `close()`. `expire()`: same with `notification.expire()`, else `close()`.
- `invokeAction(action)`: if action && typeof action.invoke === "function" try `action.invoke()`; then if `!resident` close().
- Live connection: `Connections { target: root.notification; enabled: root.notification !== null; function onSummaryChanged() { ...copy all live fields... } function onClosed() { root._liveClosed = true; root.close(); } ... }` or copy initial fields inside `Component.onCompleted` from `notification` when provided. Actions copied mapping `{ identifier, text, invoke }` where invoke calls `a.invoke()` (bound safely). `hints` copy.
- Age: property `timer`? one Timer inside entry interval 30000 running `!closed` calling `updateAge()`; `updateAge()` computes `Math.max(0, Math.floor((Date.now() - time) / 60000))`; `readonly property string timeStr: NotifGrouping.formatAge(root.ageMins)` (import `"NotifGrouping.js" as NotifGrouping`).
- Restored entry: `notification` null; `actions` have no live invoke (filter in actions array mapping only provided fields); `close()`/`dismiss()` call close.

- [ ] **Step 4: Rewrite `Notifs.qml` coordinator**

Keep under 300 lines (move desktop entry/icon lookup functions either keep existing but compact; if too long, move `desktopEntryFor`/`iconSource`/`urlForPath`/`imageSource`/`appIconSource` into new `services/NotifSources.js` `.pragma library`? These functions use `DesktopEntries`/`Quickshell` QML objects, so keep in `Notifs.qml`; trim comments and keep under 300; current 217 lines + ~80 new = risk; move persistence/entry creation helpers to `NotifEntry`/`NotifStorage`; if over 300, move `urlForPath/iconSource/desktopEntryFor/appIconSource/imageSource` into a new `services/NotifSources.qml` singleton? Those functions reference `Notifs` nothing; can be a `QtObject`/Singleton `NotifSources.qml` with functions; component `NotificationIcon` calls `Notifs.imageSource`; keep Notifs aliases that call `NotifSources.*`. Plan allows creating `quickshell/services/NotifSources.qml` to stay ≤300.)

Structure:
- `NotificationServer` same capabilities as current; `onNotification`: `notification.tracked = true; createEntry(notification, true);`
- `function createEntry(notification, live)`: build data fields from notification (id string from `notification.id` maybe number string, summary, body, appIcon, appName, image, desktopEntry, hints, expireTimeout, urgency, resident, hasActionIcons, time: Date.now(), actions mapping). Create entry with `property notification: live ? notification : null`, `popup: live && !root.doNotDisturb && Drawers.current !== "sidebar"`, `closed: false`. Connect `entry.removalRequested.connect(() => root.removeEntry(entry))`, `entry.closedChanged.connect(root.sync)`? QML `closed` property changed signal auto; use `entry.closedChanged.connect(root.sync)`. Prepend `root.entries = [entry, ...root.entries]; root.sync(); root.scheduleSave();`.
- `sync()`: `root.items = root.entries.filter(e => e && !e.closed); root.toasts = [...root.entries].reverse().filter(e => e && e.popup && !e.closed); root.count = root.items.length;` (`items`/`toasts`/`count` declared `property var`/`property int`). Note `readonly property bool doNotDisturb: Config.notifications.doNotDisturb`.
- `removeEntry(entry)`: `root.entries = root.entries.filter(e => e !== entry); root.sync(); root.scheduleSave();`
- `removeToast(entry)`: if entry entry.popup=false and entry exists -> sync; also for raw? existing only called by ToastCard with entry; if raw ignore.
- `dismiss(entry)`: if entry && typeof entry.dismiss === "function" entry.dismiss(); else raw?.dismiss(); `expire(entry)` similar.
- `clearAll()`: for entries slice call `entry.close()`? Need quick: `root.entries.slice().forEach(e => e.close())`; since close may wait on locks? clear should remove immediately: for restored/live entries call `entry.close()`; entries locked by sidebar rows animate out? Sidebar visible rows lock entries; close waits until row unmounts; clearAll should remove rows -> unmount -> close; but for control center list closed entries excluded from `items` immediately so they vanish from UI; locked entries remain in `entries` until unlocked; okay. Could call `entry.close()` and let locks finish; sidebar close-all sweep also locks. IPC clear fine.
- Popup entry `popup` setter from UI? ToastCard close without dismiss calls `Notifs.removeToast(notification)` -> sets popup false -> sync.
- Persistence: `FileView { id: storage; path: ...; printErrors: false; onLoaded: root.restore(storage.text()); onLoadFailed: (err) => { if (err === FileViewError.FileNotFound) root.loaded = true; else root.loaded = true; } }`; `property bool loaded: false; property bool dirty: false;` `restore(text)`: parse via NotifStorage; for each data: create entry with notification null, popup false, closed false, time, fields; append in order; loaded=true; sync; no save. If `storage.text()` empty/missing not loaded. Save: `Timer { id: saveTimer; interval: 1000; repeat: false; onTriggered: { if (!root.loaded) return; storage.setText(NotifStorage.serializeEntries(root.entries)); root.dirty = false; } }`; `scheduleSave()`: if loaded set dirty=true; saveTimer.restart(). Also call `scheduleSave()` on `entries`/closed changes; e.g. entry.closedChanged -> `root.sync(); root.scheduleSave()`? We'll connect in createEntry: `entry.closedChanged.connect(function(){ root.sync(); root.scheduleSave(); })` and on popup change not persisted. `removeEntry` already saves. On live closed entry closes -> removeEntry removes -> save. Good.
- Keep `timeoutSeconds`, sources functions, IPC unchanged. `desktopEntryFor` etc. read live/entry fields (entry has desktopEntry).

- [ ] **Step 5: Create smoke test and run**

Create `tests/notifs-smoke.sh` using tests/run-shell.sh pattern:
```bash
#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
tests/run-shell.sh <<'EOF'
ipc notifs count | grep -Eq '^[0-9]+$'
ipc notifs isDnd | grep -Eq '^(true|false)$'
EOF
```
(Use bash heredoc in the test script file; that's inside repo script fine. Make executable `chmod +x`.)
Run:
```
node --test tests/js/notif-grouping.test.mjs tests/js/notif-storage.test.mjs tests/js/notif-model.test.mjs
tests/notifs-smoke.sh
tests/qml-smoke.sh
```
Expected: PASS, clean logs (if `NotificationIcon`/`ToastContent` miss a field, fix entry field compatibility rather than editing slice-4 files).
Commit:
```bash
git add quickshell/services/NotifEntry.qml quickshell/services/Notifs.qml tests/js/notif-model.test.mjs tests/notifs-smoke.sh
git commit -m "Persist notifications and expose entry model"
```

---

### Task 8: Utilities components and status toast UI

**Files:**
- Create: `quickshell/modules/drawers/utilities/Utilities.qml`
- Create: `quickshell/modules/drawers/utilities/KeepAwakeCard.qml`
- Create: `quickshell/modules/drawers/utilities/RecorderCard.qml`
- Create: `quickshell/modules/drawers/utilities/RecordingsList.qml`
- Create: `quickshell/modules/drawers/utilities/QuickTogglesCard.qml`
- Create: `quickshell/modules/drawers/utilities/QuickToggleButton.qml`
- Create: `quickshell/modules/drawers/StatusToasts.qml`
- Create: `quickshell/modules/drawers/StatusToastCard.qml`
- Test: `tests/js/utilities-components.test.mjs`

**Interfaces:**
- Consumes: Task 3 helpers (`RecorderFormat`, `UtilitiesHelpers`), Task 4 `WallpaperPlayback`, Task 5 `NotifGrouping`, existing services (`IdleInhibit`, `Recorder`, `Config.general.apps`, `Nmcli`, `Bluetooth`, `Audio`, `Settings`, `Drawers`, `GameMode`, `Vpn`, `Notifs`, `Toaster`, `Hypr`, `Config.utilities.*`).
- Produces:
  - `Utilities { property bool active: false; implicitWidth: 406; implicitHeight }` (card stack, 12 px spacing; loads cards per `Config.utilities.cards.*`; empty message "No utility cards enabled" when all off)
  - `RecordingsList { property bool active: false; function refresh() }`
  - `StatusToasts { props cutoutLeft, cutoutTop, cutoutRight, cutoutBottom, screenFocused, bottomLift; aliases maskX, maskY, maskWidth, maskHeight }` (uses focused-screen and stacking rules; no dependency on DrawerHost).

- [ ] **Step 1: Write failing static component test**

`tests/js/utilities-components.test.mjs` asserts:
- `Utilities.qml` imports cards and checks `Config.utilities.cards.keepAwake`, `.recorder`, `.quickToggles`; spacing 12; `active` prop.
- `KeepAwakeCard.qml` uses `IdleInhibit.inhibitIdle` (switch checked + writes on toggled), coffee icon, texts "Keep awake" / "Preventing sleep mode" / "Normal power management", `Units.twelveHourClock` + `UtilitiesHelpers.formatActiveSince` and `IdleInhibit.inhibitingSince` in an "Active since" chip whose height/opacity animates.
- `RecorderCard.qml` uses `Recorder.running`, `Recorder.paused`, `Recorder.elapsed`, `Recorder.start`, `Recorder.stop`, `Recorder.togglePause`; all four modes mapped through `RecorderFormat.recordModeArgs` or literal args `["-r"]`/`["-s"]`/`["-sr"]`; labels "Screen recorder", "Ready", "Running...", "Paused", "Recording for", "REC", "PAUSED"; uses `RecorderFormat.formatElapsed`.
- `RecordingsList.qml` uses `Config.general.apps.playback`, `Config.general.apps.explorer`, recordings directory `Videos/Recordings`, `recording_*.mp4`, `RecorderFormat.sortRecordingNames`, `RecorderFormat.formatRecordingLabel`, inline delete confirmation state and `rm`/`-f`; refresh triggered when `active` becomes true and when `Recorder.running` becomes false; shows "Recordings", "No recordings found", and collapsed/expanded row counts 3/10.
- `QuickTogglesCard.qml` uses `UtilitiesHelpers.visibleQuickToggles(Config.utilities.quickToggles, Vpn.selectedProvider.length > 0)`; maps ids `wifi`→`Nmcli.wifiEnabled`/`Nmcli.toggleWifi`, `bluetooth`→`Bluetooth.enabled`/`Bluetooth.toggle` (interactive `Bluetooth.available`), `mic`→`Audio.sourceMuted`, `settings`→`Settings.show` (+ `Drawers.close()`), `gameMode`→`GameMode.enabled`/`GameMode.toggle` (interactive `GameMode.available`), `wallpaperPlaying`→`WallpaperPlayback.playing`, `dnd`→`Config.notifications.doNotDisturb`/`Notifs.toggleDoNotDisturb`, `vpn`→`Vpn.connected` + status `needs-auth`/`error` guard/`Vpn.toggle` (interactive `!Vpn.connecting && !Vpn.disconnecting`); two rows via split index and extra row; title "Quick toggles".
- `QuickToggleButton.qml` exposes `icon`, `checked`, `interactive`, `isToggle`, `signal clicked` and animates radius to `Appearance.radii.iconHover` on hover with pressed scale < 1.
- `StatusToastCard.qml` consumes `entry.title`, `entry.message`, `entry.icon`, `entry.type`, `entry.close()`, `entry.lock`/`unlock`; maps success/warning/error/info to `Colors.tertiary_container`/`secondary_container`/`error_container`/`surface_container_high` and matching on-* text colors; includes a `StateLayer` and `MouseArea`.
- `StatusToasts.qml` imports `NotifGrouping` + `UtilitiesHelpers`; filters with `NotifGrouping.shouldShowToasterToast` using `Hypr.focusedMonitor` + `Hypr.hasFullscreenWindow` and `Config.utilities.toasts.fullscreen`; applies `UtilitiesHelpers.limitToasts(... Config.utilities.maxToasts)`; renders only when `screenFocused` and `visibleEntries.length > 0`; bottom position accounts for `cutoutBottom - bottomLift`; exposes mask aliases zeroed when hidden; uses `Colors`, `Anim`.

- [ ] **Step 2: Run failing test**

Run: `node --test tests/js/utilities-components.test.mjs`
Expected: FAIL (files missing).

- [ ] **Step 3: Implement cards**

Use `StyledRect` cards (`radius: Appearance.radii.card`, `color: Colors.surface_container`) with 12–16 px padding, 40 px icon tile, title 14–16 px medium, subtitle 12–13 px `on_surface_variant`, `Anim`/`CAnim` behaviors, `MaterialIcon`, `M3Switch` for keep-awake. Specifics:
- `KeepAwakeCard`: active icon tile `Colors.secondary` bg / `on_secondary` icon; inactive `secondary_container` / `on_secondary_container`; switch `checked: IdleInhibit.inhibitIdle`, `onToggled: checked => IdleInhibit.inhibitIdle = checked`; chip shows `UtilitiesHelpers.formatActiveSince(IdleInhibit.inhibitingSince, Units.twelveHourClock)` with primary bg/on_primary text, expand via `Animated` height/opacity (`implicitHeight` computed including chip height when active).
- `RecorderCard`: icon tile `secondary`/`secondary_container`; status text from `Recorder.paused ? "Paused" : Recorder.running ? "Running..." : "Ready"`; mode menu via local `mode` property (default `"fullscreen"`) and `menuOpen`; button shows current label (`Fullscreen`, `Region`, `Fullscreen with sound`, `Region with sound`) and disabled while `Recorder.running`; on selection call `Recorder.start(RecorderFormat.recordModeArgs(selectedMode))`; stopped state embeds `RecordingsList { id: list; active: root.active }`; running state shows pulsing badge (error bg for REC, tertiary for PAUSED, opacity pulse via `SequentialAnimation` / `Anim`), elapsed text, pause/play button calling `Recorder.togglePause()`, stop button calling `Recorder.stop()`; Connections on `Recorder.runningChanged`: when false call `list.refresh()`.
- `RecordingsList`: `property bool active: false`, `property bool expanded: false`, `property string pendingDelete: ""`, `property var recordings: []`, `readonly property string dir: Quickshell.env("HOME") + "/Videos/Recordings"`; `Process` `command: ["find", root.dir, "-maxdepth", "1", "-type", "f", "-name", "recording_*.mp4", "-printf", "%f\\n"]`, `StdioCollector`; parse output with `RecorderFormat.sortRecordingNames`, map to `{ name, path: root.dir + "/" + name, label: RecorderFormat.formatRecordingLabel(name, Units.twelveHourClock) }`; `refresh()` starts process if `active`; `onActiveChanged` refresh when active; Connections on `Recorder.running` when becomes false refresh (if active); header row "Recordings" + unfold icon toggles `expanded`; ListView height shows 3 or 10 rows (`rowHeight` ~32) with clip and ScrollBar; row label + play (`Quickshell.execDetached([...(Config.general.apps.playback || []), path])`), folder (`[...(Config.general.apps.explorer || []), dir]`), delete (sets pendingDelete, shows inline Cancel/Delete controls for that row; 4 s Timer resets; Delete runs `Process { command: ["rm", "-f", "--", path] }` then refresh); empty state "No recordings found".
- `QuickTogglesCard` + `QuickToggleButton`: `visibleToggles` readonly computed via `UtilitiesHelpers.visibleQuickToggles(Config.utilities.quickToggles, Vpn.selectedProvider.length > 0)`; `row1` slice 0..ceil(n/2), `row2` remainder when n > 6 (or split ceil(n/2) always and visible second row when n > 6? Follow Caelestia: `splitIndex = Math.ceil(n/2)`; row1 = needExtraRow ? slice(0, splitIndex) : all; row2 = needExtraRow ? slice(splitIndex) : []). Each delegate `QuickToggleButton` with `checked`/click switch on id:
  - wifi: `checked: Nmcli.wifiEnabled`, click `Nmcli.toggleWifi()`
  - bluetooth: `checked: Bluetooth.enabled`, interactive `Bluetooth.available`, click `Bluetooth.toggle()`
  - mic: `checked: Audio.sourceAvailable && !Audio.sourceMuted`, click `if (Audio.source && Audio.source.audio) Audio.source.audio.muted = !Audio.sourceMuted`
  - settings: `isToggle: false`, click `Drawers.close(); Settings.show()`
  - gameMode: `checked: GameMode.enabled`, interactive `GameMode.available`, click `GameMode.toggle()`
  - wallpaperPlaying: `checked: WallpaperPlayback.playing`, click `WallpaperPlayback.playing = !WallpaperPlayback.playing`
  - dnd: `checked: Config.notifications.doNotDisturb`, click `Notifs.toggleDoNotDisturb()`
  - vpn: `checked: Vpn.connected && Vpn.status.state !== "needs-auth" && Vpn.status.state !== "error"`, interactive `!Vpn.connecting && !Vpn.disconnecting`, click `Vpn.toggle()`
  Unknown ids render nothing/disabled. `QuickToggleButton` 44 px circle (or 40), active `primary_container`/`on_primary_container`, inactive `surface_container_highest`/`on_surface_variant`, hover radius `Appearance.radii.iconHover` via `Behavior on radius { Anim { type: Anim.DefaultEffects } }`, pressed `scale: 0.95`.

- [ ] **Step 4: Implement `StatusToastCard.qml` and `StatusToasts.qml`**

`StatusToastCard`: `required property var entry`; rounded `StyledRect` radius `Appearance.radii.medium` with `border.width: 1`, border color `Qt.alpha(<type color>, 0.3)`; colors: success `tertiary_container`/`on_tertiary_container`/border `tertiary`; warning `secondary_container`/`on_secondary_container`/border `secondary`; error `error_container`/`on_error_container`/border `error`; info `surface_container_high`/`on_surface`/`on_surface_variant`/border `outline_variant`; icon tile 40×40 rounded with MaterialIcon `entry.icon` (fallback per type or "info"); title + message `Text` elided, `textFormat` plain; HoverHandler: onHoveredChanged if hovered `entry.lock(root)` else `entry.unlock(root)` (guard methods exist); MouseArea click `entry.close()`; `Component.onDestruction` unlock if locked.

`StatusToasts`: full-screen `Item` with cutout props + `screenFocused` + `bottomLift`; `readonly property bool fullscreenActive: Hypr.hasFullscreenWindow(Hypr.focusedMonitor)`; `visibleEntries`: map `Toaster.toasts || []` through `NotifGrouping.shouldShowToasterToast({ type: entry.type, fullscreenActive, mode: Config.utilities.toasts.fullscreen })`, then `UtilitiesHelpers.limitToasts(filtered, Config.utilities.maxToasts)`; `panelWidth: Math.min(406, Math.max(0, cutoutRight - cutoutLeft - 24))`; `bottomY: cutoutBottom - 12 - Math.max(0, bottomLift)`; ListView with model `visibleEntries`, `verticalLayoutDirection: ListView.BottomToTop`, spacing 8, interactive false, clip false, delegate `StatusToastCard { width: list.width; entry: modelData }`; animate add/move with `Anim`; compute list height `Math.min(Math.max(0, bottomY - cutoutTop), contentHeight)` (contentHeight may be 0 on first frame; use `implicitHeight` binding) positioned `x: cutoutRight - 12 - panelWidth`, `y: bottomY - height`; `showing: screenFocused && visibleEntries.length > 0 && panelWidth > 0 && height > 0`; mask aliases: `maskX: showing ? list.x : 0`, `maskY: showing ? list.y : 0`, `maskWidth: showing ? list.width : 0`, `maskHeight: showing ? list.height : 0`.

- [ ] **Step 5: Run test and commit**

Run: `node --test tests/js/utilities-helpers.test.mjs tests/js/utilities-components.test.mjs`
Expected: PASS.
```bash
git add quickshell/modules/drawers/utilities/Utilities.qml quickshell/modules/drawers/utilities/KeepAwakeCard.qml quickshell/modules/drawers/utilities/RecorderCard.qml quickshell/modules/drawers/utilities/RecordingsList.qml quickshell/modules/drawers/utilities/QuickTogglesCard.qml quickshell/modules/drawers/utilities/QuickToggleButton.qml quickshell/modules/drawers/StatusToasts.qml quickshell/modules/drawers/StatusToastCard.qml tests/js/utilities-components.test.mjs
git commit -m "Add utilities cards and status toast components"
```

---

### Task 9: Sidebar notification components

**Files:**
- Create: `quickshell/modules/drawers/sidebar/Sidebar.qml`
- Create: `quickshell/modules/drawers/sidebar/SidebarEmpty.qml`
- Create: `quickshell/modules/drawers/sidebar/NotifGroupCard.qml`
- Create: `quickshell/modules/drawers/sidebar/NotifRow.qml`
- Create: `quickshell/modules/drawers/sidebar/NotifActionRow.qml`
- Test: `tests/js/sidebar-components.test.mjs`

**Interfaces:**
- Consumes: `Notifs.entries`/`clearAll`, `NotifGrouping.*`, `SidebarState.expandedNotifs`, `NotificationIcon`, `Config.notifications.{groupPreviewNum, expandThreshold, clearThreshold}`, `Config.paths.noNotifsPic`.
- Produces: `Sidebar { property bool active: false; implicitWidth: 406? }` (content fills parent; component width applied by drawer), child components as listed.

- [ ] **Step 1: Write failing static test**

`tests/js/sidebar-components.test.mjs` asserts:
- `Sidebar.qml` computes groups via `NotifGrouping.groupByApp(Notifs.entries)`, header with active count and "Notifications"/"notifications", uses `NotifGrouping.formatAge` or `entry.timeStr`, empty state when no active notifications, a `ListView`/`Repeater` of `NotifGroupCard { appName: ... }`, clear-all button using batched close timer (30 per 15 ms pattern) and `active` prop; imports `qs.services`, `qs.config`, `qs.components`.
- `SidebarEmpty.qml` handles `Config.paths.noNotifsPic` (resolves `~` with `Quickshell.env("HOME")`, tries `Image` for absolute/`file://` paths with fallback when status !== Ready) and falls back to `MaterialIcon` "notifications_none"; text "All up to date!".
- `NotifGroupCard.qml` takes `required property string appName`, reads `NotifGrouping.activeNotifs(Notifs.entries, appName)`, `groupUrgency`, uses `Config.notifications.groupPreviewNum` via `NotifGrouping.previewSlice`, `Config.notifications.expandThreshold` for drag expand, `Config.notifications.clearThreshold` for swipe clear, `SidebarState.expandedNotifs` for persisted expanded app groups (pruning app names from the persisted list once a group has no remaining notifications), `NotifGrouping.clearTargets` for clearing batches, `NotificationIcon` avatar, count pill with rotating `expand_more`, right-click toggles expand, middle-click clears group, horizontal swipe clears group.
- `NotifRow.qml` takes `required property var entry`, `property bool detailed: false`; locks/unlocks entry while mounted (`Component.onCompleted`/`Component.onDestruction`); collapsed shows summary + single-line body preview; detailed renders wrapped body (markdown heuristic `/[<*_`#\[\]]/` / `Text.MarkdownText`), handles `onLinkActivated` via `Qt.openUrlExternally`, shows `entry.timeStr`, includes `NotifActionRow`, middle-click closes entry.
- `NotifActionRow.qml` takes `required property var entry`, filters actions with identifier !== "default", renders close + application action buttons calling `entry.invokeAction(action)`, copy-body button writing `Quickshell.clipboardText = entry.body` with temporary icon feedback, uses `StateLayer`/`MouseArea`.
- No component imports `NotifRules` or references slice-4 `openHover`.

- [ ] **Step 2: Run failing test**

Run: `node --test tests/js/sidebar-components.test.mjs`
Expected: FAIL.

- [ ] **Step 3: Implement sidebar components**

`Sidebar.qml`: `Item` with `property bool active: false`; ColumnLayout anchors.fill; header row: count `Text` (visible/animated when count > 0, style count + label) and label `"Notifications"` (or "notifications" when count>0) in `outline`; empty state `SidebarEmpty { visible: root.count === 0 }` centered; Flickable/ListView filling remaining height, `clip: true`, `spacing: 8`, model `NotifGrouping.groupByApp(Notifs.entries)`, delegate `NotifGroupCard { Layout.fillWidth: true; appName: modelData.app }`? For ListView delegate use `width: list.width`, wrap in Item with implicitHeight from card; attach `ScrollBar { flickable: list; ... }`; clear-all floating button bottom-right (44 px circle `surface_container_highest`/outlined elevation-ish, icon "clear_all", visible when count > 0, click starts `clearTimer` which every 15 ms calls `NotifGrouping.clearTargets(Notifs.entries, currentGroupApp, 30)` for first app in groups, closes those entries; stops when no open entries; interval adapts to active count like `Math.max(15, Math.min(80, 70 - 12 * Math.log(Math.max(1, count))))`). `count = NotifGrouping.groupByApp(Notifs.entries).reduce((sum, g) => sum + g.entries.length, 0)` (or `Notifs.count`; use `Notifs.count` for active count—restored entries count too? Notifs.items = active entries incl. restored; Notifs.count works. Grouping `activeNotifs` filters closed; use Notifs.count).
`NotifGroupCard.qml`: root `StyledRect` or Item with inner `StyledRect`? Needs drag movements; root Item with `readonly property var notifs: NotifGrouping.activeNotifs(Notifs.entries, root.appName)`, `readonly property int urgency: NotifGrouping.groupUrgency(root.notifs)`, `readonly property bool critical: root.urgency === NotificationUrgency.Critical`, `readonly property bool expanded: SidebarState.expandedNotifs.indexOf(root.appName) !== -1`, `readonly property var preview: NotifGrouping.previewSlice(root.notifs, root.expanded, Config.notifications.groupPreviewNum)`, `readonly property string latestTime: root.notifs.length > 0 ? root.notifs[0].timeStr : ""`; backgroundColor critical ? Colors.secondary_container : Colors.surface_container_high; radius `Appearance.radii.card`; MouseArea `drag.target: root`? Need drag axis and swipe: use `DragHandler` + property `dragStartX` like ToastCard or MouseArea acceptedButtons Left|Right|Middle with `drag.target`, `drag.axis: Drag.XAxis`; onPressed record startY, button right toggles expand, middle clears group (start clearTimer batching `NotifGrouping.clearTargets(Notifs.entries, appName, 30)` every 15 ms); onPositionChanged vertical diff > expandThreshold toggles expanded; onReleased if abs(x) < width * clearThreshold snap back (Behavior on x back to 0) else clear group (animate out/close targets then reset x? simply `root.clearGroup()` and set x=0). Right-click toggle expand via function `toggleExpand(expand)`: modify SidebarState.expandedNotifs array copy (`const next = [...SidebarState.expandedNotifs]; if (expand) ... else filter; SidebarState.expandedNotifs = next`). Header row with NotificationIcon diameter 42 fed latest entry, app name label (on_surface_variant small), latest timeStr outline, count pill (error bg if critical else surface_container_highest) containing count + MaterialIcon expand_more rotated 180 when expanded (Behavior Anim); inner Repeater/Column of `NotifRow { entry: modelData; detailed: root.expanded }` (import `qs.components`) for preview; height implicit column height + padding 12; Animate `Behavior on implicitHeight { Anim { type: Anim.DefaultSpatial } }`. Note `previewSlice` returns closed entries for animation; NotifRow keyed by entry object.
`NotifRow.qml`: locks entry; compact: Row/Column summary (on_surface) + inline body preview `elide: Text.ElideRight` color outline/on_surface_variant; detailed: body text `Text.MarkdownText` if regex matches body markers else `Text.PlainText`, `onLinkActivated: link => { Qt.openUrlExternally(link); Drawers.close(); }`, timeStr small outline, `NotifActionRow { entry: root.entry }`; MouseArea acceptedButtons MiddleButton/LeftButton? Middle click `entry.close()`; root background changed when detailed (`surface_container` with radius 16 maybe like Caelestia Notif expanded uses surfaceContainerHigh); state colors for critical.
`NotifActionRow.qml`: RowLayout/Flow of pill buttons: close icon "close" calling `entry.close()`; Repeater model actions filtered; copy button (icon toggles "content_copy"→"inventory" for 3s) writing clipboard; StyledRect pills with surface_container_highest/on_surface_variant, StateLayer, MouseArea.

- [ ] **Step 4: Run test and commit**

Run: `node --test tests/js/sidebar-components.test.mjs`
Expected: PASS.
```bash
git add quickshell/modules/drawers/sidebar/Sidebar.qml quickshell/modules/drawers/sidebar/SidebarEmpty.qml quickshell/modules/drawers/sidebar/NotifGroupCard.qml quickshell/modules/drawers/sidebar/NotifRow.qml quickshell/modules/drawers/sidebar/NotifActionRow.qml tests/js/sidebar-components.test.mjs
git commit -m "Add grouped notification sidebar components"
```

---

### Task 10: Utilities drawer, status toasts and drawer plumbing

**Files:**
- Create: `quickshell/modules/drawers/UtilitiesDrawer.qml`
- Create: `quickshell/modules/drawers/SidebarUtilitiesSensors.qml`
- Modify: `quickshell/services/Drawers.qml`
- Modify: `quickshell/modules/drawers/DrawerHost.qml`
- Modify: `quickshell/modules/frame/Frame.qml`
- Modify: `quickshell/modules/drawers/Toasts.qml`
- Modify: `scripts/isleap_lib/core.py`
- Modify: `tests/js/legacy-cleanup.test.mjs`
- Create: `tests/js/drawer-wiring.test.mjs`
- Create: `tests/sidebar-utilities-smoke.sh`

**Interfaces:**
- Consumes: Task 8 components (`Utilities`, `StatusToasts`), existing `Drawers`/`DrawerHost`/`Frame`/`Toasts`.
- Produces:
  - `Drawers.names` includes `"sidebar"`, `"utilities"`; `Drawers.sidebarWidth === 430`, `Drawers.utilitiesWidth === 430`; `sidebarProgress`, `utilitiesProgress`, `sidebarOpen`, `utilitiesOpen`; guards/auto-close on `Config.sidebar.enabled`/`Config.utilities.enabled`.
  - `UtilitiesDrawer { props cutoutLeft, cutoutTop, cutoutRight, cutoutBottom, progress, active, screenName; aliases maskX, maskY, maskWidth, maskHeight; property real areaHeight; property bool contentHovered }`
  - `SidebarUtilitiesSensors { props cutoutX/Y/Right/Bottom/Width/Height/edgeBottom/edgeRight; screenName; utilitiesContentHovered; optional sidebarContentHovered default false }`
  - `Toasts` gains `property real bottomLift: 0` used for bottom-aligned positions.
  - `DrawerHost` exposes mask aliases `utilitiesMaskX/Y/Width/Height` and `statusToastsMaskX/Y/Width/Height`.

- [ ] **Step 1: Write failing wiring test**

`tests/js/drawer-wiring.test.mjs` asserts:
- `Drawers.qml` names array equals `["launcher", "dashboard", "controlcenter", "power", "sidebar", "utilities"]`; defines `sidebarWidth`/`utilitiesWidth` 430, progress properties with behaviors, `sidebarOpen`/`utilitiesOpen`, enabled guards in `toggle`/`openOn` (`Config.sidebar.enabled`, `Config.utilities.enabled`), and `Connections` closing open sidebar/utilities when disabled.
- `scripts/isleap_lib/core.py` `DRAWERS` list includes `"sidebar"` and `"utilities"`.
- `UtilitiesDrawer.qml` uses `Drawers.utilitiesProgress`/`Config`, imports `qs.components`, `qs.config`, `qs.services`, `qs.modules.drawers.utilities`, contains shape/flares (two `Flare` instances), clips content, bottom-right anchored (`cutoutBottom`, `cutoutRight`), exposes mask aliases zeroed when hidden, and exposes `areaHeight` and `contentHovered` (`HoverHandler`).
- `DrawerHost.qml` includes `UtilitiesDrawer`, `StatusToasts`, `SidebarUtilitiesSensors`, passes cutout geometry, passes `bottomLift` = utilities area height plus bottom-right notification stack height to `StatusToasts`, passes `bottomLift` to `Toasts` only when `notifications.position` is bottom-right and utilities open, exposes utilities/status mask aliases, and reserves the utilities corner from launcher hover/drag width (`Math.min(Drawers.utilitiesWidth, root.cutoutWidth)` when `Config.utilities.enabled && Config.utilities.showOnHover && Config.bar.edge !== "bottom"`).
- `Toasts.qml` has `property real bottomLift: 0`, applies it to bottom-aligned `drawerY`/`drawerBottom`/mask/flare positions, and still works when `bottomLift === 0`.
- `Frame.qml` mask includes Regions bound to `drawerHost.utilitiesMask*` and `drawerHost.statusToastsMask*`.
- `SidebarUtilitiesSensors.qml` has utilities hover sensor on bottom-right frame strip (`cutoutRight - Math.min(Drawers.utilitiesWidth, cutoutWidth)`, `cutoutBottom`), enabled when `Config.utilities.enabled && Config.utilities.showOnHover && Config.bar.edge !== "bottom"`, uses `Config.drawers.hoverDelayMs` hover timer, calls `Drawers.openOn("utilities", screenName)` only when `Drawers.current === ""`, tracks hover-opened origin and auto-closes after pointer leaves sensor/content grace timer (~200 ms), explicit opens stay pinned.
- `legacy-cleanup.test.mjs` expectation updated to new names array.

- [ ] **Step 2: Run failing test**

Run: `node --test tests/js/drawer-wiring.test.mjs tests/js/legacy-cleanup.test.mjs`
Expected: FAIL.

- [ ] **Step 3: Update `Drawers.qml` and `core.py`**

Add constants/names/progress/guards exactly as in spec. Behavior pattern same as existing progress properties (`NumberAnimation { duration: Appearance.anim.defaultSpatial; easing.type: Easing.BezierSpline; easing.bezierCurve: Appearance.anim.defaultSpatialCurve }`). `toggle`/`openOn`: reject when `(name === "sidebar" && !Config.sidebar.enabled) || (name === "utilities" && !Config.utilities.enabled)`; add `Connections { target: Config.sidebar; function onEnabledChanged() { if (!Config.sidebar.enabled && root.current === "sidebar") root.close(); } }` and similarly utilities. `core.py` `DRAWERS = ["launcher", "dashboard", "controlcenter", "power", "sidebar", "utilities"]`.

- [ ] **Step 4: Implement `UtilitiesDrawer.qml`**

Props: `property real cutoutLeft: 0`, `cutoutTop: 0`, `cutoutRight: 0`, `cutoutBottom: 0`, `property real progress: 0`, `property bool active: false`, `property string screenName: ""`. `readonly property real contentPadding: 12`; `readonly property real fullWidth: Math.min(Drawers.utilitiesWidth, Math.max(0, root.cutoutRight - root.cutoutLeft))`; content `Utilities { id: content; active: root.active; width: Math.max(0, root.fullWidth - root.contentPadding * 2) }`; `readonly property real fullHeight: content.implicitHeight + root.contentPadding * 2`; `readonly property real areaHeight: root.fullHeight * Math.max(0, Math.min(1, root.progress))`; `readonly property real areaX: root.cutoutRight - root.fullWidth`; `readonly property real areaY: root.cutoutBottom - root.areaHeight`; `readonly property real cornerRadius: Math.min(Appearance.radii.drawer, root.fullWidth / 2, root.areaHeight)`; `visible: root.areaHeight > 0.001 && root.fullWidth > 0.01`; `readonly property bool contentHovered: hoverHandler.hovered`; the `HoverHandler { id: hoverHandler; enabled: root.active }` lives inside the content clip / `Utilities` area (not on the full-screen root item, otherwise it would report hover anywhere on screen). Background: `Shape` `anchors.fill: parent` with `ShapePath { fillColor: Colors.surface; PathSvg { path: ... } }` path rounded top-left free corner, square bottom/right merging frame:
`M (x0+r) y0 L x1 y0 L x1 cutoutBottom L x0 cutoutBottom L x0 (y0+r) A r r 0 0 1 (x0+r) y0 Z` where x0 = areaX, x1 = cutoutRight, y0 = areaY, bottom = cutoutBottom. Two `Flare`s: bottom-left junction `{ fillCorner: "bottomRight"; x: areaX - radius + 1; y: cutoutBottom - radius + 1; scale: progress }` and top-right junction `{ fillCorner: "bottomRight"; x: cutoutRight - radius + 1; y: areaY - radius + 1; scale: progress }`; visible when `progress > 0.001 && areaHeight > 0.01`. Content clip `Item { x: areaX; y: areaY; width: fullWidth; height: areaHeight; clip: true; opacity: Math.min(1, Math.max(0, progress)); Utilities { ... } }` positioned inside with `anchors.right: parent.right; anchors.bottom: parent.bottom; anchors.margins: 12`? Be careful `Utilities` declared once; use inside clip with `x: root.contentPadding; y: parent.height - height - root.contentPadding; width: ...`; bind height implicitHeight. Mask aliases returning 0 unless visible/progress > 0.0001:
`maskX: visible ? areaX : 0` etc. (only when `root.visible` maybe `progress > 0.0001`).

- [ ] **Step 5: Implement `SidebarUtilitiesSensors.qml` (utilities sensor only for this task; sidebar sensors added Task 11)**

Props: cutout geometry + edgeBottom/edgeRight + `screenName`, `property bool utilitiesContentHovered: false`, `property bool sidebarContentHovered: false` (unused until Task 11). `readonly property bool utilitiesHoverSensorEnabled: Config.utilities.enabled && Config.utilities.showOnHover && Config.bar.edge !== "bottom"` and `cornerWidth: Math.min(Drawers.utilitiesWidth, Math.max(0, root.cutoutWidth))`. Hover sensor Item x = cutoutRight - cornerWidth, y = cutoutBottom, width = cornerWidth, height = Math.max(1, edgeBottom), visible/enabled sensorEnabled; HoverHandler starts/stops `utilitiesHoverTimer` (`interval: Math.max(0, Config.drawers.hoverDelayMs)`); on timeout if sensor enabled && Drawers.current === "" → `root.hoverOpened = true; Drawers.openOn("utilities", root.screenName)`. Auto-close: properties `property bool utilitiesHoverOpened: false`, `Timer { id: utilitiesCloseTimer; interval: 200; repeat: false; onTriggered: if (root.utilitiesHoverOpened && Drawers.current === "utilities" && root.isTargetScreen() && !utilitiesHover.hovered && !root.utilitiesContentHovered) Drawers.close() }`. Watch `utilitiesHover.hovered` and `utilitiesContentHovered` changes: when hover-opened drawer is current and both false restart close timer else stop. Watch `Drawers.current`: when current changes to something other than `"utilities"` clear `utilitiesHoverOpened`; also if `"utilities"` opens and `utilitiesHoverOpened` is false it was explicit → never auto-close. `function isTargetScreen(): bool { return Drawers.targetScreen === "" || Drawers.targetScreen === root.screenName }`. Also stop hover timer when disabled/hovered false.

- [ ] **Step 6: Modify `Toasts.qml` bottomLift**

Add `property real bottomLift: 0`. Replace bottom-aligned anchors: `readonly property real bottomEdge: root.cutoutBottom - (root.alignTop ? 0 : Math.max(0, root.bottomLift))`; `drawerY: alignTop ? cutoutTop : bottomEdge - panelHeight`; `drawerBottom: alignTop ? cutoutTop + panelHeight : bottomEdge`; maskY for bottom uses `Math.max(cutoutTop, bottomEdge - targetHeight - flareSize)`; maskHeight clamp `Math.max(0, bottomEdge - maskY)`; bottom-aligned flares: for bottom-right `flareA` y uses `bottomEdge - R + 1` only when `bottomLift === 0`? If lifted, bottom edge meets utilities surface; hide flareA (`visible` add `&& (root.alignTop || root.bottomLift <= 0.01)` for bottom flares); flareB stays at top-right/lift top junction `drawerY - R + 1` (existing formula uses drawerY so automatically moves). For bottom-left similar. Ensure mask when lifted includes only panel; fine. Keep top positions unaffected by bottomLift.

- [ ] **Step 7: Wire `DrawerHost.qml` and `Frame.qml`**

In DrawerHost:
- Add `readonly property real utilitiesProgress: root.isTarget ? Drawers.utilitiesProgress : 0`.
- Launcher corner: `readonly property real launcherCornerWidth: Config.utilities.enabled && Config.utilities.showOnHover && Config.bar.edge !== "bottom" ? Math.min(Drawers.utilitiesWidth, root.cutoutWidth) : 0`; launcherHoverSensor.width: `Math.max(0, root.cutoutWidth - root.launcherCornerWidth)` (its x stays cutoutX; if launcher centered, maybe better sensor covers left segment; as settled).
- Add `UtilitiesDrawer { id: utilitiesDrawer; cutoutLeft: root.cutoutX; cutoutTop: root.cutoutY; cutoutRight: root.cutoutRight; cutoutBottom: root.cutoutBottom; progress: root.utilitiesProgress; active: root.isTarget && Drawers.current === "utilities"; screenName: root.screenName }`.
- Add mask aliases for utilities from utilitiesDrawer.
- Update `Toasts`: `bottomLift: (root.notificationsBottomRight && utilitiesDrawer.areaHeight > 0) ? utilitiesDrawer.areaHeight : 0` where `notificationsBottomRight: (Config.notifications.position || "").indexOf("bottom") !== -1 && (Config.notifications.position || "").indexOf("right") !== -1`.
- Add `StatusToasts { id: statusToasts; cutoutLeft: root.cutoutX; cutoutTop: root.cutoutY; cutoutRight: root.cutoutRight; cutoutBottom: root.cutoutBottom; screenFocused: root.screenFocused; bottomLift: utilitiesDrawer.areaHeight + (root.notificationsBottomRight && toasts.showing ? toasts.panelHeight + 12 : 0) }`; expose status mask aliases.
- Add `SidebarUtilitiesSensors { cutout...; edgeBottom: root.edgeBottom; edgeRight: root.edgeRight; screenName: root.screenName; utilitiesContentHovered: utilitiesDrawer.contentHovered }`.
In Frame mask add:
```qml
Region { x: Math.round(drawerHost.utilitiesMaskX); y: Math.round(drawerHost.utilitiesMaskY); width: Math.round(drawerHost.utilitiesMaskWidth); height: Math.round(drawerHost.utilitiesMaskHeight) }
Region { x: Math.round(drawerHost.statusToastsMaskX); y: Math.round(drawerHost.statusToastsMaskY); width: Math.round(drawerHost.statusToastsMaskWidth); height: Math.round(drawerHost.statusToastsMaskHeight) }
```

- [ ] **Step 8: Update legacy test, add smoke test, run and commit**

Update `tests/js/legacy-cleanup.test.mjs` names regex to new six-name list. Create `tests/sidebar-utilities-smoke.sh` (executable):
```bash
#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
tests/run-shell.sh <<'EOF'
ipc drawers list | tr ',' '\n' | grep -qx utilities
ipc drawers list | tr ',' '\n' | grep -qx sidebar
ipc drawers open utilities
[ "$(ipc drawers isOpen utilities)" = "true" ]
ipc drawers close
[ "$(ipc drawers isOpen utilities)" = "false" ]
ipc toaster info "Test" "Hello" "info"
sleep 0.2
[ "$(ipc toaster count)" -ge 1 ]
ipc toaster clear
EOF
```
Run:
```
node --test tests/js/drawer-wiring.test.mjs tests/js/utilities-components.test.mjs tests/js/legacy-cleanup.test.mjs
tests/sidebar-utilities-smoke.sh
tests/qml-smoke.sh
```
Expected: all pass, clean logs. If DrawerHost grows over ~300 lines, split the added block cleanly without touching existing drawer logic.
Commit:
```bash
git add quickshell/modules/drawers/UtilitiesDrawer.qml quickshell/modules/drawers/SidebarUtilitiesSensors.qml quickshell/services/Drawers.qml quickshell/modules/drawers/DrawerHost.qml quickshell/modules/frame/Frame.qml quickshell/modules/drawers/Toasts.qml scripts/isleap_lib/core.py tests/js/legacy-cleanup.test.mjs tests/js/drawer-wiring.test.mjs tests/sidebar-utilities-smoke.sh
git commit -m "Wire utilities drawer, status toasts and drawer state"
```

---

### Task 11: Sidebar drawer, full-height geometry and hover/drag sensors

**Files:**
- Create: `quickshell/modules/drawers/SidebarDrawer.qml`
- Modify: `quickshell/modules/frame/Frame.qml`
- Modify: `quickshell/modules/drawers/DrawerHost.qml`
- Modify: `quickshell/modules/drawers/SidebarUtilitiesSensors.qml`
- Modify: `tests/js/drawer-wiring.test.mjs`
- Modify: `tests/sidebar-utilities-smoke.sh`

**Interfaces:**
- Consumes: Task 9 `Sidebar`, Task 10 drawer plumbing/sensors/StatusToasts.
- Produces: `SidebarDrawer { props cutoutX/Y/Right/Bottom; progress; active; contentHovered }`; right-edge cutout inset uses `Drawers.sidebarWidth * Drawers.sidebarProgress`; sidebar sensors in `SidebarUtilitiesSensors`.

- [ ] **Step 1: Extend failing wiring test and smoke script**

Add assertions to `tests/js/drawer-wiring.test.mjs`:
- `Frame.qml` includes `Drawers.sidebarWidth * Drawers.sidebarProgress` in right inset along with existing control center inset (only when drawer on that screen), cutout width subtracts both.
- `DrawerHost.qml` defines sidebar inset/progress (`Drawers.sidebarWidth * Drawers.sidebarProgress`), `cutoutRight` subtracts sidebar inset in addition to control center inset, includes `SidebarDrawer`, passes sidebar content hover to sensors.
- `SidebarDrawer.qml` imports `qs.modules.drawers.sidebar`, uses `Drawers.sidebarWidth`, content padding 12, `surface_container` card radius `Appearance.radii.card` filling `cutoutHeight - 2 * padding`, clip width based on `sidebarWidth * progress - 2 * padding`, right-aligned content inside clip, active prop passed to `Sidebar { active: ... }`, exposes `contentHovered` HoverHandler.
- `SidebarUtilitiesSensors.qml` includes sidebar hover strip (`x: cutoutRight`, `y: cutoutY`, `width: Math.max(1, edgeRight)`, `height: Math.min(cutoutHeight, Math.max(Config.sidebar.minHoverThreshold, 200))`), enabled `Config.sidebar.enabled && Config.sidebar.showOnHover && Config.bar.edge !== "right"`, opens after `Config.drawers.hoverDelayMs` only when `Drawers.current === ""` calling `Drawers.openOn("sidebar", screenName)`, hover-origin auto-close grace timer when pointer leaves sensor/content, and drag gesture when `!Config.sidebar.showOnHover` using `Config.sidebar.dragThreshold` to open left-drag / close right-drag on target screen when enabled/bar edge !== "right".

Extend `tests/sidebar-utilities-smoke.sh` with:
```
ipc drawers open sidebar
[ "$(ipc drawers isOpen sidebar)" = "true" ]
ipc drawers close
[ "$(ipc drawers isOpen sidebar)" = "false" ]
ipc drawers toggle sidebar
[ "$(ipc drawers isOpen sidebar)" = "true" ]
ipc drawers close
```

- [ ] **Step 2: Run failing tests**

Run: `node --test tests/js/drawer-wiring.test.mjs` and `tests/sidebar-utilities-smoke.sh`
Expected: FAIL (sidebar sensor/render missing).

- [ ] **Step 3: Implement `SidebarDrawer.qml` and wire geometry**

`SidebarDrawer.qml`:
Props `cutoutX`, `cutoutY`, `cutoutRight`, `cutoutBottom`, `progress`, `active`. `readonly property real contentPadding: 12`; `readonly property real sidebarWidth: Drawers.sidebarWidth`; `readonly property real areaWidth: Math.max(0, root.sidebarWidth * Math.max(0, Math.min(1, root.progress)))`; `readonly property real fullContentWidth: Math.max(0, root.sidebarWidth - root.contentPadding * 2)`; `visible: root.areaWidth > 0.0001 && (root.cutoutBottom - root.cutoutY) > 0.01`; content clip `Item { x: root.cutoutRight + root.contentPadding; y: root.cutoutY + root.contentPadding; width: Math.max(0, root.areaWidth - root.contentPadding * 2); height: Math.max(0, root.cutoutBottom - root.cutoutY - root.contentPadding * 2); clip: true; opacity: Math.min(1, Math.max(0, root.progress)) }` containing `StyledRect { x: parent.width - width; y: 0; width: root.fullContentWidth; height: parent.height; radius: Appearance.radii.card; color: Colors.surface_container; Sidebar { anchors.fill: parent; anchors.margins: 12; active: root.active } }`; `readonly property bool contentHovered: hoverHandler.hovered` with `HoverHandler { id: hoverHandler; enabled: root.active }` placed inside the clipped card/content (not the full-screen root).

`DrawerHost.qml`: add `readonly property real sidebarProgress: root.isTarget ? Drawers.sidebarProgress : 0`, `sidebarInset: Drawers.sidebarWidth * root.sidebarProgress`, change `cutoutRight: width - edgeRight - controlCenterInset - sidebarInset`, ensure `controlCenterInset` remains as before; include `SidebarDrawer { id: sidebarDrawer; cutoutX: root.cutoutX; cutoutY: root.cutoutY; cutoutRight: root.cutoutRight; cutoutBottom: root.cutoutBottom; progress: root.sidebarProgress; active: root.isTarget && Drawers.current === "sidebar" }`; pass `sidebarContentHovered: sidebarDrawer.contentHovered` to `SidebarUtilitiesSensors`. Status toasts and notification toasts automatically use reduced `cutoutRight` (sits left of open sidebar). No extra Frame mask region needed for sidebar band (cutout shrinks, frame ring covers it) — verify existing focus grab/keycatcher work for sidebar (Drawers.current general path).

`Frame.qml`: generalize inset:
```qml
readonly property real rightDrawerInset: !drawerHere ? 0
    : Config.drawers.controlCenterWidth * Drawers.controlCenterProgress
      + Drawers.sidebarWidth * Drawers.sidebarProgress
readonly property real cutoutWidth: Math.max(0, width - edgeLeft - edgeRight - rightDrawerInset)
```
(remove/replace `controlCenterInset` usages).

- [ ] **Step 4: Extend `SidebarUtilitiesSensors.qml` with sidebar sensors**

Add sidebar hover sensor Item + HoverHandler + `sidebarHoverTimer`/`sidebarCloseTimer` (grace ~200 ms; `sidebarHoverOpened` flag; reset when drawer closes/changes; explicit opens stay pinned) and drag MouseArea on the same strip enabled when `Config.sidebar.enabled && !Config.sidebar.showOnHover && Config.bar.edge !== "right"`; track `pressX`, onPositionChanged: `delta = pressX - mouse.x`; if `delta >= Math.max(1, Config.sidebar.dragThreshold)` && Drawers.current === "" → `Drawers.openOn("sidebar", root.screenName)`; if `-delta >= Math.max(1, Config.sidebar.dragThreshold)` && Drawers.current === "sidebar" && target screen → `Drawers.close()`. Guard hover sensor with `Config.sidebar.enabled && Config.sidebar.showOnHover && Config.bar.edge !== "right"`; target screen check `Drawers.targetScreen === "" || Drawers.targetScreen === root.screenName`.

- [ ] **Step 5: Run tests and smoke, commit**

Run:
```
node --test tests/js/drawer-wiring.test.mjs tests/js/sidebar-components.test.mjs
tests/sidebar-utilities-smoke.sh
tests/qml-smoke.sh
```
Expected: PASS, clean logs.
```bash
git add quickshell/modules/drawers/SidebarDrawer.qml quickshell/modules/frame/Frame.qml quickshell/modules/drawers/DrawerHost.qml quickshell/modules/drawers/SidebarUtilitiesSensors.qml tests/js/drawer-wiring.test.mjs tests/sidebar-utilities-smoke.sh
git commit -m "Wire notification sidebar drawer and edge sensors"
```

---

### Task 12: Keybinds, README and final verification

**Files:**
- Modify: `quickshell/services/Keybinds.qml`
- Modify: `README.md`
- Modify: `tests/js/file-size.test.mjs`
- Test: `tests/js/readme-keybinds.test.mjs`

**Interfaces:**
- Consumes: all previous tasks; `Keybinds.actions` entries.
- Produces: keybind action `"sidebar"` toggling `shell drawers toggle sidebar` on `SUPER + N`; new action `"utilities"` toggling `shell drawers toggle utilities` (default key `""`); README documentation.

- [ ] **Step 1: Write failing docs/keybind and file-size tests**

`tests/js/readme-keybinds.test.mjs`:
- `Keybinds.qml` action `sidebar` has label `"Notifications sidebar"`, defaultKey `"SUPER + N"`, args `"shell drawers toggle sidebar"`; action `utilities` exists with args `"shell drawers toggle utilities"` and defaultKey `""`; `showall` still maps to controlcenter.
- `README.md` mentions `drawers toggle sidebar`, `drawers toggle utilities`, sidebar/utilities/status toasts/desktop clock/visualiser features, `SUPER + N` sidebar snippet, and documents that `background.wallpaperEnabled`/`wallpaperTransition` and backdrop blur flags are not wired in this slice.

Update `tests/js/file-size.test.mjs` to assert ≤300 lines for every `.qml` under `quickshell/modules/background`, `quickshell/modules/drawers/sidebar`, `quickshell/modules/drawers/utilities`, and for new files: `quickshell/services/Notifs.qml`, `NotifEntry.qml`, `NotifSources.qml` (if created), `SidebarState.qml`, `WallpaperPlayback.qml`, `Drawers.qml`, plus new JS helpers (`BackgroundLayout.js`, `VisualiserMath.js`, `RecorderFormat.js`, `UtilitiesHelpers.js`, `NotifGrouping.js`, `NotifStorage.js`), `quickshell/modules/drawers/UtilitiesDrawer.qml`, `SidebarDrawer.qml`, `SidebarUtilitiesSensors.qml`, `StatusToasts.qml`, `StatusToastCard.qml`, `Toasts.qml`. Split any file over 300 lines rather than raising the cap.

- [ ] **Step 2: Run failing tests**

Run: `node --test tests/js/readme-keybinds.test.mjs tests/js/file-size.test.mjs`
Expected: FAIL.

- [ ] **Step 3: Update `Keybinds.qml` and `README.md`**

In `Keybinds.qml` change the existing `"sidebar"` action entry to the new label/description/args (keep id, defaultKey `SUPER + N`) and add after it:
```qml
{
    id: "utilities",
    label: "Utilities",
    description: "Toggle the utilities panel.",
    defaultKey: "",
    args: "shell drawers toggle utilities"
},
```
Do not change `showall` (still controlcenter). README: add feature bullets for the notification sidebar (grouped app cards, expand/swipe/middle-click clear, persisted history in `~/.local/state/isleap-shell/notifs.json`, `SUPER+N`), utilities drawer + status toasts (three cards, recordings list, quick toggles, `utilities.maxToasts`/fullscreen modes), background desktop clock/visualiser (9 positions, scale, invert colours, cava bars, auto-hide; awww/`WallpaperVideo` remain wallpaper owners); update keybind snippets (`hl.bind("SUPER + N", ... shell drawers toggle sidebar)`, add optional utilities line), IPC docs `drawers` names, and Troubleshooting/limitations notes (unwired wallpaperEnabled/wallpaperTransition, blur flags ignored, cava missing hides visualiser, recursive cleaning requirement for status toasts? no). Keep README edits concise.

- [ ] **Step 4: Full verification**

Run:
```
node --test tests/js
tests/qml-smoke.sh
tests/launcher-smoke.sh
tests/popouts-smoke.sh
tests/notifs-smoke.sh
tests/sidebar-utilities-smoke.sh
git diff --check
git status --short
```
Expected: all Node tests pass (including file-size cap); all shell scripts exit 0 with no unexpected WARN/ERROR; `git diff --check` clean; `git status --short` shows only expected task files (never `AGENTS.md`/`PROMPTS.md`).
Also audit the `utilities.toasts.*` event flags (slice 1 wired them; confirm each still has a consumer outside `Config.qml`/`SettingsDefaults.js` with `grep -rn "toasts\\.<flag>" quickshell`: `configLoaded`, `chargingChanged`, `gameModeChanged`, `dndChanged`, `audioOutputChanged`, `audioInputChanged`, `capsLockChanged`, `numLockChanged`, `kbLayoutChanged`, `kbLimit`, `vpnChanged`, `nowPlaying`). Report any missing consumer instead of silently leaving a dead flag.

- [ ] **Step 5: Commit**

```bash
git add quickshell/services/Keybinds.qml README.md tests/js/file-size.test.mjs tests/js/readme-keybinds.test.mjs
git commit -m "Document sidebar, utilities and background parity"
```

---

## Notes for the executor

- Keep every new/modified file ~≤300 lines; if a QML file approaches the limit, split by responsibility (e.g., `NotifSources.qml`, `RecordingsList.qml`, `QuickToggleButton.qml`, `SidebarEmpty.qml` are already planned splits).
- Do not touch slice-4 files (`Dashboard.qml`, `modules/drawers/dashboard/**`, `Osd.qml`, `PowerMenu.qml`, `ControlCenter*.qml`, `NotifRules.js`); `Notifs.qml` must remain compatible with existing `ToastCard`/`ToastContent`/`ControlCenterNotifs`/`NotificationIcon` consumers (`notification.dismiss()`, `.actions[].invoke()`, `.hints`, `.urgency`, `.summary`, `.body`, `.appName`, `.appIcon`, `.image`, `.expireTimeout`, `.resident`, `.desktopEntry`).
- If any shared file changes while working, re-read it and integrate your edits additively; never revert another session's work.
- For UI steps, run `tests/qml-smoke.sh` after wiring new QML to catch QML warnings early.
