# Caelestia Parity Per-Monitor Config & Shell Tokens Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add Caelestia v2.6.0-style per-monitor config overrides and global/per-monitor shell token overrides in isleap using pure QML/JS reactive proxies, and migrate every shell surface and per-monitor token consumer to screen-scoped values.

**Architecture:** A reusable `SparseJsonLayer` owns one sparse JSON overlay file with live reload and debounced writes. Pure `.pragma library` JS helpers (`ScreenConfig.js`, `Tokens.js`) provide path mutation/validation and cached reactive `Proxy` trees over the existing global `JsonAdapter` / token defaults. `Config.forScreen(name)` and `Appearance.forScreen(name)` expose cached screen proxies; QML files resolve `screenCfg`/`screenTokens` from their window screen (`QsWindow.window.screen.name`) or explicit screen root, and singleton services resolve target/focused/any-screen config explicitly.

**Tech Stack:** QML / Quickshell 0.3.2 / Qt 6.12, Node 26 (`node --test tests/js`), bash smoke scripts (`tests/run-shell.sh`), `FileView`, `Component.createObject`, JavaScript `Proxy`, `QsWindow.window` attached property.

**Spec:** `docs/superpowers/specs/2026-12-17-caelestia-parity-per-monitor-config-tokens-design.md`

## Global Constraints

- Follow `AGENTS.md`: fresh code (Caelestia GPL-3.0 is reference only), verify Quickshell 0.3.2 APIs in installed `.qmltypes`, one concern per file ~≤300 lines, `qs -p quickshell` starts with no new WARN/ERROR, commit each working step.
- Pure QML/JS only: no C++ plugin, build step or new packages. Do not edit or stage `AGENTS.md` / `PROMPTS.md` (user edits). Never modify the real `~/.config/isleap-shell` or state files during tests; new smoke tests must isolate `HOME`/`XDG_*` to temp dirs.
- No new or renamed `config.json` keys, no global default changes, no changes to existing config upgrade write-back. Existing `Config`/`Appearance` property names and settings UI behavior are preserved; settings pages continue editing global config only.
- Files: global `~/.config/isleap-shell/config.json` unchanged; new `monitors/<screen>/config.json`, `tokens.json`, `monitors/<screen>/tokens.json`. Reject non-empty screen names containing `/`, `\`, or `..`; empty `""` is the writable global root; invalid non-empty names get a read-only global-fallback proxy and `screenError` `"invalid screen name"`.
- Layer policy: missing file = `{}` no error; malformed JSON/non-object root = `{}` + `loadError`, writes refused, no console warnings. Valid JSON wrong-typed/unknown entries are ignored on read (per-key fallback, preserved on unrelated writes); setting a child under a wrong-typed known object parent replaces that parent with a plain object. Path traversal/invalid files never touch global files.
- Existing settings UI stays global: no monitor selector, no token page, no settings search entries. Token `anim` keys are global-only. Existing `Config.appearance.animScale`/`curvePreset` behavior and `frameRadius`/`fontUi`/`fontMono` sources are preserved.
- Prerequisite for execution: start from a branch/worktree containing slice 5 (sidebar/utilities/background) merged with `main`, so the migration tasks cover its files and do not conflict in `Frame`/`DrawerHost`/`Drawers`/`Notifs`. If slice 5 is not yet merged, wait/merge it before Task 6; do not edit its worktree concurrently. Task 8 lists its expected new surfaces.
- Pure JS helpers are `.pragma library` loaded with `tests/lib/qml-library.mjs` `loadQmlLibrary(path, names)` (no QML `.import` inside JS libs). New foundation files must be added to `tests/js/file-size.test.mjs` and stay ≤300 lines. Stage only the files named in each task and commit with the given message.

## Review Focus

1. **Invalid screen names / path traversal** — `"../DP-1"`, `"DP/1"`, `"DP..1"` must never create files, mutate global config/tokens, or throw; only `""` returns the writable global root (Task 1 `isValidScreenName`/`makeRoot` read-only tests, Task 2/4 static wiring tests, Task 12 smoke).
2. **Malformed and wrong-typed overlay files** — invalid JSON/non-object roots must not crash or get clobbered on write; a valid file with wrong-typed leaves/objects must fall back per key, preserve unknown/invalid entries on unrelated writes, and replace a wrong-typed parent when setting a child (Task 1 `parseLayerText`/`resolveOverride`/`setAtPath` tests, Task 3 validation/proxy tests, Task 2 static layer tests, Task 12 smoke).
3. **Reactive live reload and write-loop safety** — global and per-screen overrides must update QML bindings live, file writes must be sparse/debounced/atomic with `watchChanges` and last-written-text guard so self-writes don't churn or overwrite malformed files (Task 2 `SparseJsonLayer` static tests, Task 1/3 proxy read/write tests, Task 12 smoke).
4. **Global-only and global-anim boundaries** — per-screen overlays must ignore global-only config keys (services, weather, popup policy, tray icon rules, etc.) and `anim` token keys, while writes through overlays never change globals (Task 1 global-only tests, Task 3 anim-ignore/curve tests, Task 4 static tests).
5. **Per-screen service gating** — `SysMon` polls bar resources when any screen's effective config enables it; `Drawers` gates by target screen; `OsdState` uses focused screen; `Popouts` anchor fallback uses target screen; all while global edits/overlay files react live (Task 11 static wiring tests, Task 12 smoke launcher override behavior).

---

### Task 1: Pure screen config helper — `ScreenConfig.js`

**Files:**
- Create: `quickshell/config/ScreenConfig.js`
- Test: `tests/js/screen-config.test.mjs`
- Modify: `tests/js/file-size.test.mjs` (add `quickshell/config/ScreenConfig.js`)

**Interfaces:**
- Produces:
  - `isValidScreenName(name) -> bool` (true for non-empty names matching safe monitor-name regex; rejects `/`, `\`, `..`, empty, `.`)
  - `isObjectPath(path) -> bool` for all `Config` object paths: `""`, `appearance`, `appearance.transparency`, `general`, `general.apps`, `general.idle`, `general.battery`, `background`, `background.desktopClock`, `background.desktopClock.background`, `background.desktopClock.shadow`, `background.visualiser`, `bar`, `bar.popouts`, `bar.workspaces`, `bar.activeWindow`, `bar.tray`, `bar.clock`, `bar.scrollActions`, `monitors`, `drawers`, `launcher`, `launcher.prefixes`, `launcher.useFuzzy`, `launcher.wallpapers`, `fileManager`, `dashboard`, `dashboard.weather`, `dashboard.resources`, `dashboard.performance`, `notifications`, `osd`, `session`, `session.icons`, `session.commands`, `sidebar`, `utilities`, `utilities.toasts`, `utilities.vpn`, `utilities.cards`, `utilities.gameMode`, `lock`, `nexus`, `paths`, `theming`, `theming.apply`, `services`
  - `isGlobalOnly(path) -> bool` implementing the spec table: whole `monitors`, `fileManager`, `theming`, `keybinds`, `services`; `appearance` globals; `general` globals; `bar` subkey globals (`bar.workspaces.{workspaceIcons,specialWorkspaceIcons,ignoredTags,windowIcons}`, `bar.tray.{iconSubs,hiddenIcons}`); `launcher` globals; `dashboard` globals; `notifications` globals; `utilities` globals; `lock` globals; `nexus.networkRescanInterval`; `paths.lyricsDir`; `osd`/`session`/`sidebar`/`drawers`/`background` have no globals.
  - `parseLayerText(text) -> {ok: bool, value: object, error: string}` (`""`/whitespace -> `{ok:true,value:{},error:""}`; invalid JSON or non-object root/array/null -> `{ok:false,value:{},error:"..." }`)
  - `getAtPath(root, path) -> any` (undefined for missing/non-object parent)
  - `setAtPath(root, path, value) -> object` (plain-object clone along path; preserves siblings/unknown keys; replaces a non-object intermediate with `{}`)
  - `deleteAtPath(root, path) -> object` (clone; prunes empty plain-object parents)
  - `sameKind(expected, actual) -> bool` (`null`/undefined expected accepts any JSON value; arrays require arrays; plain objects require plain objects; boolean/number/string exact; finite numbers only)
  - `resolveOverride(overrides, path, globalValue) -> {hit: bool, value: any}` (own override valid according to `sameKind`; wrong type/parent -> `hit:false`)
  - `makeRoot(globalRoot, layer) -> object` cached Proxy tree: sections/leaf getters read `layer.overrides` (reactive QObject property) + `globalRoot` value; global-only reads return global and ignore overrides; reads with `layer` null return global; writes ignore when layer null, `layer.loadError` non-empty, global-only, unknown key, or wrong kind; otherwise clone/set path and call `layer.writeOverrides(next)`; nested proxies cached per `(layer,path)`; writes to object paths replace that subtree.
- - [ ] **Step 1: Write failing tests**

`tests/js/screen-config.test.mjs`:
```js
import test from "node:test";
import assert from "node:assert";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { loadQmlLibrary } from "../lib/qml-library.mjs";

