# Caelestia Parity Bar & Popouts Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Match Caelestia v2.6.0's bar and bar popouts in isleap: floating per-screen popouts (active window/window info, audio, network/password, Bluetooth, battery, keyboard layouts, lock status, tray menus) plus bar workspace, logo and tray parity.

**Architecture:** Pure `.pragma library` JS helpers hold geometry, policy, formatting, icon, keyboard-layout and dispatch logic (tested with Node). A `Popouts` singleton owns one active popout per shell; each screen's `Frame` hosts a `PopoutHost` floating card with mask/focus/scrim/window-info detach. Bar modules emit hover/click events into `Popouts`; existing frame drawers are untouched except removing the old frame-attached `SectionPopup` and tray menu.

**Tech Stack:** QML / Quickshell 0.3.2 / Qt 6, Node 26 test runner (`node --test tests/js`), bash test helpers (`tests/run-shell.sh`, `tests/qml-smoke.sh`, new `tests/popouts-smoke.sh`), `hyprctl`, `nmcli`, PipeWire via Quickshell, BlueZ via Quickshell, UPower/PowerProfiles via Quickshell, `ScreencopyView`.

**Spec:** `docs/superpowers/specs/2026-12-17-caelestia-parity-bar-popouts-design.md`

## Global Constraints

- Follow `AGENTS.md`: fresh code (Caelestia source is behavioural reference only), never invent Quickshell APIs (check installed 0.3.2 `.qmltypes`), one concern per file about 300 lines or less, shell starts clean after every task.
- Do not install packages. Never modify or stage `AGENTS.md` or `PROMPTS.md` (pre-existing user edits). Stage only the exact files of the current task.
- All UI strings are English. Use `Colors.*` / `Appearance.*` tokens from `qs.config` / `qs.services`, `MaterialIcon` for icons; no gradients/shaders/heavy effects.
- Animations use `Anim` / `CAnim` with `Appearance.anim.*`; the `Config.appearance.animScale` multiplier already gates them.
- Verified APIs: `UPower`/`PowerProfiles`/`PowerProfile`/`PerformanceDegradationReason`; `ScreencopyView.{captureSource,live,constraintSize}`; `HyprlandToplevel.{wayland,lastIpcObject,workspace,monitor,title,address}`; `BluetoothAdapter`/`BluetoothDevice` (methods `connect/disconnect/pair/cancelPair/forget`); `Quickshell.Widgets.ClippingWrapperRectangle`; `/usr/share/X11/xkb/rules/base.lst` (fallback `evdev.lst`).
- Test runner: `node --test tests/js` (ESM, Node 26); `tests/run-shell.sh` starts a fresh shell with `qs -p "$PWD/quickshell" --no-color`, waits for `Configuration Loaded`, defines `ipc <target> <fn> [args...]`, and fails on any WARN/ERROR except the documented baseline lines. Always run shell verification with `qs -p`; `qs -c isleap` does not exist here.
- Config keys already exist in `Config.qml` from slice 1 — do not add or rename config keys. Do not edit the user's `~/.config/isleap-shell/config.json`.
- Commit after each task with the exact message given, staging only files named in that task.

## Review Focus

1. **Popout on a screen/anchor with missing data** — a bar anchor may not have been recorded yet, a screen may have zero size during removal, or a tiny screen may be smaller than the card; `place`/`fallbackAnchor` must never return NaN/negative sizes and only the matching screen's host may render (Task 1 geometry/fallback tests; Task 6 uses them).
2. **Hover/pin/focus close rules** — rapid bar-cell hover, moving across the 12 px gap into the card, pinned popouts, password dialog and tray submenus must never leave the popout stuck open or close it while typing/navigating; `shouldCloseOnLeave` and `canConnectPassword` pin these rules (Task 1 tests; Tasks 6, 9, 11 use them).
3. **Malformed or missing external data** — garbage `hyprctl -j devices` JSON, missing/empty XKB `base.lst`, null/unnamed Bluetooth devices must degrade silently without warnings (Task 2 sort/icon tests; Task 3 parser tests; Task 5 Bluetooth service guards).
4. **Window actions on vanished or 0x-prefixed windows** — `WindowInfo` can outlive its client and Hyprland addresses may arrive with whitespace/`0x`; dispatch strings must stay valid Lua and safe against quotes/newlines (Task 4 `HyprDispatch` tests; Task 8 guards nullable client everywhere).
5. **Tray edge cases** — hidden/passive items, `iconSubs` image/icon mappings, `?path=` icons and empty menus must not leave stale indices or open an empty card (Task 1 tray helper tests; Task 11 empty-menu guard; Task 12 filtered model).

---

### Task 1: Popout geometry and policy helpers

**Files:**
- Create: `quickshell/services/PopoutGeometry.js`
- Create: `quickshell/services/PopoutHelpers.js`
- Create: `tests/js/popout-geometry.test.mjs`
- Create: `tests/js/popout-helpers.test.mjs`

**Interfaces:**
- Consumes: nothing.
- Produces:
  - `PopoutGeometry.place({width,height,edge,barThickness,frameThickness,cardWidth,cardHeight,anchorX,anchorY,margin}) -> {x,y,width,height}`
  - `PopoutGeometry.centered({width,height,itemWidth,itemHeight}) -> {x,y,width,height}`
  - `PopoutHelpers.isValidPopoutName(name) -> bool`
  - `PopoutHelpers.statusPopoutName(id, config) -> string`
  - `PopoutHelpers.activeWindowPopoutMode(config) -> "off"|"hover"|"click"`
  - `PopoutHelpers.filterTrayEntries(entries, hiddenIcons) -> array` (entries have `{id, passive}`; returns original entries where `!passive && !hiddenIcons.includes(id)`)
  - `PopoutHelpers.resolveTrayIcon(id, icon, subs) -> {source:"image"|"icon"|"themed", value?, themed?, fallback?}`
  - `PopoutHelpers.editPassword(buffer, action) -> string` (`action` is `{type:"append", text}`, `{type:"backspace", ctrl?}`, or `{type:"clear"}`)
  - `PopoutHelpers.canConnectPassword(buffer, connecting) -> bool`
  - `PopoutHelpers.formatDuration(seconds) -> string`
  - `PopoutHelpers.sortNetworksForPopout(networks) -> array` (new sorted copy: active desc, signal desc)
  - `PopoutHelpers.sortBluetoothDevices(devices) -> array` (new sorted copy: connected desc, paired desc, named-before-unnamed, localeCompare on names ignoring nulls)
  - `PopoutHelpers.shouldCloseOnLeave({pinned,keyboardActive,detached,trayDepth}) -> bool`
  - `PopoutHelpers.fallbackAnchor(edge, width, height) -> {x,y}`

- [ ] **Step 1: Write the failing geometry test** `tests/js/popout-geometry.test.mjs`:

```js
import test from "node:test";
import assert from "node:assert";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { loadQmlLibrary } from "../lib/qml-library.mjs";

const dir = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../../quickshell/services");
const G = loadQmlLibrary(path.join(dir, "PopoutGeometry.js"), ["place", "centered"]);

test("left bar card sits inside cutout, centered on anchor", () => {
    assert.deepEqual(G.place({ width: 1920, height: 1080, edge: "left", barThickness: 64, frameThickness: 12, cardWidth: 320, cardHeight: 200, anchorX: 32, anchorY: 500, margin: 12 }),
        { x: 76, y: 400, width: 320, height: 200 });
});

test("right/top/bottom edges clamp to the cutout margins", () => {
    assert.deepEqual(G.place({ width: 1920, height: 1080, edge: "right", barThickness: 64, frameThickness: 12, cardWidth: 320, cardHeight: 200, anchorX: 1888, anchorY: 10, margin: 12 }),
        { x: 1524, y: 24, width: 320, height: 200 });
    assert.deepEqual(G.place({ width: 1920, height: 1080, edge: "top", barThickness: 64, frameThickness: 12, cardWidth: 320, cardHeight: 200, anchorX: 10, anchorY: 32, margin: 12 }),
        { x: 24, y: 76, width: 320, height: 200 });
    assert.deepEqual(G.place({ width: 1920, height: 1080, edge: "bottom", barThickness: 64, frameThickness: 12, cardWidth: 320, cardHeight: 200, anchorX: 1900, anchorY: 1048, margin: 12 }),
        { x: 1576, y: 804, width: 320, height: 200 });
});

test("tiny screens shrink the card to available cutout", () => {
    assert.deepEqual(G.place({ width: 360, height: 300, edge: "left", barThickness: 64, frameThickness: 12, cardWidth: 400, cardHeight: 350, anchorX: 0, anchorY: 0, margin: 12 }),
        { x: 76, y: 24, width: 260, height: 252 });
});

test("zero-size screen yields finite zero-size card", () => {
    assert.deepEqual(G.place({ width: 0, height: 0, edge: "left", barThickness: 64, frameThickness: 12, cardWidth: 320, cardHeight: 200, anchorX: 0, anchorY: 0, margin: 12 }),
        { x: 76, y: 24, width: 0, height: 0 });
});

test("centered places detached window info", () => {
    assert.deepEqual(G.centered({ width: 1920, height: 1080, itemWidth: 1200, itemHeight: 756 }),
        { x: 360, y: 162, width: 1200, height: 756 });
});
```

- [ ] **Step 2: Run the failing test**

Run: `node --test tests/js/popout-geometry.test.mjs`
Expected: FAIL (missing module).

- [ ] **Step 3: Write the failing helper test** `tests/js/popout-helpers.test.mjs` with loader names `["isValidPopoutName","statusPopoutName","activeWindowPopoutMode","filterTrayEntries","resolveTrayIcon","editPassword","canConnectPassword","formatDuration","sortNetworksForPopout","sortBluetoothDevices","shouldCloseOnLeave","fallbackAnchor"]`:

```js
// ...imports and loadQmlLibrary as above into H...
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
```

Note: Bluetooth sort follows Caelestia: connected → paired → `deviceName` present before missing (`(hasNameA ? 0 : 1) - (hasNameB ? 0 : 1)` with `hasName = !!deviceName`) → `String(a.name ?? "").localeCompare(String(b.name ?? ""))` (so `""` sorts before `"Nameless"`). Filter null/undefined entries first.

- [ ] **Step 4: Run the failing helper test**

Run: `node --test tests/js/popout-helpers.test.mjs`
Expected: FAIL (missing module).

- [ ] **Step 5: Implement `PopoutGeometry.js` and `PopoutHelpers.js`**

Both start with `.pragma library`. Implement exact behavior above; no QML imports. `formatDuration` components: days (`1 day`/`N days`), hours (`1 hour`/`N hours`), mins (`1 min`/`N mins`), joined `", "`. `place` clamps card size to `cutout - 2*margin` (min 0) and clamp helper must handle `min > max` by using `min` so no negative/NaN results.

- [ ] **Step 6: Run both tests to verify they pass**

Run: `node --test tests/js/popout-geometry.test.mjs tests/js/popout-helpers.test.mjs`
Expected: PASS.

- [ ] **Step 7: Commit**

```bash
git add quickshell/services/PopoutGeometry.js quickshell/services/PopoutHelpers.js tests/js/popout-geometry.test.mjs tests/js/popout-helpers.test.mjs
git commit -m "Add popout geometry and policy helpers"
```

---

### Task 2: Icon rules and workspace formatting helpers

**Files:**
- Create: `quickshell/services/IconRules.js`
- Create: `quickshell/services/WorkspaceFormat.js`
- Create: `tests/js/icon-rules.test.mjs`
- Create: `tests/js/workspace-format.test.mjs`

**Interfaces:**
- Consumes: nothing.
- Produces:
  - `IconRules.matchIconRule(name, rule) -> bool`, `matchIconRuleList(name, rules) -> string`
  - `IconRules.bluetoothIcon(icon) -> string`
  - `IconRules.networkIcon(strength, secure) -> string`
  - `IconRules.statusNetworkIcon(activeEthernet, activeNetwork) -> string`
  - `IconRules.batteryIcon(percentage, charging) -> string`
  - `IconRules.categoryIcon(appId, categories, customRules, fallback) -> string`
  - `WorkspaceFormat.resolveDisplayType(displayType, legacyStyle) -> "shapes"|"dots"|"text"|"icons"`
  - `WorkspaceFormat.workspaceLabel({address,name,focused,occupied,label,occupiedLabel,activeLabel,capitalisation}) -> string`
  - `WorkspaceFormat.isIgnoredToplevel(ipc, ignoredTags) -> bool`
  - `WorkspaceFormat.isSpecialWorkspace(ws) -> bool`
  - `WorkspaceFormat.specialWorkspaces(workspaces, monitor, perMonitor) -> array`

- [ ] **Step 1: Write the failing icon test** `tests/js/icon-rules.test.mjs` (loader functions as above):

```js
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
```

- [ ] **Step 2: Write the failing workspace test** `tests/js/workspace-format.test.mjs` (loader names above):