const dir = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../../quickshell/config");
const S = loadQmlLibrary(path.join(dir, "ScreenConfig.js"), [
    "isValidScreenName", "isObjectPath", "isGlobalOnly", "parseLayerText",
    "getAtPath", "setAtPath", "deleteAtPath", "sameKind", "resolveOverride", "makeRoot"
]);

test("screen names reject traversal and empty", () => {
    for (const ok of ["DP-1", "eDP-1", "HDMI-A-1", "DP_2", "DP.1"]) assert.equal(S.isValidScreenName(ok), true, ok);
    for (const bad of ["", ".", "..", "../DP-1", "DP/1", "DP\\1", "DP..1", " DP-1"]) assert.equal(S.isValidScreenName(bad), false, bad);
    assert.equal(S.isObjectPath("bar.workspaces"), true);
    assert.equal(S.isObjectPath("bar.edge"), false);
    assert.equal(S.isObjectPath("bogus"), false);
});

test("global-only table matches Caelestia-style rules", () => {
    const global = ["monitors.barHidden", "services.weather", "fileManager.view", "theming.apply.kitty", "keybinds",
        "appearance.mode", "appearance.transparency.enabled", "appearance.wallpaperDir",
        "general.apps.terminal", "general.idle.lockBeforeSleep", "general.battery.criticalLevel",
        "bar.workspaces.ignoredTags", "bar.workspaces.windowIcons", "bar.tray.hiddenIcons", "bar.tray.iconSubs",
        "launcher.actions", "launcher.useFuzzy.apps", "launcher.prefixes.actions", "launcher.favouriteApps",
        "launcher.hiddenApps", "launcher.enableDangerousActions", "launcher.vimKeybinds", "launcher.specialPrefix",
        "launcher.wallpapers.dir", "dashboard.weather.city", "dashboard.resources.intervalMs", "dashboard.mediaUpdateInterval",
        "notifications.doNotDisturb", "notifications.expire", "notifications.fullscreen", "notifications.actionOnClick",
        "notifications.fullscreenExpireTimeout", "notifications.timeoutMs", "utilities.toasts.configLoaded",
        "utilities.vpn.enabled", "utilities.gameMode.options", "lock.enabled", "lock.faceAuthProvider",
        "lock.enableSessionControls", "nexus.networkRescanInterval", "paths.lyricsDir"];
    const overridable = ["appearance.frameThickness", "appearance.frameRadius", "appearance.fontUi", "appearance.fontMono",
        "general.showOverFullscreen", "general.mediaGifSpeedAdjustment", "general.sessionGifSpeed",
        "bar.edge", "bar.workspaces.showWindows", "bar.tray.background", "background.enabled",
        "launcher.maxResults", "launcher.wallpapers.columns", "dashboard.enabled", "dashboard.resources.show",
        "notifications.position", "notifications.openExpanded", "utilities.enabled", "utilities.quickToggles",
        "lock.hidden", "lock.hideNotifs", "nexus.wallpapersPerRow", "paths.mediaGif", "osd.enabled",
        "session.commands", "sidebar.enabled", "drawers.openOnHover"];
    for (const p of global) assert.equal(S.isGlobalOnly(p), true, p);
    for (const p of overridable) assert.equal(S.isGlobalOnly(p), false, p);
    assert.equal(S.isGlobalOnly("bar"), false);
});

test("path helpers clone, replace, preserve and prune", () => {
    assert.deepEqual(S.setAtPath({}, "bar.edge", "top"), { bar: { edge: "top" } });
    assert.deepEqual(S.setAtPath({ bar: { thickness: 80, bogus: 1 } }, "bar.edge", "top"),
        { bar: { thickness: 80, bogus: 1, edge: "top" } });
    assert.deepEqual(S.setAtPath({ bar: 3 }, "bar.edge", "top"), { bar: { edge: "top" } });
    assert.deepEqual(S.deleteAtPath({ bar: { edge: "top", workspaces: { active: true } } }, "bar.workspaces.active"),
        { bar: { edge: "top" } });
    assert.deepEqual(S.deleteAtPath({ bar: { edge: "top" } }, "bar.missing"), { bar: { edge: "top" } });
    assert.equal(S.getAtPath({ bar: 3 }, "bar.edge"), undefined);
});

test("layer parse and override validation", () => {
    assert.deepEqual(S.parseLayerText(""), { ok: true, value: {}, error: "" });
    assert.deepEqual(S.parseLayerText(" \n"), { ok: true, value: {}, error: "" });
    assert.equal(S.parseLayerText('{"bar":{"edge":"top"}}').ok, true);
    for (const bad of ["{", "[]", "null", '"x"', "3"]) assert.equal(S.parseLayerText(bad).ok, false, bad);
    assert.equal(S.parseLayerText("[]").error.length > 0, true);
    const raw = { bar: { edge: "top", thickness: "wide" } };
    assert.equal(S.sameKind(64, 80), true);
    assert.equal(S.sameKind(64, "wide"), false);
    assert.equal(S.sameKind(null, "anything"), true);
    assert.equal(S.sameKind([], ["a"]), true);
    assert.equal(S.sameKind({}, []), false);
    assert.deepEqual(S.resolveOverride(raw, "bar.edge", "left"), { hit: true, value: "top" });
    assert.equal(S.resolveOverride(raw, "bar.thickness", 64).hit, false);
    assert.equal(S.resolveOverride({ bar: 3 }, "bar.edge", "left").hit, false);
});

test("proxy reads/writes, global-only, wrong-type parents and read-only fallback", () => {
    const globalRoot = {
        bar: { edge: "left", thickness: 64, workspaces: { activeIndicator: true }, modules: ["launcher"] },
        appearance: { frameRadius: 28, frameThickness: 12 },
        monitors: { barHidden: ["DP-2"] },
        services: { weather: false }
    };
    const layer = {
        overrides: { bar: { edge: "top", thickness: "wide" } },
        loadError: "",
        writeOverrides(next) { this.written = next; this.overrides = next; }
    };
    const cfg = S.makeRoot(globalRoot, layer);
    assert.equal(cfg.bar.edge, "top");
    assert.equal(cfg.bar.thickness, 64);
    assert.equal(cfg.bar.workspaces.activeIndicator, true);
    assert.deepEqual(cfg.bar.modules, ["launcher"]);
    assert.equal(cfg.monitors.barHidden.length, 1);

    cfg.bar.edge = "bottom";
    assert.deepEqual(layer.written, { bar: { edge: "bottom", thickness: "wide" } });
    cfg.bar.workspaces.activeIndicator = false;
    assert.deepEqual(layer.written, { bar: { edge: "bottom", thickness: "wide", workspaces: { activeIndicator: false } } });
    assert.equal(cfg.services.weather, false);
    cfg.services.weather = true; // global-only write ignored
    assert.equal(cfg.services.weather, false);
    assert.deepEqual(layer.written.bar.edge, "bottom");
    const before = JSON.stringify(layer.written);
    cfg.bar.bogus = 1; // unknown key ignored
    assert.equal(JSON.stringify(layer.written), before);

    const wrongParentLayer = { overrides: { bar: 3 }, loadError: "", writeOverrides(n) { this.written = n; } };
    const wrongParent = S.makeRoot(globalRoot, wrongParentLayer);
    assert.equal(wrongParent.bar.edge, "left");
    wrongParent.bar.edge = "top";
    assert.deepEqual(wrongParentLayer.written, { bar: { edge: "top" } });

    const readOnly = S.makeRoot(globalRoot, null);
    assert.equal(readOnly.bar.edge, "left");
    readOnly.bar.edge = "top";
    assert.equal(readOnly.bar.edge, "left");

    const errorLayer = { overrides: {}, loadError: "bad json", writeOverrides() { throw new Error("must not write"); } };
    const errored = S.makeRoot(globalRoot, errorLayer);
    errored.bar.edge = "top";
    assert.equal(errored.bar.edge, "left");
});
```

- [ ] **Step 2: Run test to verify it fails**

Run: `node --test tests/js/screen-config.test.mjs`
Expected: FAIL with missing module/function error.

- [ ] **Step 3: Implement `quickshell/config/ScreenConfig.js`**

Implement the header and exported functions above; keep object-path/global-only tables grouped compactly and use `Object.prototype.hasOwnProperty.call` for own-override checks. In `makeRoot`, return a Proxy root with lazy cached section proxies; getter reads global base value and `layer.overrides` before resolving overrides so QML dependency tracking sees both QObject properties. For unknown leaf setter, reject when the base value is `undefined` and the path is not an object path; wrap base property access in `try/catch` only where needed.

- [ ] **Step 4: Run test and update file-size guard**

Add `"quickshell/config/ScreenConfig.js"` to the `files` array in `tests/js/file-size.test.mjs`.
Run: `node --test tests/js/screen-config.test.mjs tests/js/file-size.test.mjs`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add quickshell/config/ScreenConfig.js tests/js/screen-config.test.mjs tests/js/file-size.test.mjs
git commit -m "Add pure QML screen config proxy helper"
```

---

### Task 2: `SparseJsonLayer.qml` and `Config.qml` screen layers/APIs

**Files:**
- Create: `quickshell/config/SparseJsonLayer.qml`
- Modify: `quickshell/config/Config.qml`
- Test: `tests/js/screen-config-qml.test.mjs`
- Modify: `tests/js/file-size.test.mjs` (add `quickshell/config/SparseJsonLayer.qml`)

**Interfaces:**
- Consumes: `ScreenConfig` helpers (`isValidScreenName`, `makeRoot`, `parseLayerText`, `isGlobalOnly`, `deleteAtPath`).
- Produces:
  - `SparseJsonLayer` (`Scope` root or equivalent non-visual QML component with default children) properties: `path: string`, `property var overrides: ({})`, `readonly property string loadError: ""`, `readonly property bool loaded: false`; methods `writeOverrides(next): void`, `clear(): void`. Uses `FileView { watchChanges: true; blockLoading: true; printErrors: false; atomicWrites: true; onFileChanged: reload() }`, a debounce `Timer` (~100 ms), a `Process` `mkdir -p` before first write, last-written text/JSON comparison guard, and refuses writes while `loadError` non-empty.
  - `Config` additions:
    - `forScreen(screenName: string) -> object` (global `""` -> existing `adapter`; valid -> cached `ScreenConfig.makeRoot(adapter, screenLayer)` with lazy layer at `configDir + "/monitors/" + name + "/config.json"`; invalid -> cached read-only `ScreenConfig.makeRoot(adapter, null)`)
    - `screenError(screenName: string) -> string` (`""` -> `Config.loadError`; invalid -> `"invalid screen name"`; valid -> layer.loadError)
    - `resetScreenOption(screenName: string, dottedPath: string) -> void` and `resetScreen(screenName: string) -> void` (valid non-empty screens only; clone/delete via `ScreenConfig.deleteAtPath(layer.overrides || {}, dottedPath)` / `writeOverrides({})`; no-op on invalid/empty/error layer)
    - `isGlobalOnly(dottedPath: string) -> bool` forwarding `ScreenConfig.isGlobalOnly`
  - Existing global config `FileView`/`JsonAdapter` schema, aliases, upgrade logic, `loaded`/`loadError` unchanged.

- [ ] **Step 1: Write failing static test**

`tests/js/screen-config-qml.test.mjs`:
```js
import test from "node:test";
import assert from "node:assert";
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../..");
const read = rel => fs.readFileSync(path.join(root, rel), "utf8");

test("SparseJsonLayer is a watched sparse JSON file with guarded debounced writes", () => {
    const src = read("quickshell/config/SparseJsonLayer.qml");
    for (const needle of ["FileView", "watchChanges: true", "blockLoading: true", "printErrors: false",
        "atomicWrites: true", "onFileChanged: reload()", "property var overrides", "readonly property string loadError",
        "readonly property bool loaded", "function writeOverrides", "function clear",
        "JSON.stringify", "mkdir", "Timer", "setText"])
        assert.ok(src.includes(needle), needle);
    assert.match(src, /lastWritten|lastText/);
});

test("Config exposes lazy screen layers and APIs while preserving global schema", () => {
    const src = read("quickshell/config/Config.qml");
    for (const imp of ["ScreenConfig.js", "SparseJsonLayer.qml"])
        assert.ok(src.includes(imp), imp);
    for (const api of ["function forScreen", "function screenError", "function resetScreenOption",
        "function resetScreen", "function isGlobalOnly", "ScreenConfig.makeRoot", "ScreenConfig.isValidScreenName",
        "ScreenConfig.deleteAtPath", "monitors/", "config.json", "invalid screen name"])
        assert.ok(src.includes(api), api);
    assert.ok(src.includes("return adapter") || src.includes("return root.adapter"));
    for (const alias of ["appearance", "general", "background", "bar", "monitors", "drawers", "launcher",
        "fileManager", "dashboard", "notifications", "osd", "session", "sidebar", "utilities", "lock",
        "nexus", "paths", "theming", "services"])
        assert.match(src, new RegExp(`readonly property alias ${alias}: adapter\\.${alias}`), alias);
});
```

- [ ] **Step 2: Run test to verify it fails**

Run: `node --test tests/js/screen-config-qml.test.mjs`
Expected: FAIL because layer file/proxy APIs are missing.

- [ ] **Step 3: Implement `SparseJsonLayer.qml` and extend `Config.qml`**

Implement layer file parsing with `ScreenConfig.parseLayerText`? The layer is shared with tokens; parse JSON/object root inline with `JSON.parse` and object check (same rules), no dependency on `ScreenConfig`. Add lazy screen layer component/cache and cached root proxies in `Config.qml`; when creating a valid layer pass its `path` and store it in a map; cache proxies per screen name. Return `adapter` for `""`; create read-only proxy for invalid names. Implement reset APIs and `screenError`.

- [ ] **Step 4: Run tests and update file-size guard**

Add `"quickshell/config/SparseJsonLayer.qml"` to `tests/js/file-size.test.mjs`.
Run: `node --test tests/js/screen-config-qml.test.mjs tests/js/file-size.test.mjs tests/qml-smoke.sh`
Expected: tests PASS; shell smoke exits clean.

- [ ] **Step 5: Commit**

```bash
git add quickshell/config/SparseJsonLayer.qml quickshell/config/Config.qml tests/js/screen-config-qml.test.mjs tests/js/file-size.test.mjs
git commit -m "Add sparse JSON layers and Config.forScreen"
```

---

### Task 3: Pure token schema/proxy helper — `Tokens.js`

**Files:**
- Create: `quickshell/config/Tokens.js`
- Test: `tests/js/tokens.test.mjs`
- Modify: `tests/js/file-size.test.mjs` (add `quickshell/config/Tokens.js`)

**Interfaces:**
- Produces:
  - `defaults` object (exposed via `function getDefaults() -> object` for Node tests/Nexus) with exact current `Appearance.qml` values: `radii {iconHover:14, small:12, medium:16, card:24, cardLarge:28, drawer:36, flare:28}`, `spacing {xs:4, sm:8, md:12, lg:16, xl:24, xxl:32}`, `fonts {body:14, secondary:13, caption:12, sectionTitle:16, pageTitle:28, clock:168, terminal:14, weightLight:300, weightRegular:400, weightMedium:500}`, `anim` with duration defaults `{small:200, normal:400, large:600, extraLarge:1000, fastSpatial:350, defaultSpatial:500, slowSpatial:650, fastEffects:150, defaultEffects:200, slowEffects:300}` and `curves` for all 12 keys (`emphasized`, `emphasizedAccel`, `emphasizedDecel`, `standard`, `standardAccel`, `standardDecel`, `fastSpatial`, `defaultSpatial`, `slowSpatial`, `fastEffects`, `defaultEffects`, `slowEffects`) copied from the existing `Appearance.qml` arrays.
  - `isObjectPath(path) -> bool` for `""`, `radii`, `spacing`, `fonts`, `anim`, `anim.curves`.
  - `isGlobalOnly(path) -> bool` (true for `anim` and anything beginning `anim.`).
  - `validValue(path, value) -> bool` (known leaf only; radii/spacing/durations non-negative finite numbers; font sizes positive finite; font weights finite; curves arrays of finite numbers length ≥6 and multiple of 6; unknown keys false).
  - `getAtPath(root, path) -> any`, `setAtPath(root, path, value) -> object`, `deleteAtPath(root, path) -> object`.
  - `resolveValue(path, globalOverrides, screenOverrides, useScreen) -> any` (valid screen override when `useScreen` and not global-only, else valid global override, else default; invalid/unknown -> default or undefined for unknown path).
  - `makeRoot(globalLayer, layer, configRoot) -> object` returning cached token root with getters `radii`, `spacing`, `fonts`, `anim`:
    - `layer === null` -> read-only global fallback using `globalLayer.overrides`; `layer === globalLayer` -> global writable; other layer -> per-screen writable with read order screen→global→defaults (global-only paths always global→defaults).
    - `radii.frame` reads `configRoot.appearance.frameRadius`; `fonts.ui`/`fonts.mono` read `configRoot.appearance.fontUi`/`fontMono`; token file unknown/bad values ignored.
    - `anim` durations apply `Math.round(base * Math.max(0, configRoot.appearance.animScale))`; aliases preserved (`standardSmall/Normal/Large/ExtraLarge`, `standard`=small, `emphasized`=normal, `hover`=defaultEffects, `switchThumb`=fastSpatial); `scale`, `curvePreset`, `applyPreset(curve)` preserved; curves apply `curvePreset` exactly like current `Appearance.anim.applyPreset` (`material` keeps token curve, other presets return fixed array); all 12 `*Curve` properties exposed.
    - Token proxy writes validate `validValue`, ignore global-only/unknown/invalid/read-only/null-layer/error; otherwise `layer.writeOverrides(setAtPath(layer.overrides || {}, path, value))` for direct property paths; `anim` writes always ignored (global-only). Reads must touch `globalLayer.overrides`/`layer.overrides` QObject properties so QML dependency tracking works.

- [ ] **Step 1: Write failing tests**