```js
test("display type compatibility with legacy isleap style", () => {
    assert.equal(W.resolveDisplayType("icons", "dots"), "icons");
    assert.equal(W.resolveDisplayType("text", "dots"), "text");
    assert.equal(W.resolveDisplayType("shapes", "shapes"), "shapes");
    assert.equal(W.resolveDisplayType("shapes", "pills"), "shapes");
    assert.equal(W.resolveDisplayType("shapes", "dots"), "dots");
    assert.equal(W.resolveDisplayType("shapes", "numbers"), "text");
    assert.equal(W.resolveDisplayType("shapes", "bogus"), "shapes");
});

test("workspace labels, precedence and capitalisation", () => {
    const base = { address: "1", name: "1", focused: false, occupied: false, label: "", occupiedLabel: "", activeLabel: "", capitalisation: "preserve" };
    assert.equal(W.workspaceLabel(base), "1");
    assert.equal(W.workspaceLabel({ ...base, focused: true, occupied: true, label: "L", occupiedLabel: "O", activeLabel: "A" }), "A");
    assert.equal(W.workspaceLabel({ ...base, focused: true, occupied: true, label: "L", occupiedLabel: "O" }), "O");
    assert.equal(W.workspaceLabel({ ...base, focused: false, occupied: true, label: "L", occupiedLabel: "O" }), "O");
    assert.equal(W.workspaceLabel({ ...base, label: "L", capitalisation: "upper" }), "L");
    assert.equal(W.workspaceLabel({ ...base, address: "code", name: "special:code" }), "c");
    assert.equal(W.workspaceLabel({ ...base, address: "code", name: "special:code", capitalisation: "upper" }), "C");
    assert.equal(W.workspaceLabel({ ...base, address: "code", name: "Code", capitalisation: "lower" }), "c");
});

test("ignored tags and special workspace selection", () => {
    const ipc = { class: "kitty", mapped: true, tags: ["foo*", "bar"] };
    assert.equal(W.isIgnoredToplevel(ipc, ["foo"]), true);
    assert.equal(W.isIgnoredToplevel(ipc, ["baz"]), false);
    assert.equal(W.isIgnoredToplevel({ class: "", mapped: true }, ["foo"]), true);
    assert.equal(W.isIgnoredToplevel({ class: "kitty", mapped: false }, ["foo"]), true);
    assert.equal(W.isIgnoredToplevel(null, ["foo"]), true);
    assert.equal(W.isSpecialWorkspace({ lastIpcObject: { type: "special" } }), true);
    assert.equal(W.isSpecialWorkspace({ lastIpcObject: { type: "workspace" } }), false);
    assert.equal(W.isSpecialWorkspace(null), false);
    const list = [
        { address: "s1", monitor: "DP-1", lastIpcObject: { type: "special" } },
        { address: "s2", monitor: "HDMI-A-1", lastIpcObject: { type: "special" } },
        { address: "1", monitor: "DP-1", lastIpcObject: { type: "workspace" } }
    ];
    assert.deepEqual(Array.from(W.specialWorkspaces(list, "DP-1", true)).map(w => w.address), ["s1"]);
    assert.deepEqual(Array.from(W.specialWorkspaces(list, "DP-1", false)).map(w => w.address), ["s1", "s2"]);
});
```

Note: `workspaceLabel` returns configured labels untouched; capitalisation applies only to the automatic fallback (numeric address unchanged; named workspace = first character of trimmed `special:`/name).

- [ ] **Step 3: Run the failing tests**

Run: `node --test tests/js/icon-rules.test.mjs tests/js/workspace-format.test.mjs`
Expected: FAIL (missing modules).

- [ ] **Step 4: Implement `IconRules.js` and `WorkspaceFormat.js`**

Include the existing app category map and app-id rules from `Hypr.qml` in `IconRules.categoryIcon`; custom `windowIcons` rules are checked before categories/app rules. `matchIconRule` catches invalid regex and returns false. `statusNetworkIcon(activeEthernet, activeNetwork)` returns `"cable"` when `activeEthernet` truthy, otherwise `activeNetwork ? networkIcon(activeNetwork.signal ?? 0, false) : "wifi_off"`.

- [ ] **Step 5: Run tests to verify they pass**

Run: `node --test tests/js/icon-rules.test.mjs tests/js/workspace-format.test.mjs`
Expected: PASS.

- [ ] **Step 6: Commit**

```bash
git add quickshell/services/IconRules.js quickshell/services/WorkspaceFormat.js tests/js/icon-rules.test.mjs tests/js/workspace-format.test.mjs
git commit -m "Add icon rule and workspace format helpers"
```

---

### Task 3: Keyboard layout parser and `Keyboard` service extension

**Files:**
- Create: `quickshell/services/KbLayoutParse.js`
- Create: `tests/js/kblayout-parse.test.mjs`
- Modify: `quickshell/services/Keyboard.qml`

**Interfaces:**
- Consumes: existing `Keyboard.qml` polling and toast logic.
- Produces:
  - `KbLayoutParse.parseDevicesLayout(text) -> {tokens: string[], activeIndex: number}`
  - `KbLayoutParse.parseRuleList(text) -> object` (code -> description)
  - `KbLayoutParse.shortDescription(desc) -> string`
  - `KbLayoutParse.prettyLabel(token, map) -> string`
  - `KbLayoutParse.buildLayouts(tokens, map) -> [{layoutIndex, token, label}]`
  - `KbLayoutParse.visibleLayouts(layouts, activeIndex) -> array`
  - `KbLayoutParse.isLayoutDisabled(layoutIndex) -> bool` (index > 3)
  - `Keyboard.layouts: array`, `Keyboard.activeLayoutIndex: int`, `Keyboard.activeLayoutLabel: string`, `Keyboard.refreshLayouts()`, `Keyboard.switchToLayout(index: int)`

- [ ] **Step 1: Write the failing parser test** `tests/js/kblayout-parse.test.mjs` (loader names `parseDevicesLayout`,`parseRuleList`,`shortDescription`,`prettyLabel`,`buildLayouts`,`visibleLayouts`,`isLayoutDisabled`):

```js
test("parses main keyboard layouts and survives garbage", () => {
    const json = JSON.stringify({ keyboards: [
        { main: false, layout: "fr", active_layout_index: 0 },
        { main: true, layout: "us,de,us", active_layout_index: 1 }
    ] });
    assert.deepEqual(K.parseDevicesLayout(json), { tokens: ["us", "de", "us"], activeIndex: 1 });
    assert.deepEqual(K.parseDevicesLayout("not json"), { tokens: [], activeIndex: -1 });
    assert.deepEqual(K.parseDevicesLayout("{}"), { tokens: [], activeIndex: -1 });
    assert.deepEqual(K.parseDevicesLayout(JSON.stringify({ keyboards: [{ layout: "us" }] })), { tokens: ["us"], activeIndex: -1 });
});

test("parses XKB rule layout section", () => {
    const sample = `! model\n  pc105 Generic 105-key PC\n\n! layout\n  us              English (US)\n  de              German\n  fr              French (Canada)\n\n! variant\n  nodeadkeys      de: German (no dead keys)\n`;
    assert.deepEqual(K.parseRuleList(sample), { us: "English (US)", de: "German", fr: "French (Canada)" });
    assert.deepEqual(K.parseRuleList("garbage"), {});
    assert.deepEqual(K.parseRuleList(""), {});
});

test("pretty labels and visible layout rules", () => {
    const map = { us: "English (US)", de: "German" };
    assert.equal(K.shortDescription("English (US)"), "English (US)");
    assert.equal(K.shortDescription("German (Switzerland)"), "German (SW)");
    assert.equal(K.shortDescription("German"), "German");
    assert.equal(K.prettyLabel("us", map), "US - English (US)");
    assert.equal(K.prettyLabel("de", {}), "DE - DE");
    assert.equal(K.prettyLabel("us(intl)", map), "US - English (US)");
    const layouts = K.buildLayouts(["us", "us", "de"], map);
    assert.deepEqual(Array.from(layouts), [
        { layoutIndex: 0, token: "us", label: "US - English (US)" },
        { layoutIndex: 2, token: "de", label: "DE - German" }
    ]);
    assert.deepEqual(Array.from(K.visibleLayouts(layouts, 0)).map(l => l.layoutIndex), [2]);
    assert.equal(K.isLayoutDisabled(3), false);
    assert.equal(K.isLayoutDisabled(4), true);
});
```

- [ ] **Step 2: Run failing test**

Run: `node --test tests/js/kblayout-parse.test.mjs`
Expected: FAIL (missing module).

- [ ] **Step 3: Implement `KbLayoutParse.js`**

`shortDescription` matches `/^(.*)\((.*)\)$/` → `${lang.trim()} (${region.trim().split(/[,\s-]/)[0].slice(0, 2).toUpperCase()})`. `prettyLabel` strips a trailing `(...)` variant from the token; falls back to `CODE - code`. `buildLayouts` skips duplicate tokens after first occurrence but keeps original array index as `layoutIndex`.

- [ ] **Step 4: Extend `Keyboard.qml`**

Keep existing `capsLock`, `numLock`, `layout` short code and existing toasts. Add imports `FileView`/`KbLayoutParse.js as Parse`. Properties `layouts`, `activeLayoutIndex: -1`, `activeLayoutLabel: ""`, internal `_tokens: []`, `_xkbMap: ({})`. On `parse(text)`: use `Parse.parseDevicesLayout(text)` (still parse lock keys from same JSON; if JSON invalid keep old lock state), update `_tokens`, rebuild `layouts` via `Parse.buildLayouts(_tokens, _xkbMap)`, set `activeLayoutIndex`, `activeLayoutLabel` (label of layout with matching `layoutIndex`, else `""`) and keep existing short `layout` from layouts array / active keymap fallback. Load map with `FileView { path: "/usr/share/X11/xkb/rules/base.lst"; onLoaded: { root._xkbMap = Parse.parseRuleList(text()); root.rebuildLayouts(); } onLoadFailed: { if (path ends base.lst) path = "/usr/share/X11/xkb/rules/evdev.lst"; } }` (guard single fallback). Add `rebuildLayouts()`; `refreshLayouts()` triggers `pollProc` if not running; `switchToLayout(index)` ignores `<0` or `>3`, runs new `Process` command `["hyprctl","switchxkblayout","all",String(index)]`, `onExited` immediately reruns poll.

- [ ] **Step 5: Verify**

Run: `node --test tests/js/kblayout-parse.test.mjs && tests/qml-smoke.sh`
Expected: PASS, smoke exit 0.

- [ ] **Step 6: Commit**

```bash
git add quickshell/services/KbLayoutParse.js tests/js/kblayout-parse.test.mjs quickshell/services/Keyboard.qml
git commit -m "Extend keyboard service with layout list and switching"
```

---

### Task 4: Hypr dispatch helper and `Hypr.qml` extensions

**Files:**
- Create: `quickshell/services/HyprDispatch.js`
- Create: `tests/js/hypr-dispatch.test.mjs`
- Modify: `quickshell/services/Hypr.qml`

**Interfaces:**
- Consumes: `WorkspaceFormat.isIgnoredToplevel`, `IconRules.categoryIcon` (Task 2).
- Produces:
  - `HyprDispatch.luaString(value) -> string`
  - `HyprDispatch.normalizeAddress(address) -> string`
  - `HyprDispatch.focusWorkspace(ws) -> string`
  - `HyprDispatch.toggleSpecial(name) -> string`
  - `HyprDispatch.moveWindowToWorkspace(address, ws, follow = true) -> string`
  - `HyprDispatch.toggleWindowFloat(address) -> string`
  - `HyprDispatch.toggleWindowPin(address) -> string`
  - `HyprDispatch.killWindow(address) -> string`
  - `Hypr.toplevels`, `Hypr.activeWsNumber: int`, `Hypr.isSpecialWorkspace(ws)`, `Hypr.trimWsName(name)`, `Hypr.toplevelsForWs(address, ignoredTags)`, `Hypr.isToplevelIgnored(toplevel, ignoredTags)`, `Hypr.toggleSpecial(name)`, `Hypr.moveWindowToWorkspace(address, ws, follow)`, `Hypr.toggleWindowFloat(address)`, `Hypr.toggleWindowPin(address)`, `Hypr.killWindow(address)`

- [ ] **Step 1: Write failing test** `tests/js/hypr-dispatch.test.mjs` (loader names above):

```js
test("luaString escapes control chars, backslashes and quotes", () => {
    assert.equal(D.luaString("2"), '"2"');
    assert.equal(D.luaString('a"b'), '"a\\034b"');
    assert.equal(D.luaString("a\\b"), '"a\\092b"');
    assert.equal(D.luaString("\n"), '"\\010"');
});

test("normalizeAddress strips whitespace and one 0x prefix", () => {
    assert.equal(D.normalizeAddress(" 0xABC "), "ABC");
    assert.equal(D.normalizeAddress("abc"), "abc");
    assert.equal(D.normalizeAddress("0x0x1"), "0x1");
    assert.equal(D.normalizeAddress(null), "");
});

test("dispatch strings are exact", () => {
    assert.equal(D.focusWorkspace("2"), 'hl.dsp.focus({ workspace = "2" })');
    assert.equal(D.toggleSpecial("special:code"), 'hl.dsp.workspace.toggle_special("code")');
    assert.equal(D.toggleSpecial("special:"), 'hl.dsp.workspace.toggle_special("")');
    assert.equal(D.moveWindowToWorkspace("0xabc", "3"), 'hl.dsp.window.move({ window = "address:0xabc", workspace = "3", follow = true })');
    assert.equal(D.moveWindowToWorkspace("abc", "3", false), 'hl.dsp.window.move({ window = "address:0xabc", workspace = "3", follow = false })');
    assert.equal(D.toggleWindowFloat("0xabc"), 'hl.dsp.window.float({ window = "address:0xabc" })');
    assert.equal(D.toggleWindowPin("abc"), 'hl.dsp.window.pin({ window = "address:0xabc" })');
    assert.equal(D.killWindow("abc"), 'hl.dsp.window.kill({ window = "address:0xabc" })');
});
```

- [ ] **Step 2: Run failing test**

Run: `node --test tests/js/hypr-dispatch.test.mjs`
Expected: FAIL.

- [ ] **Step 3: Implement `HyprDispatch.js` and update `Hypr.qml`**

Add `import qs.config` (for `Config.bar.workspaces.windowIcons`) and `import "WorkspaceFormat.js" as WsFormat`, `import "IconRules.js" as IconRules`, `import "HyprDispatch.js" as Dispatch`. Use existing `Hypr` public names unchanged (`activeToplevel`, `activeAppId`, `activeTitle`, `activeEntry`, `activeIcon`, `focusedWorkspace`, etc.). `focusWorkspace` now calls `Dispatch.focusWorkspace`. Add methods above; `toggleSpecial` trims via `trimWsName`. `toplevelsForWs(address, ignoredTags)` filters `Hyprland.toplevels.values` where `t.workspace?.address === address` and `!isToplevelIgnored`. `isToplevelIgnored` returns true for null or uses `WorkspaceFormat.isIgnoredToplevel(toplevel?.lastIpcObject, ignoredTags ?? [])`. `activeWsNumber` = `Math.max(0, Number(focusedWorkspace?.address ?? focusedWorkspace?.id ?? 0) || 0)`. Update `appCategoryIcon(appId)` to use `IconRules.categoryIcon(appId, entry?.categories ?? [], Config.bar.workspaces.windowIcons ?? [], "terminal")`; keep `categoryIcons`/`appIconRules` properties only if other files reference them (grep first; otherwise remove to keep under 300 lines). Keep `Hypr.qml` ≤300 lines; if needed move address normalization reuse from `HyprDispatch.normalizeAddress`.