`tests/js/tokens.test.mjs`:
```js
import test from "node:test";
import assert from "node:assert";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { loadQmlLibrary } from "../lib/qml-library.mjs";

const dir = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../../quickshell/config");
const T = loadQmlLibrary(path.join(dir, "Tokens.js"), [
    "getDefaults", "isObjectPath", "isGlobalOnly", "validValue", "resolveValue",
    "getAtPath", "setAtPath", "deleteAtPath", "makeRoot"
]);
const defaults = T.getDefaults();

test("token defaults mirror Appearance values and all 12 curves", () => {
    assert.equal(defaults.radii.card, 24);
    assert.equal(defaults.spacing.md, 12);
    assert.equal(defaults.fonts.clock, 168);
    assert.equal(defaults.anim.defaultSpatial, 500);
    assert.deepEqual(defaults.anim.curves.standard, [0.2, 0, 0, 1, 1, 1]);
    const keys = ["emphasized", "emphasizedAccel", "emphasizedDecel", "standard", "standardAccel",
        "standardDecel", "fastSpatial", "defaultSpatial", "slowSpatial", "fastEffects", "defaultEffects", "slowEffects"];
    assert.deepEqual(Object.keys(defaults.anim.curves).sort(), keys.slice().sort());
    for (const key of keys) {
        assert.equal(Array.isArray(defaults.anim.curves[key]), true, key);
        assert.equal(defaults.anim.curves[key].length % 6, 0, key);
    }
    assert.equal(T.isObjectPath("anim.curves"), true);
    assert.equal(T.isObjectPath("radii.card"), false);
    assert.equal(T.isGlobalOnly("anim.curves.standard"), true);
    assert.equal(T.isGlobalOnly("anim.small"), true);
    assert.equal(T.isGlobalOnly("radii.card"), false);
    assert.equal(T.isGlobalOnly("fonts.body"), false);
});

test("token value validation and resolution precedence", () => {
    assert.equal(T.validValue("radii.card", 20), true);
    assert.equal(T.validValue("radii.card", -1), false);
    assert.equal(T.validValue("radii.card", "20"), false);
    assert.equal(T.validValue("fonts.body", 1), true);
    assert.equal(T.validValue("fonts.body", 0), false);
    assert.equal(T.validValue("anim.small", 0), true);
    assert.equal(T.validValue("anim.curves.standard", [0.2, 0, 0, 1, 1, 1]), true);
    assert.equal(T.validValue("anim.curves.standard", [0.2, 0, 0, 1, 1]), false);
    assert.equal(T.validValue("anim.curves.standard", [0.2, 0, 0, 1, 1, "x"]), false);
    assert.equal(T.validValue("radii.bogus", 2), false);
    const g = { radii: { card: 30, spacing: "bad" }, anim: { small: 250 } };
    const s = { radii: { card: 40, small: -2 }, anim: { small: 999 } };
    assert.equal(T.resolveValue("radii.card", g, s, true), 40);
    assert.equal(T.resolveValue("radii.card", g, {}, true), 30);
    assert.equal(T.resolveValue("radii.card", g, null, false), 30);
    assert.equal(T.resolveValue("radii.small", { radii: { small: "x" } }, null, false), defaults.radii.small);
    assert.equal(T.resolveValue("anim.small", g, s, true), 250); // screen anim ignored; global 250
    assert.deepEqual(T.setAtPath({}, "radii.card", 20), { radii: { card: 20 } });
    assert.deepEqual(T.deleteAtPath({ radii: { card: 20 } }, "radii.card"), {});
});

test("token root resolves per-screen overrides, config values, anim scale/presets and writes", () => {
    const config = { appearance: { frameRadius: 28, fontUi: "Rubik", fontMono: "JetBrains Mono", animScale: 1, curvePreset: "material" } };
    const globalLayer = { overrides: { radii: { card: 30 }, anim: { small: 240, curves: { standard: [0, 0, 1, 1, 1, 1] } } }, writeOverrides(n) { this.written = n; this.overrides = n; } };
    const screenLayer = { overrides: { radii: { card: 40, cardLarge: "bad" }, spacing: { md: 14 }, anim: { small: 999 } }, writeOverrides(n) { this.written = n; this.overrides = n; } };
    const tokens = T.makeRoot(globalLayer, screenLayer, config);
    assert.equal(tokens.radii.card, 40);
    assert.equal(tokens.radii.cardLarge, 28);
    assert.equal(tokens.radii.frame, 28);
    assert.equal(tokens.spacing.md, 14);
    assert.equal(tokens.fonts.ui, "Rubik");
    assert.equal(tokens.anim.small, 240);
    assert.equal(tokens.anim.standard, tokens.anim.small);
    assert.equal(tokens.anim.emphasized, tokens.anim.normal);
    assert.equal(tokens.anim.hover, tokens.anim.defaultEffects);
    assert.equal(tokens.anim.switchThumb, tokens.anim.fastSpatial);
    assert.deepEqual(tokens.anim.standardCurve, [0, 0, 1, 1, 1, 1]);
    config.appearance.frameRadius = 32;
    config.appearance.animScale = 0.5;
    assert.equal(tokens.radii.frame, 32);
    assert.equal(tokens.anim.small, 120);
    config.appearance.curvePreset = "linear";
    assert.deepEqual(tokens.anim.standardCurve, [0, 0, 1, 1, 1, 1]);

    tokens.radii.card = 22;
    assert.deepEqual(screenLayer.written, { radii: { card: 22, cardLarge: "bad" }, spacing: { md: 14 }, anim: { small: 999 } });
    const before = JSON.stringify(screenLayer.written);
    tokens.radii.card = -5; // invalid write ignored
    tokens.anim.small = 100; // global-only write ignored
    assert.equal(JSON.stringify(screenLayer.written), before);

    const globalTokens = T.makeRoot(globalLayer, globalLayer, config);
    assert.equal(globalTokens.radii.card, 30);
    globalTokens.radii.card = 26;
    assert.deepEqual(globalLayer.written, { radii: { card: 26 }, anim: globalLayer.overrides.anim });
    const readOnly = T.makeRoot(globalLayer, null, config);
    assert.equal(readOnly.radii.card, 30);
    readOnly.radii.card = 99;
    assert.equal(readOnly.radii.card, 30);
});
```

- [ ] **Step 2: Run test to verify it fails**

Run: `node --test tests/js/tokens.test.mjs`
Expected: FAIL missing module/function.

- [ ] **Step 3: Implement `quickshell/config/Tokens.js`**

Implement defaults (copy curves exactly from `Appearance.qml`), validation/resolution, path helpers, and cached token root proxies as specified. Ensure token getters read `layer.overrides`/`globalLayer.overrides` QObject properties on every access and compute derived duration/curve values from current `configRoot.appearance` values.

- [ ] **Step 4: Run tests and update file-size guard**

Add `"quickshell/config/Tokens.js"` to `tests/js/file-size.test.mjs`.
Run: `node --test tests/js/tokens.test.mjs tests/js/file-size.test.mjs`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add quickshell/config/Tokens.js tests/js/tokens.test.mjs tests/js/file-size.test.mjs
git commit -m "Add pure token schema and proxy helper"
```

---

### Task 4: Wire global/per-monitor tokens into `Appearance.qml`

**Files:**
- Modify: `quickshell/config/Appearance.qml`
- Test: `tests/js/screen-config-qml.test.mjs` (add Appearance tests)
- Modify: `tests/js/file-size.test.mjs` (add `quickshell/config/Appearance.qml` if not already guarded)

**Interfaces:**
- Consumes: `SparseJsonLayer`, `Tokens` (`makeRoot`, `validValue`? only makeRoot/deleteAtPath for resets), `Config.forScreen`.
- Produces `Appearance` singleton:
  - Existing `fallback` colors unchanged; global `readonly property var radii`, `spacing`, `fonts`, `anim` preserved, backed by `root.forScreen("").<section>` tokens.
  - Global token layer `SparseJsonLayer` path `Config.configDir + "/tokens.json"`; lazy per-screen token layers at `Config.configDir + "/monitors/" + name + "/tokens.json"` (cached by screen name).
  - `forScreen(screenName): object` (`""` -> cached writable global token root with `globalLayer` as both layers and `Config.forScreen("")`; valid -> cached `Tokens.makeRoot(globalLayer, screenLayer, Config.forScreen(name))`; invalid -> cached read-only `Tokens.makeRoot(globalLayer, null, Config.forScreen(""))`).
  - `readonly property string loadError: globalLayer.loadError` or equivalent binding; `screenError(screenName): string` (`""` -> global token layer error; invalid -> `"invalid screen name"`; valid -> screen layer.loadError).
  - `resetOption(screenName: string, dottedPath: string): void` and `resetScreen(screenName: string): void` supporting `""` and valid screens (delete path from that layer's `overrides` via `Tokens.deleteAtPath` / write `{}`; no-op invalid/error); `isGlobalOnly(path): bool` forwarding `Tokens.isGlobalOnly`.
  - Token proxy writes through `Appearance.forScreen(name).radii.card = ...` persist sparse overrides; global `Appearance.*` properties stay readable/reactive.

- [ ] **Step 1: Write failing static test additions**

Add to `tests/js/screen-config-qml.test.mjs`:
```js
test("Appearance exposes global/per-screen token layers and APIs", () => {
    const src = read("quickshell/config/Appearance.qml");
    for (const imp of ["SparseJsonLayer", "Tokens.js", "Tokens.makeRoot"])
        assert.ok(src.includes(imp), imp);
    for (const api of ["function forScreen", "function screenError", "function resetOption",
        "function resetScreen", "function isGlobalOnly", "loadError", "tokens.json", "monitors/",
        "invalid screen name", "readonly property var radii", "readonly property var spacing",
        "readonly property var fonts", "readonly property var anim", "fallback"])
        assert.ok(src.includes(api), api);
    assert.ok(src.includes("Config.forScreen"));
});
```

- [ ] **Step 2: Run test to verify it fails**

Run: `node --test tests/js/screen-config-qml.test.mjs`
Expected: FAIL on new Appearance assertions.

- [ ] **Step 3: Implement `Appearance.qml` integration**

Replace static token QtObjects with the token layer/root setup; keep `fallback` untouched. Wire reset functions through the layer `writeOverrides(Tokens.deleteAtPath(layer.overrides || {}, dottedPath))` / `{}` with invalid/error guards. Preserve existing comments/behavior notes for motion tokens.

- [ ] **Step 4: Run tests and shell smoke**

If `Appearance.qml` is not in `tests/js/file-size.test.mjs`, add it to the guarded list.
Run: `node --test tests/js/screen-config-qml.test.mjs tests/js/file-size.test.mjs tests/qml-smoke.sh`
Expected: PASS/clean.

- [ ] **Step 5: Commit**

```bash
git add quickshell/config/Appearance.qml tests/js/screen-config-qml.test.mjs tests/js/file-size.test.mjs
git commit -m "Back Appearance tokens with screen-aware token layers"
```

---

### Task 5: Migrate shared components to per-screen tokens

**Files:**
- Modify these shared components that reference `Appearance.radii/spacing/fonts`:
  - `quickshell/components/Card.qml`, `Chip.qml`, `DText.qml`, `IconButton.qml`, `M3Slider.qml`, `NotifActionButton.qml`, `NotifActionRow.qml`, `PillButton.qml`, `RingGauge.qml`, `Segmented.qml`, `SettingRow.qml`, `StyledRect.qml`, `Tile.qml`
- Test: Create `tests/js/screen-scope.test.mjs` (shared-components section)

**Interfaces:**
- Consumes: `Appearance.forScreen(screenName)` from Task 4.
- Convention: in each file add `import Quickshell` if missing and declare on the root Item:
  `readonly property var screenTokens: Appearance.forScreen(QsWindow.window && QsWindow.window.screen ? QsWindow.window.screen.name : "")`
  Replace every `Appearance.fonts.`, `Appearance.radii.`, `Appearance.spacing.` reference in that file with `screenTokens.fonts.`, `screenTokens.radii.`, `screenTokens.spacing.`. Keep `Appearance.anim`, `Appearance.fallback` global.
- Produces: shared components render with their window monitor's radii/spacing/font tokens; token-only QML files still work when no window (empty -> global fallback).

- [ ] **Step 1: Write failing test**

`tests/js/screen-scope.test.mjs`:
```js
import test from "node:test";
import assert from "node:assert";
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../..");
function walk(dir, out = []) {
    const full = path.join(root, dir);
    for (const e of fs.readdirSync(full, { withFileTypes: true })) {
        const rel = path.join(dir, e.name);
        if (e.isDirectory()) walk(rel, out);
        else if (e.name.endsWith(".qml")) out.push(rel);
    }
    return out;
}
function read(rel) { return fs.readFileSync(path.join(root, rel), "utf8"); }
function codeOnly(src) {
    return src.split("\n").map(line => {
        const i = line.indexOf("//");
        return i >= 0 ? line.slice(0, i) : line;
    }).join("\n");
}
function assertNoDirectTokens(dir) {
    for (const file of walk(dir)) {
        assert.doesNotMatch(codeOnly(read(file)), /Appearance\.(?:fonts|radii|spacing)\./, `${file} uses global tokens`);
    }
}

test("shared components use screen-resolved per-monitor tokens", () => {
    for (const file of walk("quickshell/components")) {
        const src = read(file);
        if (/screenTokens\.(?:fonts|radii|spacing)\./.test(src))
            assert.match(src, /property\s+var\s+screenTokens\s*:/, `${file} missing screenTokens property`);
    }
    assertNoDirectTokens("quickshell/components");
});
```

- [ ] **Step 2: Run test to verify it fails**

Run: `node --test tests/js/screen-scope.test.mjs`
Expected: FAIL listing direct `Appearance.*` references in component files.

- [ ] **Step 3: Migrate the component files**

Apply the convention to every listed file (and any additional `quickshell/components/**/*.qml` the test flags). Use one-line `readonly property var screenTokens` binding; add `import Quickshell` where absent.

- [ ] **Step 4: Run tests and shell smoke**

Run: `node --test tests/js/screen-scope.test.mjs tests/js/file-size.test.mjs tests/qml-smoke.sh`
Expected: PASS/clean.

- [ ] **Step 5: Commit**

```bash
git add quickshell/components tests/js/screen-scope.test.mjs
git commit -m "Resolve per-monitor tokens in shared components"
```

---

### Task 6: Migrate frame and bar config/tokens

**Files:**
- Modify config-reading files:
  - `quickshell/modules/frame/Frame.qml`, `Reserve.qml`, `Bar.qml`, `bar/ActiveWindow.qml`, `bar/BarClock.qml`, `bar/OsIcon.qml`, `bar/SpecialWorkspaces.qml`, `bar/StatusCapsule.qml`, `bar/Tray.qml`, `bar/Workspaces.qml`
- Modify token-reading files:
  - `quickshell/modules/frame/bar/ActiveWindow.qml`, `BarClock.qml`, `LauncherButton.qml`, `PowerButton.qml`, `StatusCapsule.qml`, `workspaces/WorkspaceCell.qml`
- Test: `tests/js/screen-scope.test.mjs` (add frame section)

**Interfaces:**
- Consumes: `Config.forScreen`, `Appearance.forScreen`.
- Convention for config files: add `import Quickshell` where needed; define `windowScreenName` and `screenCfg` on the root:
  - root windows with explicit screen: `Frame.qml` uses `root.modelData.name`; `Reserve.qml` (Scope) uses `root.modelData.name`; `Bar.qml` uses `root.screen ? root.screen.name : ""`.
  - nested Items: `readonly property string windowScreenName: { const w = QsWindow.window; return w && w.screen && w.screen.name ? String(w.screen.name) : ""; }` and `readonly property var screenCfg: Config.forScreen(windowScreenName)`.
  - replace all `Config.` references (except the `Config.forScreen` call itself) in these files with `screenCfg.`. Add `screenTokens` using `Appearance.forScreen(windowScreenName)` in files also needing per-monitor tokens (or inline expression as Task 5).
- Produces: bar/frame geometry, modules, workspaces, tray, clock, reserve thickness and per-monitor bar widgets follow each screen's config and tokens.

- [ ] **Step 1: Add failing frame test section**

Add to `tests/js/screen-scope.test.mjs`:
```js
function assertNoDirectConfig(dir) {
    for (const file of walk(dir)) {
        const src = codeOnly(read(file));
        assert.doesNotMatch(src, /\bConfig\.(?!forScreen\b)/, `${file} reads global Config directly`);
    }
}