- [ ] **Step 4: Verify**

Run: `node --test tests/js/hypr-dispatch.test.mjs && tests/qml-smoke.sh`
Expected: PASS, smoke clean.

- [ ] **Step 5: Commit**

```bash
git add quickshell/services/HyprDispatch.js tests/js/hypr-dispatch.test.mjs quickshell/services/Hypr.qml
git commit -m "Extend Hypr service with toplevel and dispatch helpers"
```

---

### Task 5: `Nmcli` and `Bluetooth` service extensions (keeping files <=300 lines)

**Files:**
- Create: `quickshell/services/NmcliSaved.qml`
- Create: `quickshell/services/NmcliEthernet.qml`
- Modify: `quickshell/services/Nmcli.qml`
- Modify: `quickshell/services/Bluetooth.qml`
- Modify: `tests/js/file-size.test.mjs`

**Interfaces:**
- Consumes: `PopoutHelpers.sortBluetoothDevices` (Task 1), existing `NmcliParse.js`, `CommandProcess.qml`.
- Produces:
  - `Nmcli.connectingSsid: string`, `Nmcli.passwordRequired(var network)` signal, `Nmcli.rescanWifi()`, `Nmcli.disconnectFromNetwork()`, `Nmcli.connectEthernet(connection: string, iface: string, callback: var)`, `Nmcli.disconnectEthernet(connection: string, callback: var)`, `Nmcli.connectionsResolved`? (not needed), existing fields preserved.
  - `Bluetooth.setEnabled(value: bool)`, `Bluetooth.setDiscovering(value: bool)`, `Bluetooth.isLoading(device) -> bool`

- [ ] **Step 1: Write the failing verification**

Add `quickshell/services/NmcliSaved.qml`, `NmcliEthernet.qml`, `Keyboard.qml`, `Hypr.qml` to the `files` array in `tests/js/file-size.test.mjs` (keep existing five entries). Run:

`node --test tests/js/file-size.test.mjs`
Expected: FAIL (missing new files or over line limit once edits are attempted).

- [ ] **Step 2: Extract `NmcliSaved.qml`**

`QtObject` with two `CommandProcess` properties (`savedProc` running `nmcli -t -f NAME,TYPE connection show`; `ssidProc` running `nmcli -g 802-11-wireless.ssid connection show <name>`), internal index/results/map; signals `savedRows(var rows)` and `resolved(var ssids, var ssidToName)`; function `refresh()` starts `savedProc` when not running. On saved list: parse with `NmcliParse.parseSavedConnections`, emit rows, resolve every `802-11-wireless` name sequentially; emit `resolved(ssids, ssidToName)` at the end (also emit empty results when none). Remove `savedProc`, `ssidProc`, `applySaved`, `nextSsid`, `_ssidNames`, `_ssidIndex`, `_ssidResults`, `_currentSsidName` from `Nmcli.qml`; instantiate `NmcliSaved { id: savedResolver }` and connect signals to set `root.savedConnections`, `root.savedConnectionSsids`, `root._ssidToName`, then `root.updateSavedFlags()`. `Nmcli.refreshSavedConnections()` calls `savedResolver.refresh()`.

- [ ] **Step 3: Extract `NmcliEthernet.qml`**

`QtObject` with `CommandProcess` connect/disconnect properties, `_callback`, signal `changed()`; functions:
- `connect(connection, iface, callback)`: guard already running/empty command; command `["nmcli","connection","up", connection]` when `connection` non-empty else `["nmcli","device","connect", iface]`; run; on completion invoke callback if function, clear it, emit `changed()`.
- `disconnect(connection, callback)`: command `["nmcli","connection","down", connection]` (if connection empty use `["nmcli","device","disconnect", iface]`? signature has no iface; when connection empty emit changed/callback and return without running); on completion callback + changed.
In `Nmcli.qml`: `NmcliEthernet { id: ethOps }`, `Connections { target: ethOps; function onChanged() { root.refresh(); } }`, proxy functions `connectEthernet(connection, iface, callback)` and `disconnectEthernet(connection, callback)`.

- [ ] **Step 4: Add password-required flow and aliases in `Nmcli.qml`**

Add `readonly property string connectingSsid: root._connectingSsid` and `signal passwordRequired(var network)`. In `handleConnectResult(exitCode, output)`: capture pending item/ssid; build network record `{ ssid, security, saved, active, signal, connecting:false }` from `root.networks` or minimal `{ssid, security:"", saved:false, active:false, signal:0, connecting:false}`; if `exitCode !== 0`:
- if `Parse.detectPasswordRequired(output)` and pending password empty/missing → emit `passwordRequired(network)` (do NOT emit `connectionFailed`);
- else if ssid non-empty → emit `connectionFailed(ssid)`.
Always clear pending/connecting state, refresh devices/saved/networks, then `Qt.callLater(root.processQueue)`. Add `rescanWifi()` → `scan()`, `disconnectFromNetwork()` → `disconnect()`.

- [ ] **Step 5: Update `Bluetooth.qml`**

Import `PopoutHelpers.js as Helpers`; `devices` returns `Helpers.sortBluetoothDevices((Bluetooth.devices?.values ?? []).filter(d => !!d))` (keep bluez availability guard). Add `setEnabled(value)`/`setDiscovering(value)` setting adapter properties only when `adapter` exists; add `isLoading(device)` using `BluetoothDeviceState.Connecting`/`Disconnecting` (guard `!!device`). Keep `toggle()` and `startScan()`.

- [ ] **Step 6: Verify**

Run: `node --test tests/js && tests/qml-smoke.sh`
Expected: all tests PASS including file-size; smoke clean. Confirm `wc -l quickshell/services/Nmcli.qml` ≤300.

- [ ] **Step 7: Commit**

```bash
git add quickshell/services/NmcliSaved.qml quickshell/services/NmcliEthernet.qml quickshell/services/Nmcli.qml quickshell/services/Bluetooth.qml tests/js/file-size.test.mjs
git commit -m "Extend nmcli and bluetooth services for popouts"
```

---

### Task 6: `Popouts` state, IPC, host skeleton, common controls and lock-status popout

**Files:**
- Create: `quickshell/services/Popouts.qml`
- Create: `quickshell/modules/popouts/PopoutHost.qml`
- Create: `quickshell/modules/popouts/common/PopoutHeading.qml`
- Create: `quickshell/modules/popouts/common/PopoutRow.qml`
- Create: `quickshell/modules/popouts/common/PopoutToggle.qml`
- Create: `quickshell/modules/popouts/common/PopoutActionButton.qml`
- Create: `quickshell/modules/popouts/common/CircularSpinner.qml`
- Create: `quickshell/modules/popouts/LockStatusPopout.qml`
- Create: `tests/popouts-smoke.sh`
- Modify: `quickshell/modules/frame/Frame.qml`

**Interfaces:**
- Consumes: `PopoutGeometry.js`, `PopoutHelpers.js` (Task 1), `Keyboard` (Task 3).
- Produces:
  - `Popouts.currentName: string`, `detachedMode: string`, `screenName: string`, `anchorX/anchorY: real`, `pinned: bool`, `keyboardActive: bool`, `trayDepth: int`, `trayItem: var`, `passwordNetwork: var`, `hasCurrent: bool`, `needsKeyboard: bool`, `needsFocusGrab: bool`; functions `show(name, screen, x, y)`, `hoverEnter(name, screen, x, y)`, `hoverTrayEnter(screen, x, y, item)`, `hoverLeave()`, `cardHovered(hovered)`, `togglePinned(name, screen, x, y)`, `togglePinnedTray(screen, x, y, item)`, `openPassword(network)`, `backToNetwork()`, `detach(mode)`, `close()`, `setBarAnchor(screen, x, y)`, `setTrayDepth(depth)`, `focusedScreenName()`; IPC target `popouts` (`open`, `toggle`, `close`, `current`, `list`).
  - `PopoutHost` properties: `screenName`, `maskX/maskY/maskWidth/maskHeight`; children: floating card loader, scrim + window-info loader (placeholder until Task 8), focus scope.
  - Common components: `PopoutHeading` (`text`), `PopoutRow` (`text`, `icon`, `trailingIcon`, `selected`, `enabled`, signal `clicked`), `PopoutToggle` (`label`, `checked`, signal `toggled(bool)`), `PopoutActionButton` (`text`, `icon`, signal `clicked`, primaryContainer pill 40 px), `CircularSpinner` (`running`, `size`).

- [ ] **Step 1: Write failing smoke test** `tests/popouts-smoke.sh` (chmod +x):

```bash
#!/usr/bin/env bash
set -euo pipefail
exec "$(dirname "$0")/run-shell.sh" <<'EOF'
for name in lockstatus; do
    ipc popouts open "$name"
    sleep 0.3
    current="$(ipc popouts current)"
    [ "$current" = "$name" ] || { echo "expected $name, got $current" >&2; exit 1; }
    ipc popouts close
    sleep 0.1
    current="$(ipc popouts current)"
    [ -z "$current" ] || { echo "expected closed, got $current" >&2; exit 1; }
done
EOF
```

Run: `tests/popouts-smoke.sh`
Expected: FAIL (no popouts IPC / Configuration loaded but command fails).

- [ ] **Step 2: Implement `Popouts.qml`**

Use `import QtQuick`, `Quickshell`, `Quickshell.Io`, `qs.config`, and `PopoutHelpers.js as Helpers`. State and functions per spec/Task 6 interfaces:
- `hoverEnter(name, screen, x, y)`: ignore if `Drawers.anyOpen`, `root.keyboardActive`, `root.detachedMode !== ""`, `root.pinned`, or `root.currentName === "wirelesspassword"`; validate name via `Helpers.isValidPopoutName`; for `traymenu` require `trayItem`; set state, `pinned=false`, `keyboardActive=false`, stop close timer.
- `hoverTrayEnter(screen, x, y, item)`: same guards; if `item` null or `!item.hasMenu` return; set `trayItem = item`; if `currentName !== "traymenu" || trayItem !== item` reset `trayDepth=0`; show `traymenu` unpinned.
- `hoverLeave()`: if `!root.hasCurrent` return; if `Helpers.shouldCloseOnLeave({pinned:root.pinned, keyboardActive:root.keyboardActive, detached:root.detachedMode !== "", trayDepth:root.trayDepth})` start 140 ms timer to `close()`; else stop timer.
- `cardHovered(hovered)`: if hovered stop timer; else if current and not guarded start timer (same check as hoverLeave).
- `show(name, screen, x, y)`: low-level sets screen/anchor; clears detachedMode; if name !== "traymenu" clear trayItem/trayDepth; if name !== "wirelesspassword" clear passwordNetwork; set currentName.
- `togglePinned(name, screen, x, y)`: if `currentName===name && pinned && detachedMode===""` → close(); else set screen/anchor/name, `detachedMode=""`, clear unrelated tray/password state, `pinned=true`, `keyboardActive = name === "wirelesspassword"`, call `Drawers.close()`? To avoid import cycle use `Drawers.close()` (Popouts imports `Drawers` singleton directly; Drawers does not import Popouts) and stop timer.
- `togglePinnedTray(screen, x, y, item)`: if null/no menu return; if `currentName==="traymenu" && pinned && trayItem === item` close; else set trayItem=item, trayDepth=0, show pinned.
- `openPassword(network)`: set `passwordNetwork = network`; keep screen/anchor; `currentName="wirelesspassword"`; `detachedMode=""`; `keyboardActive=true`; clear `trayItem`/`trayDepth`; do not clear pinned; stop timer.
- `backToNetwork()`: `currentName="network"`, `passwordNetwork=null`, `keyboardActive=false`, `trayItem=null`, `trayDepth=0` (keep screen/anchor/pinned).
- `readonly property bool needsKeyboard: detachedMode === "winfo" || keyboardActive || pinned || (currentName === "traymenu" && trayDepth > 1)`; `readonly property bool needsFocusGrab: needsKeyboard`.
- `setTrayDepth(depth)`: clamp non-negative int and assign `root.trayDepth`; `setBarAnchor` as above.
- Screen removal: `Connections { target: Quickshell; function onScreensChanged() { if (root.hasCurrent && !Quickshell.screens.some(s => s.name === root.screenName)) root.close(); } }` (guard `screenName` non-empty).
- `detach(mode)`: if mode === "winfo": `detachedMode="winfo"`, `pinned=true`, `keyboardActive=true`.
- `close()`: clear currentName/detachedMode/pinned/keyboardActive/trayItem/trayDepth/passwordNetwork, stop timer.
- `setBarAnchor(screen, x, y)`: only update object if changed; `focusedScreenName()`: copy rule from Drawers (Config.monitors.popups === "main" → Config.monitors.main/biggest screen; else Hyprland.focusedMonitor.name or first screen).
- `Connections { target: Drawers; function onCurrentChanged() { if (Drawers.anyOpen && root.hasCurrent) root.close(); } }` (if importing Drawers causes issues, instead connect in `Frame`/`DrawerHost`; prefer direct import since Drawers has no Popouts reference).
- IPC `open(name)`: resolve screen = `focusedScreenName()`, anchor = stored bar anchor for screen else `Helpers.fallbackAnchor(Config.bar.edge, screenWidth, screenHeight)` using `Quickshell.screens` entry; validate name; `traymenu` without trayItem → no-op; call `togglePinned`? For `open`, always show pinned (if already current same & pinned keep open but update anchor); implement dedicated `openPinned` logic or call `show` + set pinned/keyboardActive; `wirelesspassword` with no network opens with `passwordNetwork = null`. `toggle(name)`: if current same pinned → close else open(name). `current()`: returns `detachedMode === "winfo" ? "winfo" : currentName`. `list()`: comma-joined valid names from helper? Use `"activewindow,audio,network,wirelesspassword,bluetooth,battery,kblayout,lockstatus,traymenu"`.