test("frame and bar resolve per-screen config and tokens", () => {
    assertNoDirectTokens("quickshell/modules/frame");
    assertNoDirectConfig("quickshell/modules/frame");
    for (const rel of ["quickshell/modules/frame/Frame.qml", "quickshell/modules/frame/Reserve.qml",
        "quickshell/modules/frame/Bar.qml", "quickshell/modules/frame/bar/Workspaces.qml"])
        assert.ok(read(rel).includes("Config.forScreen"), rel);
});
```

- [ ] **Step 2: Run test to verify it fails**

Run: `node --test tests/js/screen-scope.test.mjs`
Expected: FAIL with frame/bar direct references.

- [ ] **Step 3: Migrate frame/bar files**

Add the properties and replace references as specified; ensure `Bar.qml` passes existing screen/edge/thickness props unchanged to children (children resolve own window screen). Remove any now-unused imports only if appropriate.

- [ ] **Step 4: Run tests and shell smoke**

Run: `node --test tests/js/screen-scope.test.mjs tests/js/screen-config.test.mjs tests/js/tokens.test.mjs tests/qml-smoke.sh`
Expected: PASS/clean.

- [ ] **Step 5: Commit**

```bash
git add quickshell/modules/frame tests/js/screen-scope.test.mjs
git commit -m "Resolve per-screen config and tokens in frame and bar"
```

---

### Task 7: Migrate core drawers, dashboard, launcher, OSD, power and toasts

**Files:**
- Modify config-reading files under `quickshell/modules/drawers`:
  - `DrawerEdgeSensors.qml`, `DrawerHost.qml`, `Dashboard.qml`, `dashboard/PerformanceTab.qml`, `dashboard/WeatherTab.qml`,
    `dashboard/widgets/BatteryTank.qml`, `ClockCard.qml`, `CoverVisualiser.qml`, `MediaDetails.qml`, `MediaMiniCard.qml`,
    `NetworkCard.qml`, `ResourceRingsCard.qml`, `SmallWeatherCard.qml`, `Launcher.qml`,
    `launcher/LauncherCalcRow.qml`, `LauncherSearchField.qml`, `Osd.qml`, `OsdPanel.qml`, `PowerMenu.qml`,
    `ToastCard.qml`, `ToastContent.qml`, `Toasts.qml`, `WallpaperGrid.qml`
- Modify token-reading files under `quickshell/modules/drawers`:
  - `BottomDrawerBackground.qml`, `TopDrawerBackground.qml`, `Flare.qml`, `ControlCenterDrawer.qml`, `ControlCenterHeader.qml`,
    `ControlCenterMedia.qml`, `ControlCenterNotification.qml`, `ControlCenterNotifs.qml`, `NotifBody.qml`, `Osd.qml`,
    `PowerActionCard.qml`, `ToastContent.qml`, `Toasts.qml`, `WallpaperGrid.qml`, `LauncherCalcRow.qml`,
    `LauncherClipboardRow.qml`, `LauncherResultRow.qml`, `LauncherResults.qml`, `LauncherSchemeRow.qml`, `LauncherSearchField.qml`
- Test: `tests/js/screen-scope.test.mjs` (add core drawers section; migrate any additional matching files in this task)

**Interfaces:**
- Consumes: `Config.forScreen`, `Appearance.forScreen`.
- Convention: `DrawerHost.qml` and `DrawerEdgeSensors.qml` seed `windowScreenName` from their existing `root.screenName` property (fallback empty); all other files use the `QsWindow.window` one-line/block binding from Tasks 5–6. Replace `Config.` -> `screenCfg.` and `Appearance.fonts/radii/spacing` -> `screenTokens.fonts/radii/spacing`. Keep `Config.forScreen` call itself.
- Produces: drawer geometry, dashboard tabs/widgets, launcher sizes/chips, OSD/power/notification toasts and wallpaper grid follow the owning screen's per-monitor config and tokens.

- [ ] **Step 1: Add failing drawers test section**

Append to `tests/js/screen-scope.test.mjs` (explicit core file lists so Task 8's slice-5 files do not block this task's commit; Task 12 sweeps the whole directories):
```js
const CORE_DRAWER_CONFIG_FILES = [
    "quickshell/modules/drawers/DrawerEdgeSensors.qml", "quickshell/modules/drawers/DrawerHost.qml",
    "quickshell/modules/drawers/Dashboard.qml", "quickshell/modules/drawers/dashboard/PerformanceTab.qml",
    "quickshell/modules/drawers/dashboard/WeatherTab.qml", "quickshell/modules/drawers/dashboard/widgets/BatteryTank.qml",
    "quickshell/modules/drawers/dashboard/widgets/ClockCard.qml", "quickshell/modules/drawers/dashboard/widgets/CoverVisualiser.qml",
    "quickshell/modules/drawers/dashboard/widgets/MediaDetails.qml", "quickshell/modules/drawers/dashboard/widgets/MediaMiniCard.qml",
    "quickshell/modules/drawers/dashboard/widgets/NetworkCard.qml", "quickshell/modules/drawers/dashboard/widgets/ResourceRingsCard.qml",
    "quickshell/modules/drawers/dashboard/widgets/SmallWeatherCard.qml", "quickshell/modules/drawers/Launcher.qml",
    "quickshell/modules/drawers/launcher/LauncherCalcRow.qml", "quickshell/modules/drawers/launcher/LauncherSearchField.qml",
    "quickshell/modules/drawers/Osd.qml", "quickshell/modules/drawers/OsdPanel.qml", "quickshell/modules/drawers/PowerMenu.qml",
    "quickshell/modules/drawers/ToastCard.qml", "quickshell/modules/drawers/ToastContent.qml", "quickshell/modules/drawers/Toasts.qml",
    "quickshell/modules/drawers/WallpaperGrid.qml"
];
const CORE_DRAWER_TOKEN_FILES = [
    "quickshell/modules/drawers/BottomDrawerBackground.qml", "quickshell/modules/drawers/TopDrawerBackground.qml",
    "quickshell/modules/drawers/Flare.qml", "quickshell/modules/drawers/ControlCenterDrawer.qml",
    "quickshell/modules/drawers/ControlCenterHeader.qml", "quickshell/modules/drawers/ControlCenterMedia.qml",
    "quickshell/modules/drawers/ControlCenterNotification.qml", "quickshell/modules/drawers/ControlCenterNotifs.qml",
    "quickshell/modules/drawers/NotifBody.qml", "quickshell/modules/drawers/Osd.qml",
    "quickshell/modules/drawers/PowerActionCard.qml", "quickshell/modules/drawers/ToastContent.qml",
    "quickshell/modules/drawers/Toasts.qml", "quickshell/modules/drawers/WallpaperGrid.qml",
    "quickshell/modules/drawers/launcher/LauncherCalcRow.qml", "quickshell/modules/drawers/launcher/LauncherClipboardRow.qml",
    "quickshell/modules/drawers/launcher/LauncherResultRow.qml", "quickshell/modules/drawers/launcher/LauncherResults.qml",
    "quickshell/modules/drawers/launcher/LauncherSchemeRow.qml", "quickshell/modules/drawers/launcher/LauncherSearchField.qml"
];

test("core drawers resolve per-screen config and tokens", () => {
    for (const file of CORE_DRAWER_CONFIG_FILES) {
        assert.doesNotMatch(codeOnly(read(file)), /\bConfig\.(?!forScreen\b)/, `${file} reads global Config directly`);
        assert.ok(read(file).includes("Config.forScreen"), `${file} missing Config.forScreen`);
    }
    for (const file of CORE_DRAWER_TOKEN_FILES) {
        assert.doesNotMatch(codeOnly(read(file)), /Appearance\.(?:fonts|radii|spacing)\./, `${file} uses global tokens`);
    }
});
```

- [ ] **Step 2: Run test to verify it fails**

Run: `node --test tests/js/screen-scope.test.mjs`
Expected: FAIL listing direct references.

- [ ] **Step 3: Migrate core drawer files**

Apply the convention to all listed files. In files with both config and token refs, define one `windowScreenName` block, `screenCfg` and `screenTokens` derived from it; in token-only files use inline `screenTokens`. In `DrawerHost.qml`/`DrawerEdgeSensors.qml` prefer `root.screenName` for `windowScreenName` (with QsWindow fallback unnecessary; `screenName` is passed by Frame). Keep existing property counts/line sizes ≤300 (these files are guarded by `file-size.test.mjs`; if needed compact blank lines only, no behavior change).

- [ ] **Step 4: Run tests and shell smoke**

Run: `node --test tests/js/screen-scope.test.mjs tests/js/file-size.test.mjs tests/qml-smoke.sh`
Expected: PASS/clean.

- [ ] **Step 5: Commit**

```bash
git add quickshell/modules/drawers tests/js/screen-scope.test.mjs
git commit -m "Resolve per-screen config and tokens in drawers and overlays"
```

---

### Task 8: Migrate slice 5 background, sidebar and utilities surfaces

**Files:**
- Modify expected slice-5 shell files (use the final merged names from slice 5):
  - `quickshell/modules/background/Background.qml`, `DesktopClock.qml`, `Visualiser.qml`, `VisualiserBars.qml`
  - `quickshell/modules/drawers/SidebarDrawer.qml`, `SidebarUtilitiesSensors.qml`, `StatusToastCard.qml`, `StatusToasts.qml`
  - `quickshell/modules/drawers/sidebar/**` and `quickshell/modules/drawers/utilities/**` (`Sidebar.qml`, `NotifActionRow.qml`, `NotifGroupCard.qml`, `NotifRow.qml`, `SidebarEmpty.qml`, `UtilitiesDrawer.qml`, `Utilities.qml`, `KeepAwakeCard.qml`, `QuickToggleButton.qml`, `QuickTogglesCard.qml`, `RecorderCard.qml`, `RecordingsList.qml`, and any additional new QML files)
  - Any newly added config-reading files under `quickshell/modules/drawers`/`background` from slice 5 (`DrawerHost.qml`/`Toasts.qml`/`Frame.qml` additions are already migrated in Tasks 6/7; re-scan after merge).
- Test: `tests/js/screen-scope.test.mjs` (add slice 5 migration section scanning existing files under `modules/background`, `modules/drawers/sidebar`, `modules/drawers/utilities` and the named slice-5 drawer files; Task 12 adds the full directory sweep.)

**Interfaces:**
- Consumes: `Config.forScreen`, `Appearance.forScreen`.
- Convention: background per-screen files use their `screen`/`modelData` screen name where explicit (`Background.qml`/DesktopClock/Visualiser in `Variants`); sidebar/utilities components use `QsWindow.window` screen like other drawer files. Replace all `Config.` reads/writes with `screenCfg.` (background/sidebar/utilities per-monitor keys include `background.*`, `sidebar.*`, `utilities.*`, `paths.*` media images, `bar`/`drawers`/`notifications` geometry/presentation) and all per-monitor `Appearance.fonts/radii/spacing` with `screenTokens.*`.
- Produces: slice 5 surfaces render and behave per monitor.

- [ ] **Step 1: Add failing slice 5 migration section**

Add to `tests/js/screen-scope.test.mjs`:
```js
test("slice 5 background, sidebar and utilities surfaces resolve per-screen values", () => {
    for (const dir of ["quickshell/modules/background", "quickshell/modules/drawers/sidebar", "quickshell/modules/drawers/utilities"]) {
        if (!fs.existsSync(path.join(root, dir))) continue;
        assertNoDirectTokens(dir);
        assertNoDirectConfig(dir);
    }
    for (const rel of ["quickshell/modules/drawers/SidebarDrawer.qml", "quickshell/modules/drawers/SidebarUtilitiesSensors.qml",
        "quickshell/modules/drawers/StatusToasts.qml", "quickshell/modules/drawers/StatusToastCard.qml"]) {
        if (!fs.existsSync(path.join(root, rel))) continue;
        assert.doesNotMatch(codeOnly(read(rel)), /\bConfig\.(?!forScreen\b)/, rel);
        assert.doesNotMatch(codeOnly(read(rel)), /Appearance\.(?:fonts|radii|spacing)\./, rel);
    }
});
```

- [ ] **Step 2: Run test to verify it fails**

Run: `node --test tests/js/screen-scope.test.mjs`
Expected: FAIL listing slice 5 files with direct references.

- [ ] **Step 3: Migrate slice 5 files**

Apply Task 5–7 conventions; keep slice 5 feature logic untouched. For explicit screen roots use `root.screen.name`/`root.screenName`/`root.modelData.name`; for nested components use QsWindow.

- [ ] **Step 4: Run tests and shell smoke**

Run: `node --test tests/js/screen-scope.test.mjs tests/js/file-size.test.mjs tests/qml-smoke.sh`
Expected: PASS/clean.

- [ ] **Step 5: Commit**

```bash
git add quickshell/modules/background quickshell/modules/drawers tests/js/screen-scope.test.mjs
git commit -m "Resolve per-screen config and tokens in sidebar utilities and background"
```

---

### Task 9: Migrate popouts and window info

**Files:**
- Modify token-reading files:
  - `quickshell/modules/popouts/ActiveWindowPopout.qml`, `AudioPopout.qml`, `BatteryPopout.qml`, `BluetoothDeviceRow.qml`,
    `BluetoothPopout.qml`, `common/PopoutActionButton.qml`, `common/PopoutHeading.qml`, `common/PopoutRow.qml`,
    `common/PopoutToggle.qml`, `KbLayoutPopout.qml`, `LockStatusPopout.qml`, `NetworkEthernetList.qml`,
    `NetworkWirelessList.qml`, `PopoutFrame.qml`, `PopoutHost.qml`, `TrayMenuPopout.qml`, `WirelessPasswordPopout.qml`,
    `windowinfo/WindowActions.qml`, `WindowDetails.qml`, `WindowPreview.qml`
- Modify config-reading files:
  - `quickshell/modules/popouts/KbLayoutPopout.qml`, `PopoutFrame.qml`, `PopoutHost.qml`
- Test: `tests/js/screen-scope.test.mjs` (add popouts section)

**Interfaces:**
- Consumes: `Config.forScreen`, `Appearance.forScreen`.
- Convention: `PopoutHost.qml` uses `root.screenName` for `windowScreenName`; other files use QsWindow. Replace `Config.` -> `screenCfg.` (except `Config.forScreen`), token refs -> `screenTokens.*`.
- Produces: popout chrome/tokens and popout config behavior follow the popout's screen.

- [ ] **Step 1: Add failing popouts test section**

Append:
```js
test("popouts resolve per-screen config and tokens", () => {
    assertNoDirectTokens("quickshell/modules/popouts");
    assertNoDirectConfig("quickshell/modules/popouts");
    assert.ok(read("quickshell/modules/popouts/PopoutHost.qml").includes("Config.forScreen"));
});
```

- [ ] **Step 2: Run test to verify it fails**

Run: `node --test tests/js/screen-scope.test.mjs`
Expected: FAIL on popouts.

- [ ] **Step 3: Migrate popouts files**

Apply convention; keep existing popout props/behavior unchanged.

- [ ] **Step 4: Run tests and popouts smoke**

Run: `node --test tests/js/screen-scope.test.mjs tests/qml-smoke.sh tests/popouts-smoke.sh`
Expected: PASS/clean.

- [ ] **Step 5: Commit**

```bash
git add quickshell/modules/popouts tests/js/screen-scope.test.mjs
git commit -m "Resolve per-screen config and tokens in popouts"
```

---

### Task 10: Migrate settings and file manager token rendering

**Files:**
- Modify token-reading QML files under `quickshell/modules/settings` (26 files from `grep -rl "Appearance\\.\(fonts\\|radii\\|spacing\\)" quickshell/modules/settings --include='*.qml'`): `CurvePreview.qml`, `MonitorDiagram.qml`, `MonitorDisplayCard.qml`, `PalettePreview.qml`, `SchemeCard.qml`, `SettingDropdown.qml`, `SettingsHeader.qml`, `SettingsNav.qml`, `SettingsSearchResults.qml`, `SettingsSlider.qml`, `SettingStepper.qml`, `SettingsWindow.qml`, `SettingTextBox.qml`, `SettingTextField.qml`, and `pages/{AboutPage,AnimationsPage,AppearancePage,CliPage,FileManagerPage,KeybindsPage,LauncherPage,MonitorsPage,NotificationsPage,PlaceholderPage,ServicesPage,WallpaperPage}.qml`
- Modify token-reading QML files under `quickshell/modules/filemanager` (11 files): `FileManagerBreadcrumb.qml`, `FileManagerContextMenu.qml`, `FileManagerDialog.qml`, `FileManagerGridView.qml`, `FileManagerListView.qml`, `FileManagerPreview.qml`, `FileManagerSearch.qml`, `FileManagerSidebar.qml`, `FileManagerSnackbar.qml`, `FileManagerWindow.qml`, `FmIconButton.qml`
- Test: `tests/js/screen-scope.test.mjs` (add settings/filemanager token section)

**Interfaces:**
- Consumes: `Appearance.forScreen`.
- Convention: add local `screenTokens` property; for `SettingsWindow.qml`/`FileManagerWindow.qml` window roots derive screen name from their window `screen` property (`root.screen && root.screen.name ? root.screen.name : ""`); for all child pages/components use `QsWindow.window` expression. Replace `Appearance.fonts/radii/spacing` references with `screenTokens.*`. Do NOT migrate global `Config.` writes in settings pages (they stay global behavior).
- Produces: settings/file-manager rendering uses the window monitor's token overrides while settings edits remain global config.

- [ ] **Step 1: Add failing test section**

Append:
```js
test("settings and file manager render with window-screen tokens", () => {
    assertNoDirectTokens("quickshell/modules/settings");
    assertNoDirectTokens("quickshell/modules/filemanager");
});
```

- [ ] **Step 2: Run test to verify it fails**

Run: `node --test tests/js/screen-scope.test.mjs`
Expected: FAIL on settings/file manager direct token refs.

- [ ] **Step 3: Migrate files**

Apply convention across listed files; verify imports (`Quickshell` added where used for QsWindow). Keep line counts ≤300 for any guarded files.

- [ ] **Step 4: Run tests and shell smoke**

Run: `node --test tests/js/screen-scope.test.mjs tests/js/file-size.test.mjs tests/qml-smoke.sh`
Expected: PASS/clean.

- [ ] **Step 5: Commit**

```bash
git add quickshell/modules/settings quickshell/modules/filemanager tests/js/screen-scope.test.mjs
git commit -m "Resolve window-screen tokens in settings and file manager"
```

---

### Task 11: Per-screen resolution in singleton services

**Files:**
- Modify: `quickshell/services/Drawers.qml`
- Modify: `quickshell/services/Popouts.qml`
- Modify: `quickshell/services/OsdState.qml`
- Modify: `quickshell/services/SysMon.qml`
- Test: `tests/js/screen-config-qml.test.mjs` (add service wiring assertions)

**Interfaces:**
- Consumes: `Config.forScreen`, usable proxy reads.
- Produces:
  - `Drawers.qml`: add `function screenCfgFor(screenName): var { return Config.forScreen(screenName && screenName.length > 0 ? screenName : root.focusedScreenName()); }`; exports `readonly property string activeTargetScreen: root.targetScreen !== "" ? root.targetScreen : root.focusedScreenName()` and reactive `launcherEnabledHere`/`dashboardEnabledHere`/`powerEnabledHere` (and `sidebarEnabledHere`/`utilitiesEnabledHere` if slice 5 adds those drawer names) computed from `Config.forScreen(root.activeTargetScreen)` (`launcher.enabled`, `dashboard.enabled`, `session.enabled`, `sidebar.enabled`, `utilities.enabled`); toggle/open/openOn/openHover refuse when the target screen's flag is false; replace the old global `Connections { target: Config.launcher/dashboard/session }` handlers with reactive change handlers on the active-target flags that close an open drawer if its flag becomes false. Keep `names`, `current`, `targetScreen`, progress animations, IPC signatures unchanged.
  - `Popouts.qml`: `anchorFor(screen)` fallback uses `Config.forScreen(screen).bar.edge` (global for empty); existing public API unchanged.
  - `OsdState.qml`: focused-screen `osd` config drives `showSource`/`showBrightness`, `show()`/`setHovered()`/`maybeShowSource()`/`maybeShowBrightness()` gating, hide-delay interval, and dismiss-on-disable; public properties/functions unchanged. Import `Quickshell.Hyprland` if needed for focused monitor name.
  - `SysMon.qml`: `barResources` evaluates `Quickshell.screens` effective configs: for each screen, `cfg = Config.forScreen(s.name)`, resources enabled if disabled list lacks `"resources"` and (`cfg.dashboard.resources.barModule` or `(cfg.bar.modules ?? []).includes("resources")`); fallback to global config with same check when `Quickshell.screens` is empty; `shouldPoll = dashboardActive || barResources` reactive.
  - All other services stay as-is (they read only global-classified keys).

- [ ] **Step 1: Write failing static tests**

Add to `tests/js/screen-config-qml.test.mjs`:
```js
test("services resolve per-screen config for per-monitor keys", () => {
    const drawers = read("quickshell/services/Drawers.qml");
    assert.match(drawers, /Config\.forScreen\(/);
    assert.doesNotMatch(drawers, /Config\.(launcher|dashboard|session)\.enabled/);
    const popouts = read("quickshell/services/Popouts.qml");
    assert.match(popouts, /Config\.forScreen\(/);
    const osd = read("quickshell/services/OsdState.qml");
    assert.match(osd, /Config\.forScreen\(/);
    assert.doesNotMatch(osd, /Config\.osd\./);
    const sysmon = read("quickshell/services/SysMon.qml");
    assert.match(sysmon, /Quickshell\.screens/);
    assert.match(sysmon, /Config\.forScreen\(/);
    assert.doesNotMatch(sysmon, /Config\.(?:bar\.(?:modules|disabled)|dashboard\.resources\.barModule)/);
});
```

- [ ] **Step 2: Run test to verify it fails**

Run: `node --test tests/js/screen-config-qml.test.mjs`
Expected: FAIL on service assertions.

- [ ] **Step 3: Implement service resolution changes**

Update the four services per Interfaces. Watch QML syntax/line counts (services in file-size guard include `Drawers`, `Popouts`, `OsdState`, `SysMon`; keep ≤300 lines, compact comments/blank lines if necessary without behavior changes). Preserve existing IPC and public properties.

- [ ] **Step 4: Run tests and services' smokes**

Run: `node --test tests/js/screen-config-qml.test.mjs tests/js/file-size.test.mjs tests/qml-smoke.sh tests/launcher-smoke.sh tests/drawers-smoke.sh tests/popouts-smoke.sh`
Expected: PASS/all clean.

- [ ] **Step 5: Commit**

```bash
git add quickshell/services/Drawers.qml quickshell/services/Popouts.qml quickshell/services/OsdState.qml quickshell/services/SysMon.qml tests/js/screen-config-qml.test.mjs
git commit -m "Resolve per-screen config in drawer popout OSD and SysMon services"
```

---

### Task 12: Add isolated per-screen smoke test and final static sweep

**Files:**
- Create: `tests/per-screen-smoke.sh` (executable)
- Modify: `tests/js/screen-scope.test.mjs` (final global sweep test; ensure all migrated areas covered)
- Modify: `tests/js/screen-config-qml.test.mjs` (if additional assertions needed for global-only reset APIs/layer API patterns)

**Interfaces:**
- Smoke script uses temp `HOME`/`XDG_CONFIG_HOME`/`XDG_STATE_HOME`/`XDG_CACHE_HOME` (`mktemp -d`, cleanup trap), never real user config; obtains current monitor names and the focused monitor name via `hyprctl monitors -j` (python3 JSON parse) and creates `monitors/<name>/config.json` with `{"launcher":{"enabled":true}}`; writes global `config.json` with `{"launcher":{"enabled":false}}` plus valid global `tokens.json` and per-monitor `tokens.json` files; exports `FOCUSED_MONITOR`; runs `tests/run-shell.sh`:
  1. asserts `ipc drawers toggle launcher` opens (`ipc drawers isOpen launcher` = `true`);
  2. externally rewrites `monitors/$FOCUSED_MONITOR/config.json` to `{"launcher":{"enabled":false}}`, waits ~1 s, asserts `ipc drawers isOpen launcher` = `false` (proves live FileView reload + reactive proxy binding + target-screen close handler);
  3. writes the focused override back to `true`, waits, asserts toggle opens and close works;
  4. exits; outer script asserts global `config.json` parsed still has `launcher.enabled === false` and overlay file was not clobbered with full defaults.
  Then writes malformed global `tokens.json` (`{`) and malformed per-monitor `config.json`/`tokens.json` (`{"bar":` / `{"radii":`) and runs `run-shell.sh` again asserting shell starts clean and `ipc drawers list | grep -q launcher`; run-shell fails on unexpected WARN/ERROR.
- Final static sweep test: no file under `quickshell/**/*.qml` except `quickshell/config/Appearance.qml` contains `Appearance.(fonts|radii|spacing).`; no file under `quickshell/modules/frame`, `drawers`, `popouts`, `background` contains `Config.` other than `Config.forScreen` (after comment stripping); all new foundation files in file-size guard.

- [ ] **Step 1: Write failing smoke script and final sweep test**

Create `tests/per-screen-smoke.sh` implementing the isolated-HOME flow and `chmod +x`. Add final test to `tests/js/screen-scope.test.mjs`:
```js
test("all shell QML uses screen-scoped config and per-monitor tokens", () => {
    for (const dir of ["quickshell/modules/frame", "quickshell/modules/drawers",
        "quickshell/modules/popouts", "quickshell/modules/background"]) {
        if (!fs.existsSync(path.join(root, dir))) continue;
        assertNoDirectConfig(dir);
        assertNoDirectTokens(dir);
    }
    for (const dir of ["quickshell/modules/settings", "quickshell/modules/filemanager"])
        assertNoDirectTokens(dir);
    for (const file of walk("quickshell")) {
        if (file === "quickshell/config/Appearance.qml") continue;
        assert.doesNotMatch(codeOnly(read(file)), /Appearance\.(?:fonts|radii|spacing)\./, file);
    }
});
```

- [ ] **Step 2: Run tests to verify red**

Run: `node --test tests/js/screen-scope.test.mjs` and `tests/per-screen-smoke.sh` before final fixes.
Expected: FAIL if any migration/file path gap remains (or smoke fails its per-screen assertion before final wiring if run earlier).

- [ ] **Step 3: Fix any remaining migration gaps until the final sweep passes**

Scan all QML files under `quickshell` using the test failures; migrate any leftover `Appearance` token or Config reads using the established convention; keep global-only Config reads in settings/filemanager/services allowed. Verify `tests/per-screen-smoke.sh` isolates env and cleans up.

- [ ] **Step 4: Run full verification**

Run:
```bash
node --test tests/js
tests/qml-smoke.sh
tests/launcher-smoke.sh
tests/drawers-smoke.sh
tests/popouts-smoke.sh
tests/per-screen-smoke.sh
```
Expected: all tests/smokes exit 0 with no unexpected WARN/ERROR.

- [ ] **Step 5: Commit**

```bash
git add tests/per-screen-smoke.sh tests/js/screen-scope.test.mjs tests/js/screen-config-qml.test.mjs
git commit -m "Add per-screen smoke test and final screen-scope checks"
```

---

### Task 13: Document per-monitor config and tokens; final verification

**Files:**
- Modify: `README.md`

**Interfaces:**
- Consumes: final APIs/paths from Tasks 1–12.
- Produces: README sections documenting:
  - per-monitor config path `~/.config/isleap-shell/monitors/<screen>/config.json`, sparse inheritance, global-only key rules (complete list from spec), malformed/wrong-typed behavior, live reload, reset APIs (`Config.resetScreenOption`/`resetScreen`), and that the settings window still edits global config only until Nexus;
  - `tokens.json` / `monitors/<screen>/tokens.json` schema/defaults, all 12 curve keys, per-monitor radii/spacing/fonts, global-only `anim`, validation/fallback, precedence with `animScale`/`curvePreset`/`frameRadius`/`fontUi`/`fontMono`, reset APIs;
  - pure-QML/no C++ plugin note and the per-window `QsWindow` screen behavior.

- [ ] **Step 1: Edit README**

Add concise sections near the existing configuration/settings docs covering all items in Interfaces, with JSON examples matching the schema and defaults. Mention that timers/animations remain global-only.

- [ ] **Step 2: Verify docs against code**

Re-read APIs/paths in `Config.qml`/`Appearance.qml`/`ScreenConfig.js`/`Tokens.js` and ensure README examples/paths/key names match exactly.

- [ ] **Step 3: Run final full verification**

Run:
```bash
node --test tests/js
tests/qml-smoke.sh
tests/launcher-smoke.sh
tests/drawers-smoke.sh
tests/popouts-smoke.sh
tests/per-screen-smoke.sh
git status --short
```
Expected: all tests/smokes pass clean; only README (and intended task files) staged; `AGENTS.md`/`PROMPTS.md` remain untouched unstaged.

- [ ] **Step 4: Commit**

```bash
git add README.md
git commit -m "Document per-monitor config and shell tokens"
```