- [ ] **Step 3: Implement common controls and `LockStatusPopout.qml`**

- `PopoutHeading.qml`: `Text` body 14 px, `Appearance.fonts.weightMedium`, `Colors.on_surface`, text property.
- `PopoutRow.qml`: height 36, full-width row; optional leading `MaterialIcon` (20 px), text elided (`selected` → color `Colors.primary`, weight medium else `Colors.on_surface`), optional trailing icon; `DashState { anchors.fill: parent; radius: 18; disabled: !root.enabled; onClicked: root.clicked() }` behind content (content ignores mouse via `z`/MouseArea? Put DashState behind content and content inside Item; row clicks handled by DashState full-size; text items don't intercept).
- `PopoutToggle.qml`: height 40; RowLayout with label text fill and `M3Switch { checked: root.checked; onToggled: checked => root.toggled(checked) }`; expose `enabled` binding to switch.
- `PopoutActionButton.qml`: height 40, background `Colors.primary_container`, radius 20, icon + label color `Colors.on_primary_container`, hover/press via `StateLayer` or `DashState`, signal `clicked`.
- `CircularSpinner.qml`: rotating MaterialIcon `"progress_activity"` (`RotationAnimator` infinite while `running`, 900 ms), size 20 default, color on_surface.
- `LockStatusPopout.qml`: `ColumnLayout { spacing: 8; implicitWidth: 220 }` with two styled `Text` lines: `Keyboard.capsLock ? "Caps lock enabled" : "Caps lock disabled"`, `Keyboard.numLock ? "Num lock enabled" : "Num lock disabled"`.

- [ ] **Step 4: Implement `PopoutHost.qml` and mount in `Frame.qml`**

`PopoutHost`:
- `anchors.fill: parent`, `z: 30`, property `screenName`.
- `activeHere: Popouts.screenName === root.screenName && (Popouts.currentName !== "" || Popouts.detachedMode !== "")`; `displayedName` updates to `Popouts.currentName` when active; when closed, keep content for 150 ms fade-out (`opacity: activeHere ? 1 : 0` with `Behavior on opacity { Anim { type: Anim.DefaultEffects } }`; `visible: opacity > 0.001`); `enabled: activeHere`.
- Card geometry: `contentLoader.item ? item.implicitWidth : 0` etc + 32 padding; `placed = PopoutGeometry.place({ width: root.width, height: root.height, edge: Config.bar.edge, barThickness: Config.bar.thickness, frameThickness: Config.appearance.frameThickness, cardWidth: 0, ... })` — use desired `cardW`/`cardH` in options; bind `x/y/width/height` from `placed` with `Behavior on x/y/width/height { Anim { type: Anim.DefaultSpatial } }`. Card `StyledRect` with `Colors.surface_container`, `radius: Appearance.radii.cardLarge`; content at `x: 16; y: 16`, Loader width/height = item implicit sizes; slide transform: offset from bar edge `12 * (1 - presence)`, presence animated 0→1 when active using `Anim` default spatial; opacity likewise.
- Loader registry: `Component { id: lockstatusComp; LockStatusPopout {} }`; `property var currentComp` switch on `displayedName` (other names return null until later tasks add them).
- Keyboard focus: `FocusScope { id: popoutFocus; anchors.fill: parent; focus: activeHere && Popouts.needsKeyboard; Keys.onEscapePressed: root.handleEscape(); Keys.onPressed: event => { if (event.key === Qt.Key_Backspace && root.displayedName === "traymenu" && contentLoader.item && contentLoader.item.handleBackspace && contentLoader.item.handleBackspace()) event.accepted = true; } }`. `handleEscape()`: if detachedMode === "winfo" → close; else if content item has `handleEscape()` and returns true → stop; else `Popouts.close()`. On `Popouts.needsKeyboard` becoming true or currentName change while active → `popoutFocus.forceActiveFocus()` (Connections; `Qt.callLater`).
- Hover: card `HoverHandler { id: cardHover; onHoveredChanged: Popouts.cardHovered(hovered) }` on the card Item (hover works over children); when not active/visible disabled.
- Mask: `maskX: activeHere && !detached ? placed.x : (detached ? winfoRect.x : 0)` etc; until Task 8 detached placeholder returns 0; expose for winfo later.
- Detached scrim placeholder for now: a full-screen `Rectangle { color: Qt.alpha(Colors.scrim, 0.5); visible: Popouts.detachedMode === "winfo" && activeHere }` with placeholder `Text` for Task 6; Task 8 replaces with WindowInfo loader.
- In `Frame.qml`: add `import qs.modules.popouts`; add `PopoutHost { id: popoutHost; screenName: root.modelData.name }`; add to `mask`: `Region { x: Math.round(popoutHost.maskX); y: Math.round(popoutHost.maskY); width: Math.round(popoutHost.maskWidth); height: Math.round(popoutHost.maskHeight) }` (keep old section region for now); update `WlrLayershell.keyboardFocus`: `((Drawers.current !== "" && drawerHere) || (Popouts.needsKeyboard && Popouts.screenName === modelData.name)) ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None`; add second focus grab:
```qml
HyprlandFocusGrab {
    id: popoutFocusGrab
    active: Popouts.needsFocusGrab && Popouts.screenName === root.modelData.name && !root.drawerGrabConflict
    windows: [root]
    onCleared: Popouts.close()
}
```
(Only one grab active: guard with `Drawers.current === "" && !drawerFocusGrab.active` or existing drawer focusGrab active only when Drawers current; since popouts/drawers exclusive, condition `Popouts.needsFocusGrab && Popouts.screenName === root.modelData.name && Drawers.current === ""`.) Note: pinning via IPC immediately activates grab; existing drawer IPC tests show grabs work with `qs ipc`.

- [ ] **Step 5: Verify**

Run: `node --test tests/js && tests/qml-smoke.sh && tests/popouts-smoke.sh`
Expected: all PASS, smoke clean.

- [ ] **Step 6: Commit**

```bash
git add quickshell/services/Popouts.qml quickshell/modules/popouts/PopoutHost.qml quickshell/modules/popouts/common quickshell/modules/popouts/LockStatusPopout.qml tests/popouts-smoke.sh quickshell/modules/frame/Frame.qml
git commit -m "Add floating popout state, host and lock status popout"
```

---

### Task 7: Audio popout

**Files:**
- Create: `quickshell/modules/popouts/AudioPopout.qml`
- Modify: `quickshell/modules/popouts/PopoutHost.qml`
- Modify: `tests/popouts-smoke.sh`

**Interfaces:**
- Consumes: `Audio` singleton (`sinks`, `sources`, `sink`, `source`, `volume`, `muted`, `setVolume`, `increment`, `decrement`, `setAudioSink`, `setAudioSource`, `deviceName`, `available`), `PopoutRow`, `PopoutHeading`, `PopoutActionButton`, `M3Slider`, `Settings`.
- Produces: popout component `AudioPopout { implicitWidth: 320 }`, registered as `"audio"`.

- [ ] **Step 1: Extend failing smoke test**

Add `"audio"` to the `for name in ...` list in `tests/popouts-smoke.sh`. Run `tests/popouts-smoke.sh`; expected FAIL (current empty/card not open).

- [ ] **Step 2: Implement `AudioPopout.qml`**

Root `ColumnLayout { id: root; spacing: 8; implicitWidth: 320 }`.
- `PopoutHeading { Layout.fillWidth: true; text: "Output device" }`; `Repeater { model: Audio.sinks; delegate: PopoutRow { required property var modelData; Layout.fillWidth: true; text: Audio.deviceName(modelData); selected: Audio.sink?.id === modelData.id; enabled: Audio.available; onClicked: Audio.setAudioSink(modelData) } }`; if `sinks.length === 0` show text `"No audio output available"` in on_surface_variant 13 px.
- `PopoutHeading { text: "Input device"; Layout.topMargin: 8 }`; Repeater over `Audio.sources` with `selected: Audio.source?.id === modelData.id`, `onClicked: Audio.setAudioSource(modelData)`; show `"No input devices found"` when empty.
- Volume label text: `Audio.muted ? "Volume (muted)" : "Volume (" + Math.round(Math.max(0, Math.min(1, Audio.volume)) * 100) + "%)"`; heading style.
- Slider item height 52 with `M3Slider { anchors.fill: parent; icon: Audio.icon; showValue: true; interactive: Audio.available; value: Math.max(0, Math.min(1, Audio.volume)); onMoved: value => Audio.setVolume(value) }` + `WheelHandler { enabled: Audio.available; onWheel: event => { if (event.angleDelta.y > 0) Audio.increment(); else if (event.angleDelta.y < 0) Audio.decrement(); event.accepted = true; } }` (ensure parent item receives wheel).
- `PopoutActionButton { Layout.fillWidth: true; Layout.topMargin: 8; text: "Open settings"; icon: "settings"; onClicked: { Popouts.close(); Settings.page = "services"; Settings.show(); } }`.

- [ ] **Step 3: Register component in `PopoutHost.qml`**

Add `Component { id: audioComp; AudioPopout {} }` and switch case `"audio"`.

- [ ] **Step 4: Verify**

Run: `tests/qml-smoke.sh && tests/popouts-smoke.sh`
Expected: PASS, clean logs.

- [ ] **Step 5: Commit**

```bash
git add quickshell/modules/popouts/AudioPopout.qml quickshell/modules/popouts/PopoutHost.qml tests/popouts-smoke.sh
git commit -m "Add audio popout"
```

---

### Task 8: Active-window popout and detached window info

**Files:**
- Create: `quickshell/modules/popouts/ActiveWindowPopout.qml`
- Create: `quickshell/modules/popouts/windowinfo/WindowInfo.qml`
- Create: `quickshell/modules/popouts/windowinfo/WindowPreview.qml`
- Create: `quickshell/modules/popouts/windowinfo/WindowDetails.qml`
- Create: `quickshell/modules/popouts/windowinfo/WindowActions.qml`
- Modify: `quickshell/modules/popouts/PopoutHost.qml`
- Modify: `tests/popouts-smoke.sh`

**Interfaces:**
- Consumes: `Hypr.activeToplevel`, `Hypr.activeWsNumber`, `Hypr.moveWindowToWorkspace`, `Hypr.toggleWindowFloat`, `Hypr.toggleWindowPin`, `Hypr.killWindow` (Task 4), `Quickshell.Widgets.ClippingWrapperRectangle`, `Quickshell.Wayland.ScreencopyView`.
- Produces: `ActiveWindowPopout { implicitWidth: 400 }`; `WindowInfo { property var client; property real availableHeight; property real screenWidth; property real screenHeight; implicitHeight/implicitWidth }`; `WindowPreview { property var client; property real screenWidth; property real screenHeight }`, `WindowDetails { property var client }`, `WindowActions { property var client }`; host detached rendering.

- [ ] **Step 1: Extend failing smoke test**

Add `"activewindow"` to `tests/popouts-smoke.sh` list; run expected FAIL.

- [ ] **Step 2: Implement `ActiveWindowPopout.qml`**

Root `Item`/`ColumnLayout` implicitWidth 400:
- If `Hypr.activeToplevel === null`: `ColumnLayout` with `MaterialIcon { icon: "web_asset_off"; size: 40; color: Colors.outline }` + Text "No active window" (color outline, 14 px).
- Else: details `RowLayout` (height ~40): app icon 36 px (heuristic lookup: `Quickshell.iconPath(Hypr.activeEntry?.icon ?? "", "image-missing")` with `Image` 36 px fallback MaterialIcon `"apps"`), column title (`activeToplevel.title`, 14 px medium, elide) + class (`lastIpcObject?.class ?? ""`, 13 px on_surface_variant, elide), chevron `IconButton`-like 32 px with `StateLayer`/`DashState` calling `Popouts.detach("winfo")`, icon `"chevron_right"`.
- Preview: `ClippingWrapperRectangle { radius: 16; color: "transparent"; implicitWidth: view.implicitWidth; implicitHeight: view.implicitHeight; ScreencopyView { id: view; captureSource: Hypr.activeToplevel?.wayland ?? null; live: visible; constraintSize: Qt.size(400, 400) } }` with Layout fill width; if wayland source null show placeholder box 400x225 surface_container_highest with icon.
- root `implicitHeight` from column layout.

- [ ] **Step 3: Implement windowinfo files**

- `WindowPreview.qml`: `Item` with properties `var client`, `real availableWidth`, `real availableHeight`; if `!client || !client.wayland`: centered column `MaterialIcon "web_asset_off"` large + Texts "No active client" (28 px medium outline) and "Try switching to a window" (14 px outline); else `ClippingWrapperRectangle` radius 16 color surface_container with `ScreencopyView { captureSource: client.wayland; live: visible; constraintSize: Qt.size(Math.max(1, availableHeight * aspect), availableHeight) }` where aspect = `Math.min(screenWidth/screenHeight, windowW/windowH)` with safe fallback; caption Text under preview centered `client ? (client.title + " on monitor " + (client.monitor?.name ?? "?") + " at " + x + ", " + y) : "No active client"` using `lastIpcObject?.at?.[0] ?? -1`.
- `WindowDetails.qml`: property `var client`; scrollable/`ColumnLayout` rows: title (`client?.title ?? "No active client"`, wrap, 18/medium centered), class (`lastIpcObject?.class ?? ""`, tertiary, 14, centered), 1 px secondary divider; rows with MaterialIcon 20 px + Text 14 px elided, colored accent per row: Address (`"Address: 0x" + (client?.address ?? "unknown")`), Position (`"Position: x, y"` from `at`, default -1), Size (`"Size: w x h"` from `size`, default -1), Workspace (`"Workspace: " + (client?.workspace?.name ?? "unknown")`), Monitor (`"Monitor: name (id) at x, y"` from `client?.monitor` fields default -1), Initial title, Initial class, Process id (`String(lastIpcObject?.pid ?? -1)`), Floating yes/no, Xwayland yes/no, Pinned yes/no, Fullscreen state (`fs === 0 ? "Fullscreen state: off" : fs === 1 ? "Fullscreen state: maximised" : fs !== undefined ? "Fullscreen state: on" : "Fullscreen state: unknown"`). All use optional chaining and defaults so null client never throws.
- `WindowActions.qml`: property `var client`, `property bool moveToWsExpanded: false`; header row "Move to workspace" + toggle button primary with `expand_more`/`keyboard_arrow_right`; `GridLayout { columns: 5; visible/preferredHeight/opacity gated by expanded }` with 10 buttons (`Repeater model: 10`): `wsId = Math.floor((Math.max(1, Hypr.activeWsNumber) - 1) / 10) * 10 + index + 1`, `isCurrent = client?.workspace?.address === String(wsId)`, disabled current, click `Hypr.moveWindowToWorkspace(client.address, wsId, true)`; button styled tonal tertiaryContainer / surface_container_highest for current. Bottom row buttons: Float/Tile (`Hypr.toggleWindowFloat(client.address)`, label based on `lastIpcObject?.floating`), Pin/Unpin shown only when floating (`Hypr.toggleWindowPin(client.address)`), Kill errorContainer (`Hypr.killWindow(client.address)`). Buttons are rounded 12 px pills/rect `StyledRect` with StateLayer and 14 px labels; disable all actions gracefully when `!client` (guard click).
- `WindowInfo.qml`: properties `var client`, `real availableHeight: 1080`, `real screenWidth: 1920`, `real screenHeight: 1080`; `implicitHeight: Math.round(availableHeight * 0.7)`; `RowLayout` margins 16 spacing 12: `WindowPreview { Layout.fillHeight: true; Layout.preferredWidth: ...; client: root.client; screenWidth: root.screenWidth; screenHeight: root.screenHeight }` (preferred width: 640 fallback when no client, else based on aspect ratio as in Caelestia: `view height * aspect + 24`; a fixed 640 preview column when no client), right column `Layout.preferredWidth: 500; Layout.fillHeight: true`: `StyledRect` details card surface_container radius 24 clip true fill height with `WindowDetails { client: root.client }`, and below `StyledRect` actions card surface_container radius 24 height actions implicitHeight with `WindowActions { client: root.client }`. `implicitWidth: layout.implicitWidth`.

- [ ] **Step 4: Wire detach in `PopoutHost.qml`**

Add activewindow component to registry. Replace Task 6 detached placeholder:
- Scrim `Rectangle` full host `color: Qt.alpha(Colors.scrim, 0.5)`, `opacity: activeHere && Popouts.detachedMode === "winfo" ? 1 : 0` with Behavior, visible opacity>0.001.
- Floating card hidden when `Popouts.detachedMode === "winfo"`.
- `Loader { id: winfoLoader; active: Popouts.detachedMode === "winfo"; sourceComponent: winfoComp }` with `WindowInfo { client: Hypr.activeToplevel; availableHeight: root.height; screenWidth: root.width; screenHeight: root.height }`; position via `PopoutGeometry.centered({ width: root.width, height: root.height, itemWidth: item ? item.implicitWidth : 0, itemHeight: item ? item.implicitHeight : 0 })`; Loader width/height = item implicit sizes; opacity transition default effects; `maskX/Y/Width/Height` returns centered rect when detached and active.
- Esc while detached closes (`handleEscape` already). While detached disable/hide floating card interactions.
- Note: `WindowInfo` uses `Colors.surface_container` cards on scrim; no outer card background.

- [ ] **Step 5: Verify**

Run: `tests/qml-smoke.sh && tests/popouts-smoke.sh`
Expected: PASS; clean logs. Manually on the live shell (or note for final verification): open active window popout, click chevron, check live preview/details/buttons and Esc/outside close.

- [ ] **Step 6: Commit**

```bash
git add quickshell/modules/popouts/ActiveWindowPopout.qml quickshell/modules/popouts/windowinfo quickshell/modules/popouts/PopoutHost.qml tests/popouts-smoke.sh
git commit -m "Add active window popout and window info view"
```

---

### Task 9: Network popout and wireless password dialog

**Files:**
- Create: `quickshell/modules/popouts/NetworkPopout.qml`
- Create: `quickshell/modules/popouts/NetworkWirelessList.qml`
- Create: `quickshell/modules/popouts/NetworkEthernetList.qml`
- Create: `quickshell/modules/popouts/WirelessPasswordPopout.qml`
- Modify: `quickshell/modules/popouts/PopoutHost.qml`
- Modify: `tests/popouts-smoke.sh`

**Interfaces:**
- Consumes: `Nmcli` (`available`, `wifiEnabled`, `networks`, `ethernetDevices`, `active`, `activeEthernet`, `connecting`, `connectingSsid`, `scanning`, `setWifiEnabled`, `connect`, `disconnect`, `disconnectFromNetwork`, `forget`, `rescanWifi`, `connectEthernet`, `disconnectEthernet`, `passwordRequired` signal, `connectionFailed` signal), `Popouts.openPassword/backToNetwork/passwordNetwork`, `IconRules.networkIcon`, `PopoutHelpers`, `NmcliParse.js` (`securityRequiresPassword`).
- Produces: `NetworkPopout { implicitWidth: 320 }`, `NetworkWirelessList`, `NetworkEthernetList`, `WirelessPasswordPopout { implicitWidth: 400 }`, registered as `"network"` and `"wirelesspassword"`.

- [ ] **Step 1: Extend failing smoke test**

Add `"network"` and `"wirelesspassword"` to `tests/popouts-smoke.sh`; run expected FAIL.

- [ ] **Step 2: Implement `NetworkWirelessList.qml`**

Root `ColumnLayout { spacing: 8 }`:
- `PopoutHeading { text: "Wireless" }`
- `PopoutToggle { Layout.fillWidth: true; label: "Enabled"; checked: Nmcli.wifiEnabled; enabled: Nmcli.available; onToggled: checked => Nmcli.setWifiEnabled(checked) }`
- Count Text `Nmcli.networks.length === 1 ? "1 network available" : Nmcli.networks.length + " networks available"` (13 px on_surface_variant).
- If `!Nmcli.available`: Text "NetworkManager unavailable" (13 px on_surface_variant).
- Repeater over `Helpers.sortNetworksForPopout(Nmcli.networks).slice(0, 8)` (import `../../services/PopoutHelpers.js as Helpers`, `../../services/NmcliParse.js as Parse`, `../../services/IconRules.js as IconRules`): row `Item` height 36:
  - `RowLayout anchors.fill: parent; spacing: 8`: MaterialIcon signal `IconRules.networkIcon(net.signal, false)` (color primary if active else on_surface_variant), MaterialIcon `"lock"` visible when `Parse.securityRequiresPassword(net.security)` size 16, Text SSID elided fill (14 px, medium if active, color primary if active else on_surface), connect button Item 28x28 circle with background conditional primary when active / transparent; `CircularSpinner { anchors.centerIn: parent; size: 18; running: net.connecting }` visible; MaterialIcon `net.active ? "link_off" : "link"` opacity net.connecting ? 0 : 1 size 18 color active ? on_primary : on_surface; click `DashState`/`MouseArea` disabled if net.connecting or !Nmcli.wifiEnabled; click handler: if net.active → `Nmcli.disconnectFromNetwork()`; else if net.saved || !Parse.securityRequiresPassword(net.security) → `Nmcli.connect(net.ssid, "")`; else → `Popouts.openPassword(net)`.
- Rescan button height 40 primaryContainer rounded 20, RowLayout centered with wifi_find icon + "Rescan networks" + CircularSpinner overlay running Nmcli.scanning; clickable `DashState` disabled when `Nmcli.scanning || !Nmcli.wifiEnabled` calling `Nmcli.rescanWifi()`.

- [ ] **Step 3: Implement `NetworkEthernetList.qml`**

Root `ColumnLayout { spacing: 8 }`: heading "Ethernet"; count text `Nmcli.ethernetDevices.length === 1 ? "1 device available" : Nmcli.ethernetDevices.length + " devices available"`; Repeater over sorted copy `[...Nmcli.ethernetDevices].sort((a,b) => (b.connected - a.connected) || (a.name || "").localeCompare(b.name || "")).slice(0,8)`: row height 36 with cable icon (color primary if connected else on_surface_variant), name Text fill (device.name || "Unknown", medium primary when connected), connect/disconnect button same circular style showing link_off/link; on click if connected and device.connection nonempty → `Nmcli.disconnectEthernet(device.connection, () => {})` else → `Nmcli.connectEthernet(device.connection || "", device.name || "", () => {})`. Hide section/list when no ethernet devices (count 0 still shown? show count + no rows is fine).

- [ ] **Step 4: Implement `NetworkPopout.qml`**

Root `ColumnLayout { id: root; spacing: 8; implicitWidth: 320 }`; `property string view: Nmcli.activeEthernet ? "ethernet" : "wireless"`; `Loader`/conditional instantiate `NetworkWirelessList` when view==="wireless" and `NetworkEthernetList` when "ethernet" (Layout fill width; use two Loaders or visible gating so both compile). `Connections { target: Nmcli; function onPasswordRequired(network) { if (Popouts.currentName === "network" && Popouts.screenName !== "") Popouts.openPassword(network); } }`.

- [ ] **Step 5: Implement `WirelessPasswordPopout.qml`**

Root `ColumnLayout { id: root; spacing: 12; implicitWidth: 400 }`; imports `../../services/PopoutHelpers.js as Helpers`, `qs.services`.
- Properties `readonly property var network: Popouts.passwordNetwork`, `property string buffer: ""`, `property bool connecting: false`, `property bool hasError: false`.
- Lock icon material `"lock"` size 48 centered; Text "Enter password" (16 medium); Text `"Network: " + (network && network.ssid ? network.ssid : "Unknown network")` (13 outline); status Text visible when connecting || hasError: connecting → "Connecting...", hasError → "Connection failed. Please check your password and try again." color error if hasError else on_surface_variant, wrap.
- `FocusScope { id: field; focus: true; activeFocusOnTab: true; implicitHeight: 48; Layout.fillWidth: true; Keys.onPressed: event => { ... } }`; background StyledRect surface_container_highest/radius 16 (or surface_container with border 4 primary/error/1 outline) with `Behavior` colors; placeholder Text "Password" outline mono center visible buffer === ""; dots `Row` centered: Repeater over `root.buffer.split("")` delegate Rectangle 10x10 radius 5 color on_surface with simple opacity/scale Behavior; `MouseArea`/`DashState` click forces field focus; Keys handler:
  - Esc → call `back()` (Popouts.backToNetwork()) accept.
  - Enter/Return → if `canConnect()` call `submit()`, accept.
  - Backspace → `buffer = Helpers.editPassword(buffer, {type:"backspace", ctrl: event.modifiers & Qt.ControlModifier})`; clear hasError if typing; accept.
  - Tab → `event.accepted = false; return`.
  - printable `event.text` length > 0 → `buffer = Helpers.editPassword(buffer, {type:"append", text:event.text})`; if hasError clear; accept.
- Helper functions: `canConnect()`: `root.network && root.network.ssid && Helpers.canConnectPassword(root.buffer, root.connecting)`; `submit()`: guard canConnect; `connecting=true; hasError=false; Nmcli.connect(network.ssid, buffer)`; `back()`: `Popouts.backToNetwork()`; `handleEscape(): bool { root.back(); return true; }`.
- RowLayout buttons: Cancel (secondaryContainer overlay; label "Cancel"; click back) and Connect (primary; label `connecting ? "Connecting..." : "Connect"`; enabled `canConnect()`; click submit) — use styled pill Items height 40 with StateLayer/DashState, or `PopoutActionButton` variants; implement two local pill buttons.
- Component.onCompleted: `field.forceActiveFocus()`. Connections target Nmcli: `onConnectionFailed(ssid)`: if network && root.connecting && ssid.toLowerCase() === network.ssid.toLowerCase() → connecting=false; hasError=true; buffer=""; Nmcli.forget(ssid); `onActiveChanged()`: if root.connecting && network && Nmcli.active && Nmcli.active.ssid && ssid lowercase trim equals network ssid lowercase trim → connecting=false; Popouts.backToNetwork(). Note Nmcli.connect emits connectionFailed on wrong password even with password; password flow uses that.
- Host registry add network + wirelesspassword components. Note host `handleEscape` calls item.handleEscape for password; field keys also handle Esc while focused.

- [ ] **Step 6: Verify**

Run: `node --test tests/js && tests/qml-smoke.sh && tests/popouts-smoke.sh`
Expected: PASS clean.

- [ ] **Step 7: Commit**

```bash
git add quickshell/modules/popouts/NetworkPopout.qml quickshell/modules/popouts/NetworkWirelessList.qml quickshell/modules/popouts/NetworkEthernetList.qml quickshell/modules/popouts/WirelessPasswordPopout.qml quickshell/modules/popouts/PopoutHost.qml tests/popouts-smoke.sh
git commit -m "Add network and wireless password popouts"
```

---

### Task 10: Bluetooth and battery popouts

**Files:**
- Create: `quickshell/modules/popouts/BluetoothPopout.qml`
- Create: `quickshell/modules/popouts/BluetoothDeviceRow.qml`
- Create: `quickshell/modules/popouts/BatteryPopout.qml`
- Modify: `quickshell/modules/popouts/PopoutHost.qml`
- Modify: `tests/popouts-smoke.sh`

**Interfaces:**
- Consumes: `Bluetooth` service (`available`, `enabled`, `discovering`, `devices`, `setEnabled`, `setDiscovering`, `isLoading`), `IconRules` (`bluetoothIcon`, `batteryIcon`), `PopoutHelpers.formatDuration`, `Battery`/UPower (`PowerProfiles`, `PowerProfile`, `PerformanceDegradationReason`), `Settings`.
- Produces: `BluetoothPopout { implicitWidth: 300 }`, `BluetoothDeviceRow { property var device }`, `BatteryPopout { implicitWidth: 250 }`, registered as `"bluetooth"` and `"battery"`.

- [ ] **Step 1: Extend failing smoke test**

Add `"bluetooth"` and `"battery"` to `tests/popouts-smoke.sh`; run expected FAIL.

- [ ] **Step 2: Implement `BluetoothDeviceRow.qml`**

Root `Item` implicitHeight 36, property `var device`; `RowLayout anchors.fill parent spacing 8`:
- icon `MaterialIcon icon: IconRules.bluetoothIcon(device?.icon ?? "")` size 20 color on_surface; name Text fill elided 14 px `device?.name || device?.deviceName || device?.address || "Bluetooth device"`;
- battery icon visible when `device?.connected`: `MaterialIcon icon: device?.batteryAvailable ? IconRules.batteryIcon(device.battery, false) : "battery_alert"` size 18 color `device?.batteryAvailable && device.battery < 0.2 ? Colors.error : Colors.on_surface_variant`;
- connect button Item 28x28: circular background (primary when connected else transparent), `CircularSpinner` visible `Bluetooth.isLoading(device)`, MaterialIcon `device?.connected ? "link_off" : "link"` opacity loading ? 0 : 1 color connected ? on_primary : on_surface, `StateLayer`/`DashState` disabled loading/!device onClicked `device.connected = !device.connected`;
- forget button 28x28 visible when `device?.paired`: MaterialIcon "delete" size 18 on_surface_variant; click `device.forget()`.

- [ ] **Step 3: Implement `BluetoothPopout.qml`**

Root `ColumnLayout { spacing: 8; implicitWidth: 300 }`: heading "Bluetooth"; `PopoutToggle { label: "Enabled"; checked: Bluetooth.enabled; enabled: Bluetooth.available; onToggled: checked => Bluetooth.setEnabled(checked) }`; `PopoutToggle { label: "Discovering"; checked: Bluetooth.discovering; enabled: Bluetooth.available && Bluetooth.enabled; onToggled: checked => Bluetooth.setDiscovering(checked) }`; count Text from devices: connected count `devices.filter(d => d.connected).length`; `Bluetooth.devices.length + " device(s) available"` style: if connected>0 `"N devices available (M connected)"` singular-aware: 1 device vs N devices; color on_surface_variant 13 px; Repeater over `Bluetooth.devices.slice(0, 5)` delegate `BluetoothDeviceRow { required property var modelData; Layout.fillWidth: true; device: modelData }`; if `!Bluetooth.available`: Text "Bluetooth unavailable" 13 px on_surface_variant (toggles disabled); action button "Open settings" icon settings → `Popouts.close(); Settings.page = "services"; Settings.show()`.

- [ ] **Step 4: Implement `BatteryPopout.qml`**

Import `Quickshell.Services.UPower`, `../../services/PopoutHelpers.js as Helpers`.
Root `ColumnLayout { spacing: 12; implicitWidth: 250 }`.
Helper JS functions in file: `formatSeconds(seconds)` returns `Helpers.formatDuration(Math.max(0, Math.round(Number(seconds) || 0)))`; `profileName(profile)` switch `PowerProfile.Balanced` "Balanced", Performance "Performance", PowerSaver "Power saver", default "Unknown"; `degradationText(reason)` switch `PerformanceDegradationReason.HighTemperature` "The device is too hot", LapDetected "The device is on a lap", default "Unknown reason".
- Line 1: `const dev = UPower.displayDevice;` `dev && dev.isLaptopBattery ? "Remaining: " + Math.round((dev.percentage ?? 0) * 100) + "%" : "No battery detected"` (14 px).
- Line 2 (wrap): if `!dev || !dev.isLaptopBattery` → `"Power profile: " + profileName(PowerProfiles.profile)`; else if `UPower.onBattery` → `const time = formatSeconds(dev.timeToEmpty); return time ? "Time remaining: " + time : "Calculating remaining battery life..."`; else if `(dev.timeToFull ?? 0) > 0` → `"Time until charged: " + formatSeconds(dev.timeToFull)`; else if `Math.round((dev.percentage ?? 0) * 100) === 100` → `"Fully charged!"`; else `"Calculating time until charged..."`.
- Degradation warning visible `PowerProfiles.degradationReason !== PerformanceDegradationReason.None`: `StyledRect { color: Colors.error; radius: 16; implicitHeight: col.implicitHeight + 24; implicitWidth: parent.width? Layout.fillWidth: true }` with Row warning icons + Text "Performance degraded" (Colors.on_error, medium), below Text degradationText(...) on_error; all inside warning column centered.
- Profile switcher: `StyledRect` background `Colors.surface_container_highest` radius 999? (use `height / 2`) height 44; `Layout.alignment: Qt.AlignHCenter`; width 3*40 + 12 = 132; `property int selectedIdx`: 0 PowerSaver, 1 Balanced, 2 Performance derived from `PowerProfiles.profile`; indicator `StyledRect { color: Colors.primary; radius: height / 2; height: 36; width: 36; x: 4 + selectedIdx * 40; y: 4; Behavior on x { Anim {} } }`; three `Item`s 40x40 each with `StateLayer`/`DashState` radius full `onClicked: PowerProfiles.profile = [PowerProfile.PowerSaver, PowerProfile.Balanced, PowerProfile.Performance][index]`; icons `["energy_savings_leaf","balance","rocket_launch"]`; selected color on_primary else on_surface_variant. Leave the switcher visible even when `PowerProfiles.hasPerformanceProfile` is false; property assignment is a no-op and must not throw/log.

- [ ] **Step 5: Register in host and verify**

Add bluetooth/battery components in `PopoutHost.qml`. Run `node --test tests/js && tests/qml-smoke.sh && tests/popouts-smoke.sh`; expected PASS clean.

- [ ] **Step 6: Commit**

```bash
git add quickshell/modules/popouts/BluetoothPopout.qml quickshell/modules/popouts/BluetoothDeviceRow.qml quickshell/modules/popouts/BatteryPopout.qml quickshell/modules/popouts/PopoutHost.qml tests/popouts-smoke.sh
git commit -m "Add bluetooth and battery popouts"
```

---

### Task 11: Keyboard layout and tray menu popouts

**Files:**
- Create: `quickshell/modules/popouts/KbLayoutPopout.qml`
- Create: `quickshell/modules/popouts/TrayMenuPopout.qml`
- Modify: `quickshell/modules/popouts/PopoutHost.qml`
- Modify: `tests/popouts-smoke.sh`

**Interfaces:**
- Consumes: `Keyboard` (`layouts`, `activeLayoutIndex`, `activeLayoutLabel`, `refreshLayouts`, `switchToLayout`), `KbLayoutParse.visibleLayouts/isLayoutDisabled`, `Toaster`, `Config.utilities.toasts.kbLimit`, `Popouts.trayItem/trayDepth`, `QsMenuOpener`, `Quickshell.Widgets.IconImage`.
- Produces: `KbLayoutPopout { implicitWidth: 320 }`, `TrayMenuPopout { implicitWidth: 300; function handleEscape(): bool; function handleBackspace(): bool }`, registered as `"kblayout"` and `"traymenu"`.

- [ ] **Step 1: Extend failing smoke test**

Add `"kblayout"` to the loop; after the loop run `ipc popouts open traymenu; sleep 0.2; [ -z "$(ipc popouts current)" ]` (no tray item set → no-op). Run expected FAIL.

- [ ] **Step 2: Implement `KbLayoutPopout.qml`**

Root `ColumnLayout { spacing: 8; implicitWidth: 320 }`; import `../../services/KbLayoutParse.js as KbParse`.
Component.onCompleted: `Keyboard.refreshLayouts(); if (Keyboard.layouts.length > 4 && Config.utilities.toasts.kbLimit) Toaster.toast("Keyboard layout limit", "XKB supports only 4 layouts at a time", "warning");`
Heading Text "Keyboard layouts" (14 medium).
- `ListView { Layout.fillWidth: true; interactive: true; clip: true; implicitHeight: Math.min(contentHeight, 320); spacing: 4; model: KbParse.visibleLayouts(Keyboard.layouts, Keyboard.activeLayoutIndex); delegate: Item { required property var modelData; width: ListView.view.width; height: 36; readonly property bool isDisabled: KbParse.isLayoutDisabled(modelData.layoutIndex); DashState { anchors.fill: parent; radius: 18; disabled: isDisabled; onClicked: Keyboard.switchToLayout(modelData.layoutIndex) } Text { anchors.verticalCenter: parent.verticalCenter; anchors.left: parent.left; anchors.leftMargin: 12; anchors.right: parent.right; anchors.rightMargin: 12; text: modelData.label; elide: Text.ElideRight; opacity: isDisabled ? 0.4 : 1; color: Colors.on_surface; font ... } HoverHandler { id: hover } ToolTip.visible: isDisabled && hover.hovered; ToolTip.text: "XKB limitation: maximum 4 layouts allowed" } }` (import `QtQuick.Controls` for ToolTip).
- Divider Rectangle height 1 `Colors.on_surface_variant` opacity 0.35 visible `Keyboard.activeLayoutLabel.length > 0`; active row `RowLayout` visible same: MaterialIcon "keyboard" primary size 20 + Text activeLayoutLabel primary medium elide fill. Optional pop scale on activeLabel change; ensure no errors.
- If `Keyboard.layouts.length === 0`: Text "Keyboard layouts unavailable" on_surface_variant 13 px.

- [ ] **Step 3: Implement `TrayMenuPopout.qml`**

Root `ColumnLayout { id: root; spacing: 4; implicitWidth: 300 }`; import `Quickshell`, `Quickshell.Widgets`, `qs.services`, `qs.components`, `qs.config`.
- `property var stack: []`; `readonly property var trayItem: Popouts.trayItem`; `readonly property var currentMenu: root.stack.length > 0 ? root.stack[root.stack.length - 1] : (root.trayItem ? root.trayItem.menu : null)`.
- `QsMenuOpener { id: opener; menu: root.currentMenu }`; `Component.onCompleted: Qt.callLater(() => { if (!opener.children || opener.children.length === 0) Popouts.close(); })`.
- Connections to Popouts: `onTrayItemChanged` → `root.stack = []; Popouts.setTrayDepth(0);` (guard if currentName traymenu).
- Repeater `model: opener.children`: delegate `Item { required property var modelData; width: ListView? root.width; height: modelData.isSeparator ? 1 : 36; property var entry: modelData }`: separator Rectangle height 1 color outlineVariant; else RowLayout anchors.fill spacing 8: optional icon (if `entry.icon && entry.icon.length > 0` IconImage `implicitSize: 18; source: entry.icon`), Text label (`String(entry.text || "").replace(/_(?!_)/g, "")` Caelestia mnemonic stripping? Use same; elided; color `entry.enabled ? Colors.on_surface : Colors.outline`; 14 px), optional expand MaterialIcon "chevron_right" size 18 if `entry.hasChildren`; full-size DashState disabled `!entry.enabled` onClicked: if hasChildren → `root.stack = root.stack.concat([entry]); Popouts.setTrayDepth(root.stack.length);` else `{ entry.triggered(); Popouts.close(); }`.
- Back row visible `root.stack.length > 0`: `StyledRect` secondaryContainer height 36 radius 18 with `DashState` onClicked `root.popSubmenu()` and RowLayout centered: MaterialIcon "chevron_left" + Text "Back" color on_secondary_container; `function popSubmenu(): void { if (root.stack.length === 0) return; root.stack = root.stack.slice(0, -1); Popouts.setTrayDepth(root.stack.length); }`; `function handleEscape(): bool { if (root.stack.length > 0) { root.popSubmenu(); return true; } return false; }`; `function handleBackspace(): bool { if (root.stack.length > 0) { root.popSubmenu(); return true; } return false; }`.
- Transition on stack change: wrap Repeater rows in `Item`/Column with `opacity: ...`? Accept simple `Behavior`/`ParallelAnimation` optional; ensure card size updates and `implicitHeight` reflects rows; host animates height.

- [ ] **Step 4: Register in host and verify**

Add kblayout/traymenu components in `PopoutHost.qml`; host `handleBackspace` already forwards to tray item. Run `node --test tests/js && tests/qml-smoke.sh && tests/popouts-smoke.sh`; expected PASS clean.

- [ ] **Step 5: Commit**

```bash
git add quickshell/modules/popouts/KbLayoutPopout.qml quickshell/modules/popouts/TrayMenuPopout.qml quickshell/modules/popouts/PopoutHost.qml tests/popouts-smoke.sh
git commit -m "Add keyboard layout and tray menu popouts"
```

---

### Task 12: Logo module and tray parity

**Files:**
- Create: `quickshell/modules/frame/bar/OsIcon.qml`
- Create: `tests/js/bar-logo-tray.test.mjs`
- Modify: `quickshell/modules/frame/Bar.qml`
- Modify: `quickshell/modules/frame/bar/Tray.qml`
- Modify: `quickshell/modules/settings/pages/BarPage.qml`

**Interfaces:**
- Consumes: `Config.general.logo`, `SystemInfo.isArch`, `ArchIcon`, `PopoutHelpers` (`filterTrayEntries`, `resolveTrayIcon`), `Popouts` (`hoverTrayEnter`, `hoverLeave`, `togglePinnedTray`), `Config.bar.tray.iconSubs/hiddenIcons`, `Popouts.trayItem`.
- Produces: `OsIcon { signal clicked }` (implicitWidth/Height ~28); Bar child signals from Tray: `trayPopoutHovered(var item, real x, real y, bool entered)`, `trayPopoutRequested(var item, real x, real y)` in Bar/window coords via `anchorRoot` property; Tray uses filtered `entries`.

- [ ] **Step 1: Write failing source test** `tests/js/bar-logo-tray.test.mjs`:

```js
import test from "node:test";
import assert from "node:assert";
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../..");
const read = rel => fs.readFileSync(path.join(root, rel), "utf8");

test("logo module is wired into the bar and settings", () => {
    const bar = read("quickshell/modules/frame/Bar.qml");
    const osIcon = read("quickshell/modules/frame/bar/OsIcon.qml");
    const page = read("quickshell/modules/settings/pages/BarPage.qml");
    assert.match(bar, /"logo"/);
    assert.match(bar, /logoComp/);
    assert.match(osIcon, /Config\.general\.logo/);
    assert.match(osIcon, /ArchIcon/);
    assert.match(page, /knownModules[\s\S]*"logo"/);
    assert.match(page, /logo:\s*\{\s*label:/);
    assert.match(page, /Config\.bar\.modules\s*=/);
});

test("tray filters hidden/passive icons and exposes popout signals", () => {
    const tray = read("quickshell/modules/frame/bar/Tray.qml");
    const bar = read("quickshell/modules/frame/Bar.qml");
    assert.match(tray, /filterTrayEntries/);
    assert.match(tray, /resolveTrayIcon/);
    assert.match(tray, /signal trayPopoutHovered/);
    assert.match(tray, /signal trayPopoutRequested/);
    assert.match(tray, /anchorRoot/);
    assert.ok(!tray.includes("TrayMenu"));
    assert.match(bar, /hoverTrayEnter/);
    assert.match(bar, /togglePinnedTray/);
});
```

Run: `node --test tests/js/bar-logo-tray.test.mjs`
Expected: FAIL (missing files/markers).

- [ ] **Step 2: Implement `OsIcon.qml` and wire logo module**

`OsIcon.qml`: root `Item` implicitWidth/implicitHeight 28; properties `readonly property string logoPath`: expand `Config.general.logo` (trim; `~/` → `Quickshell.env("HOME") + slice(1)`); if non-empty `Image { anchors.centerIn: parent; width: 24; height: 24; source: "file://" + root.logoPath; sourceSize: Qt.size(48,48); fillMode: Image.PreserveAspectFit; smooth: true; visible: status === Image.Ready }`; else if `SystemInfo.isArch` → `ArchIcon { anchors.centerIn: parent; size: 24; color: Colors.tertiary }`; else MaterialIcon "computer" size 22 color Colors.tertiary; `DashState { anchors.fill: parent; radius: width/2; onClicked: root.clicked() }`.
In `Bar.qml`: add `"logo"` to `known` modules; add `Component { id: logoComp; OsIcon { onClicked: root.launcherRequested() } }`; switch case `"logo"` returns logoComp. Do NOT add logo to default modules/disabled.
In `BarPage.qml`: add `"logo"` to `knownModules` and `moduleMeta` entry `logo: { label: "Logo", icon: "auto_awesome", description: "Distro or configured logo toggling the launcher." }`; change `isModuleEnabled(name)` to return false for a known module not present in `Config.bar.modules` except legacy `"tray"` (which keeps previous absent-default behavior); change `setModuleEnabled(name, enabled)` so enabling a module appends/inserts it into `Config.bar.modules` in known order when absent; change `moveModule` so saving the reordered list only includes modules present in old `Config.bar.modules` or currently enabled (so moving any module cannot accidentally add logo). Update `resetPage`/SettingsDefaults untouched. Verify shell starts and BarPage still compiles (smoke).

- [ ] **Step 3: Implement Tray parity in `Tray.qml`**

- Import `../../services/PopoutHelpers.js as Helpers` and `qs.components` already; remove old menu state/menuLoader/openMenu/closeMenu references.
- `property Item anchorRoot: null`; `readonly property var entries`: map `SystemTray.items?.values ?? []` to `{ item, id: item.id, passive: item.status === Status.Passive, hasMenu: item.hasMenu }` then `Helpers.filterTrayEntries(mapped, Config.bar.tray.hiddenIcons ?? [])`; `count: entries.length`; `hasItems: count > 0`; Repeater `model: root.entries`; delegate `required property var modelData; readonly property var trayItem: modelData.item`; icon source via function `resolveIcon(id, icon)` using `Helpers.resolveTrayIcon(id, icon ?? "", Config.bar.tray.iconSubs ?? [])`: image → `Qt.resolvedUrl(value)`, icon → `Quickshell.iconPath(value, true) || ""`, themed → `Quickshell.iconPath(themed, true) || Qt.resolvedUrl("file://" + fallback)`, fallback `""`.
- Cell mouse: `onContainsMouseChanged` when item hasMenu and `Config.bar.popouts.tray`: compute point `const p = trayCell.mapToItem(root.anchorRoot || root, trayCell.width/2, trayCell.height/2); root.trayPopoutHovered(trayItem, p.x, p.y, containsMouse)`; `onClicked`:
  - Left: if `item.onlyMenu && item.hasMenu && Config.bar.popouts.tray` → emit `trayPopoutRequested(item, p.x, p.y)`; else if `item.onlyMenu && item.hasMenu` (no popout) → `item.activate()`; else `item.activate()`.
  - Middle: `item.secondaryActivate()`.
  - Right: if `item.hasMenu && Config.bar.popouts.tray` → `trayPopoutRequested(item, p.x,p.y)`; else `item.secondaryActivate()`.
  Keep scroll wheel `item.scroll(...)`.
- `visible: hasItems`; `trayItemCount` count matches filtered. Keep compact expand behavior.

- [ ] **Step 4: Wire Tray signals in `Bar.qml`**

In `trayComp`: `Tray { screen: root.screen; vertical: root.vertical; edge: root.edge; anchorRoot: root; onTrayPopoutHovered: (item, x, y, entered) => { if (entered) Popouts.hoverTrayEnter(root.screen.name, x, y, item); else Popouts.hoverLeave(); } onTrayPopoutRequested: (item, x, y) => Popouts.togglePinnedTray(root.screen.name, x, y, item) }`.

- [ ] **Step 5: Verify**

Run: `node --test tests/js && tests/qml-smoke.sh && tests/popouts-smoke.sh`; expected PASS clean.

- [ ] **Step 6: Commit**

```bash
git add quickshell/modules/frame/bar/OsIcon.qml tests/js/bar-logo-tray.test.mjs quickshell/modules/frame/Bar.qml quickshell/modules/frame/bar/Tray.qml quickshell/modules/settings/pages/BarPage.qml
git commit -m "Add logo module and tray parity"
```

---

### Task 13: Workspace extras

**Files:**
- Create: `quickshell/modules/frame/bar/GapMarkers.qml`
- Create: `quickshell/modules/frame/bar/SpecialWorkspaces.qml`
- Create: `tests/js/workspaces-qml.test.mjs`
- Modify: `quickshell/modules/frame/bar/Workspaces.qml`
- Modify: `quickshell/modules/frame/bar/workspaces/WorkspaceCell.qml`
- Modify: `tests/js/file-size.test.mjs` (add new workspace files)

**Interfaces:**
- Consumes: `Hypr.toplevelsForWs`, `Hypr.workspaceByAddress`, `Hypr.specialWorkspaceFor`, `Hypr.isSpecialWorkspace`, `Hypr.trimWsName`, `Hypr.activeAddress` / `activeToplevel`, `Hypr.toggleSpecial`, `WorkspaceFormat`, `IconRules.matchIconRuleList`.
- Produces: `Workspaces` using address-keyed cells; `WorkspaceCell` props: `address`, `current`, `windows`, `occupied`, `iconCount`, `activePill`, `vertical`, `displayType`, `labelText`, `iconName`, `occupiedBg`, `maxWindowIcons`, `onOtherMonitor`, sizes, `focusedShapes`, `showGapBefore`/`gapSpacing`; `GapMarkers { vertical: bool }`; `SpecialWorkspaces { monitor, vertical, ... }`.

- [ ] **Step 1: Write failing source test** `tests/js/workspaces-qml.test.mjs`:

```js
import test from "node:test";
import assert from "node:assert";
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../..");
const read = rel => fs.readFileSync(path.join(root, rel), "utf8");

test("workspaces use address-keyed parity helpers", () => {
    const ws = read("quickshell/modules/frame/bar/Workspaces.qml");
    const cell = read("quickshell/modules/frame/bar/workspaces/WorkspaceCell.qml");
    const special = read("quickshell/modules/frame/bar/SpecialWorkspaces.qml");
    assert.match(ws, /WorkspaceFormat/);
    assert.match(ws, /Hypr\.toplevelsForWs/);
    assert.match(ws, /SpecialWorkspaces/);
    assert.match(ws, /ignoredTags/);
    assert.match(ws, /toggleSpecial/);
    assert.match(cell, /labelText/);
    assert.match(cell, /iconName/);
    assert.match(cell, /GapMarkers/);
    assert.match(special, /specialWorkspaceIcons/);
    assert.match(special, /showWindowsOnSpecialWorkspaces/);
    assert.ok(fs.existsSync(path.join(root, "quickshell/modules/frame/bar/GapMarkers.qml")));
});
```

Run: `node --test tests/js/workspaces-qml.test.mjs`
Expected: FAIL (missing files/markers).

- [ ] **Step 2: Update `WorkspaceCell.qml`**

Replace numeric/`wsId`/`style`/`shapesStyle` assumptions with props above. Indicator rendering:
- `displayType === "shapes"`: existing `MorphShape` (visible when displayType shapes; scale current 2/3, occupied 1/3, else 1/4).
- `displayType === "dots"`: existing 8px dot.
- `displayType === "text"`: Text `root.labelText` 14 px, color fgColor, weight current/occupied medium.
- `displayType === "icons"`: if `root.iconName.length > 0` MaterialIcon `icon: iconName` size 20 color fgColor; else fallback Text labelText.
- Keep fgColor/iconColor logic; `iconColor` for window icons uses custom windowIcons icons passed by parent? Currently WorkspaceCell computes symbol via `Hypr.appCategoryIcon(appId)` (which now consults custom windowIcons). Keep using Hypr.appCategoryIcon (Task 4) so window icons honor rules. Windows array addresses from parent; `toplevel` data still works.
- Add `GapMarkers { visible: root.showGapBefore; vertical: root.vertical; x: root.vertical ? 0 : -root.gapSpacing/2; y: root.vertical ? -root.gapSpacing/2 : 0; width: root.vertical ? root.width : 1; height: root.vertical ? 1 : root.height; color: Colors.outline; opacity: 0.8 }`.
- Keep cell MouseArea clicked signal; onOtherMonitor etc.

- [ ] **Step 3: Update `Workspaces.qml`**

Refactor from IDs to addresses per design:
- `monitor: Hypr.monitorFor(screen)`; `activeWorkspace: monitor?.activeWorkspace`; `activeAddress: activeWorkspace?.address ?? ""`; `onSpecial: !!Hypr.specialWorkspaceFor(monitor)`.
- `workspaceAddresses`: touch `Hyprland.toplevels?.values?.length ?? 0` and `Hypr.workspaces?.values?.length ?? 0` for reactivity; if `showUnoccupied`: offset = `Math.floor((Math.max(1, Number(activeAddress) || 0) - 1) / count) * count`, return `String(offset + i + 1)` for `count`; else filter `Hypr.workspaces?.values ?? []` to `Number.isInteger(Number(w.address)) && (perMonitor ? w.monitor === monitor : true) && (w.address === activeAddress || Hypr.toplevelsForWs(w.address, ignoredTags).length > 0)`, find active index, if <0 return [] else `end = Math.max(0, Math.min(Math.max(0, currentIdx + 1), Math.min(count, workspaces.length)))`? Match Caelestia: `end = clamp(currentIdx + 1, Math.min(count, workspaces.length), workspaces.length)` with clamp(value,min,max) → `Math.max(min, Math.min(max, value))`; `start = Math.max(0, end - count)`; slice(start,end).map(address).
- display types: `displayType: WorkspaceFormat.resolveDisplayType(Config.bar.workspaces.displayType, Config.bar.workspaceStyle)`; special display type computed in SpecialWorkspaces.
- For each address in delegate (function helpers on Workspaces):
  - `workspaceFor(address)`: `Hypr.workspaceByAddress(address)`.
  - `windowsFor(address)`: `Hypr.toplevelsForWs(address, Config.bar.workspaces.ignoredTags ?? [])`.
  - `labelFor(address)`: `WorkspaceFormat.workspaceLabel({ address, name: ws?.name ?? address, focused: address === activeAddress, occupied: windows.length > 0, label: Config.bar.workspaces.label ?? "", ... })`.
  - `iconFor(address)`: `IconRules.matchIconRuleList(Hypr.trimWsName(ws?.name ?? address), Config.bar.workspaces.workspaceIcons ?? [])`.
  - `gapBefore(index)`: `index > 0 && Number.isInteger(Number(addresses[index])) && Number.isInteger(Number(addresses[index-1])) && Number(addresses[index]) !== Number(addresses[index-1]) + 1`.
  - `onOtherMonitor(address)`: `!perMonitor && ws && monitor && ws.monitor !== monitor`.
- Active indicator highlight: keep existing Anim highlight geometry using `slotRepeater.itemAt(activeIndex)`; `activeIndex = workspaceAddresses.indexOf(activeAddress)`; hidden when `onSpecial`; clicking cell: if `address !== activeAddress` → `Hypr.focusWorkspace(address)` else `Hypr.toggleSpecial("special")`.
- Special overlay: dim normal content (scale 0.8, opacity 0.5 when onSpecial per Caelestia, no blur) and render `SpecialWorkspaces { anchors.fill: parent; visible: root.onSpecial; opacity: root.onSpecial ? 1 : 0; scale: root.onSpecial ? 1 : 0.5; monitor: root.monitor; vertical: root.vertical; ... }` with Behavior opacity/scale; when onSpecial normal content layer `opacity: root.onSpecial ? 0.5 : 1; scale: root.onSpecial ? 0.8 : 1` (wrap existing Grid/highlight in an inner Item so transforms apply). Ensure Workspaces file ≤300 lines; move helpers into WorkspaceCell/SpecialWorkspaces or JS helper if needed.
- Keep WheelHandler scroll action and count.

- [ ] **Step 4: Create `GapMarkers.qml` and `SpecialWorkspaces.qml`**

- `GapMarkers.qml`: `Rectangle { id: root; property bool vertical: true; color: Colors.outline; opacity: 0.8; width: 1; height: 1; }` caller sets geometry as above; fine.
- `SpecialWorkspaces.qml`: properties `var monitor`, `bool vertical`, sizes from Workspaces; computes `addresses = WorkspaceFormat.specialWorkspaces(Hypr.workspaces?.values ?? [], monitor, Config.bar.workspaces.perMonitor)`; `activeAddress = Hypr.specialWorkspaceFor(monitor)?.address ?? ""`; `displayType = WorkspaceFormat.resolveDisplayType(Config.bar.workspaces.specialDisplayType, "shapes")`; list Grid columns/rows like Workspaces; Repeater over addresses delegate `WorkspaceCell` with `address`, `current: address === activeAddress`, `windows: Hypr.toplevelsForWs(address, ignoredTags)`, `occupied`, `iconCount: Config.bar.workspaces.showWindowsOnSpecialWorkspaces && Config.bar.workspaces.showWindows ? Math.min(windows.length, maxWindowIcons) : 0`, `activePill: Config.bar.workspaces.activeIndicator && current`, `displayType: root.displayType`, `iconName: IconRules.matchIconRuleList(Hypr.trimWsName(ws?.name ?? address), Config.bar.workspaces.specialWorkspaceIcons ?? [])`, `labelText: WorkspaceFormat.workspaceLabel({ address, name: ws?.name ?? address, focused: current, occupied, label:"", occupiedLabel:"", activeLabel:"", capitalisation: Config.bar.workspaces.capitalisation })`, onClicked: `Hypr.toggleSpecial(ws?.name ?? address)`; parent `MouseArea` behind cells fills parent and on click toggles `Hypr.toggleSpecial("special")` (child cells consume their own clicks). Visible special overlay only when onSpecial.

- [ ] **Step 5: Add files to file-size test and verify**

Add `quickshell/modules/frame/bar/GapMarkers.qml`, `SpecialWorkspaces.qml`, `Workspaces.qml`, `quickshell/modules/frame/bar/workspaces/WorkspaceCell.qml` to `tests/js/file-size.test.mjs` `files` list; if any exceeds 300 lines split helpers into a new component/JS helper rather than raising the limit. Run `node --test tests/js && tests/qml-smoke.sh`; expected PASS clean.

- [ ] **Step 6: Commit**

```bash
git add quickshell/modules/frame/bar/GapMarkers.qml quickshell/modules/frame/bar/SpecialWorkspaces.qml tests/js/workspaces-qml.test.mjs quickshell/modules/frame/bar/Workspaces.qml quickshell/modules/frame/bar/workspaces/WorkspaceCell.qml tests/js/file-size.test.mjs
git commit -m "Add special workspaces, labels and icon rules to bar"
```

---

### Task 14: Wire status/window popouts, remove legacy section popup, docs and final verification

**Files:**
- Modify: `quickshell/modules/frame/bar/StatusCapsule.qml`
- Modify: `quickshell/modules/frame/bar/ActiveWindow.qml`
- Modify: `quickshell/modules/frame/Bar.qml`
- Modify: `quickshell/modules/frame/Frame.qml`
- Modify: `quickshell/modules/drawers/DrawerHost.qml`
- Modify: `quickshell/services/Drawers.qml`
- Delete: `quickshell/modules/drawers/SectionPopup.qml`
- Delete: `quickshell/modules/drawers/sections/AudioSection.qml`
- Delete: `quickshell/modules/drawers/sections/BatterySection.qml`
- Delete: `quickshell/modules/drawers/sections/BluetoothSection.qml`
- Delete: `quickshell/modules/drawers/sections/NetworkSection.qml`
- Delete: `quickshell/modules/drawers/sections/PopupRow.qml`
- Delete: `quickshell/modules/drawers/sections/SectionHeader.qml`
- Delete: `quickshell/modules/frame/bar/TrayMenu.qml`
- Delete: `quickshell/modules/frame/bar/TrayMenuRow.qml`
- Modify: `README.md`
- Modify: `tests/popouts-smoke.sh`
- Create: `tests/js/legacy-cleanup.test.mjs`
- Modify: `tests/js/file-size.test.mjs`

**Interfaces:**
- Consumes: `Popouts`, `PopoutHelpers.statusPopoutName/activeWindowPopoutMode`, `IconRules.statusNetworkIcon`, `Keyboard` (`capsLock`, `numLock`, `switchToLayout`, `activeLayoutIndex`), `Nmcli`.
- Produces: StatusCapsule signals `popoutHovered(string name, real x, real y, bool entered)` and `popoutRequested(string name, real x, real y)` (coords mapped to `anchorRoot`, default itself); ActiveWindow signals `popoutHovered(string name, real x, real y, bool entered)` and `popoutRequested(string name, real x, real y)`; Bar wires them to `Popouts`; Frame only drawer + popout host/focus; `Drawers` has only `["launcher","dashboard","controlcenter","power"]`.

- [ ] **Step 1: Write failing legacy-cleanup test** `tests/js/legacy-cleanup.test.mjs`:

```js
import test from "node:test";
import assert from "node:assert";
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../..");
const qmlRoot = path.join(root, "quickshell");

function walk(dir, out = []) {
    for (const entry of fs.readdirSync(dir, { withFileTypes: true })) {
        const full = path.join(dir, entry.name);
        if (entry.isDirectory()) walk(full, out);
        else if (entry.name.endsWith(".qml")) out.push(full);
    }
    return out;
}

test("legacy frame section popup and tray menu are removed", () => {
    for (const rel of [
        "quickshell/modules/drawers/SectionPopup.qml",
        "quickshell/modules/frame/bar/TrayMenu.qml",
        "quickshell/modules/frame/bar/TrayMenuRow.qml"
    ]) assert.equal(fs.existsSync(path.join(root, rel)), false, rel);
    const leftovers = walk(qmlRoot).filter(file => /SectionPopup|TrayMenuRow|TrayMenu\b|sectionMask|sectionProgress|lastSection/.test(fs.readFileSync(file, "utf8")));
    assert.deepEqual(leftovers.map(f => path.relative(root, f)), []);
});

test("Drawers state only tracks frame drawers", () => {
    const drawers = fs.readFileSync(path.join(qmlRoot, "services/Drawers.qml"), "utf8");
    assert.match(drawers, /readonly property var names: \["launcher", "dashboard", "controlcenter", "power"\]/);
    assert.ok(!drawers.includes("sectionOpen"));
    assert.ok(!drawers.includes("lastSection"));
    const status = fs.readFileSync(path.join(qmlRoot, "modules/frame/bar/StatusCapsule.qml"), "utf8");
    assert.match(status, /signal popoutHovered/);
    assert.match(status, /signal popoutRequested/);
});
```

Run: `node --test tests/js/legacy-cleanup.test.mjs`
Expected: FAIL (legacy files still exist / markers missing).

- [ ] **Step 2: Wire `StatusCapsule.qml`**

Import `../../../services/PopoutHelpers.js as Helpers` and `../../../services/IconRules.js as IconRules`. Add `property Item anchorRoot: null`; replace `signal sectionRequested`, `signal sectionHovered` with the two popout signals. In items data: keep `id`; remove fixed section strings; each item's popout name computed in delegate `readonly property string popoutName: Helpers.statusPopoutName(statusCell.modelData.id, Config)`; `interactive: popoutName.length > 0`. Network icon in items switch: use `IconRules.statusNetworkIcon(Nmcli.activeEthernet, Nmcli.active)` when Nmcli available/active; fallback `Network.icon` if Nmcli unavailable? Use `Nmcli.available ? IconRules.statusNetworkIcon(Nmcli.activeEthernet, Nmcli.active) : Network.icon`; muted `!Network.connected`; keep bluetooth/audio/mic/battery/lock/kb items and widths. In cell MouseArea `onContainsMouseChanged`: if interactive, compute `const p = statusCell.mapToItem(root.anchorRoot || root, statusCell.width/2, statusCell.height/2); root.popoutHovered(popoutName, p.x, p.y, containsMouse)`; `onClicked`: compute p and `root.popoutRequested(popoutName, p.x, p.y)`. Note microphone maps to audio via helper; lockStatus only exists when a lock key is on (existing behavior).

- [ ] **Step 3: Wire `ActiveWindow.qml`**

Add `property Item anchorRoot: null`; add signals. Read `readonly property string popoutMode: Helpers.activeWindowPopoutMode(Config)` (import helper path `../../../services/PopoutHelpers.js`). HoverHandler `onHoveredChanged`: set `root.hovered = hovered`; if `popoutMode === "hover"` compute p from root center mapped to anchorRoot and emit popoutHovered("activewindow", p.x, p.y, hovered). Add `MouseArea { anchors.fill: parent; enabled: root.popoutMode === "click"; acceptedButtons: Qt.LeftButton; onClicked: { const p = ...; root.popoutRequested("activewindow", p.x, p.y); } }` (place with low z/no hoverEnabled so HoverHandler still works). Existing title showOnHover logic untouched.

- [ ] **Step 4: Wire Bar and auto-hide**

In `Bar.qml`: import `PopoutHelpers.js as Helpers` if needed; `statusComp` StatusCapsule:
```
anchorRoot: root
onPopoutHovered: (name, x, y, entered) => { if (entered) Popouts.hoverEnter(name, root.screen.name, x, y); else Popouts.hoverLeave(); }
onPopoutRequested: (name, x, y) => Popouts.togglePinned(name, root.screen.name, x, y)
```
activeWindowComp:
```
anchorRoot: root
onPopoutHovered: (name, x, y, entered) => { if (entered) Popouts.hoverEnter(name, root.screen.name, x, y); else Popouts.hoverLeave(); }
onPopoutRequested: (name, x, y) => Popouts.togglePinned(name, root.screen.name, x, y)
```
trayComp already wired in Task 12 to Popouts.
Auto-hide: add `readonly property bool popoutOpenHere: Popouts.hasCurrent && Popouts.screenName === root.screen.name`; change `autoHidden: Config.bar.autoHide && !root.revealBar && !root.popoutOpenHere`. Keep `onLauncherHovered` etc; remove `sectionRequested`/`sectionHovered` signals and any handlers. In `moduleHolder.syncStatusAnchor`, call `Popouts.setBarAnchor(root.screen.name, point.x, point.y)` in addition to existing `root.statusAnchor = ...`; on destruction maybe leave stored anchor (fine).
Remove `onSectionRequested/onSectionHovered` signals from Bar and Frame connections.

- [ ] **Step 5: Clean up `Frame.qml`, `DrawerHost.qml`, `Drawers.qml` and delete legacy files**

- `Frame.qml`: remove `hoveredSection`, `sectionHoverTimer`, `onSectionRequested/onSectionHovered` handlers; remove `sectionMask` Region from mask (keep `popoutHost` region); add `onBarHiddenHereChanged: if (root.barHiddenHere && Popouts.screenName === root.modelData.name) Popouts.close()` so hiding the bar for config/screen reasons closes its popout; frame already has popoutFocusGrab; keep drawer focusGrab; ensure focus grab exclusivity: drawer focusGrab active only `Drawers.current !== "" && root.drawerHere`, popout grab active only `Popouts.needsFocusGrab && Popouts.screenName === root.modelData.name && Drawers.current === ""`; keyCatcher unchanged; remove Frame imports no longer needed (`qs.modules.drawers` still needed for DrawerHost; `qs.services` for Drawers/Popouts).
- `DrawerHost.qml`: remove `sectionProgress` property, `sectionMaskX/Y/Width/Height` aliases, and the `SectionPopup { id: sectionPopup ... }` block.
- `Drawers.qml`: remove `sections`, `lastSection`, `sectionOpen`, `section`, `sectionProgress` + Behavior, `isSection`; `names = ["launcher","dashboard","controlcenter","power"]`; `focusedScreenName()` stays for Popouts use; `openOn` remove `isSection(name)` branch; IPC `list()` now returns 4 names. Ensure no remaining references (`grep -rn "SectionPopup\|sectionMask\|sectionProgress\|lastSection\|sectionRequested\|sectionHovered\|TrayMenuRow\|TrayMenu" quickshell`).
- Delete the legacy files listed in **Files** with `rm` (project files only; never touch outside repo).

- [ ] **Step 6: Extend smoke test, file-size test and README**

`tests/popouts-smoke.sh` final loop names: `lockstatus activewindow audio network bluetooth battery kblayout wirelesspassword`; after loop test `ipc popouts open traymenu` leaves current empty, then `ipc popouts list` returns exit code 0, and verify switching popout directly: open network then open audio leaves current "audio", close clears. Extend `tests/js/file-size.test.mjs` to assert ≤300 lines for every `.qml` under `quickshell/modules/popouts` (recursive) plus `quickshell/services/Popouts.qml`, `NmcliSaved.qml`, `NmcliEthernet.qml` (and existing entries); split any file that fails rather than raising the cap. README: add a "Bar popouts" section (hover opens, click pins, Esc/outside closes, detach window info, open settings), update IPC docs with `popouts` target (`open/toggle/close/current/list`) and note `drawers` target only launcher/dashboard/controlcenter/power; mention new bar modules/workspace extras briefly. Do not document unimplemented settings UI.

- [ ] **Step 7: Final verification**

Run:
```bash
node --test tests/js
tests/qml-smoke.sh
tests/popouts-smoke.sh
git diff --check
git status --short
```
Expected: all Node tests pass; both shell scripts exit 0 with no unexpected WARN/ERROR; `git status --short` shows only uncommitted `M AGENTS.md` and `M PROMPTS.md` (user edits, untouched).

- [ ] **Step 8: Commit**

```bash
git add quickshell/modules/frame/bar/StatusCapsule.qml quickshell/modules/frame/bar/ActiveWindow.qml quickshell/modules/frame/Bar.qml quickshell/modules/frame/Frame.qml quickshell/modules/drawers/DrawerHost.qml quickshell/services/Drawers.qml quickshell/modules/drawers/SectionPopup.qml quickshell/modules/drawers/sections quickshell/modules/frame/bar/TrayMenu.qml quickshell/modules/frame/bar/TrayMenuRow.qml README.md tests/popouts-smoke.sh tests/js/legacy-cleanup.test.mjs tests/js/file-size.test.mjs
git commit -m "Wire bar popouts and remove legacy section popup"
```
