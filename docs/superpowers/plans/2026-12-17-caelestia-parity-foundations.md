# Caelestia Parity Foundations Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add the shared config schema, services, daemons and IPC handlers that every later Caelestia-parity slice depends on.

**Architecture:** Pure-QML singletons under `quickshell/services/` (and `quickshell/daemons/` for always-on daemons) built around the existing `Config.qml` FileView/JsonAdapter. Pure parsing/formatting logic lives in `.pragma library` JS helpers so it is testable with `node --test`; integration is verified by starting the real shell with `qs -p quickshell` and calling IPC handlers.

**Tech Stack:** QML / Quickshell 0.3.2 / Qt 6, Node 26 test runner, bash test helpers, `nmcli`, `cava`, `gdbus`, `loginctl`/`systemctl`, `brightnessctl`/`ddcutil`/`asdbctl`, `hyprctl`.

**Spec:** `docs/superpowers/specs/2026-12-17-caelestia-parity-foundations-design.md`

## Global Constraints

- Follow `AGENTS.md`: fresh code (Caelestia source is behavioural reference only), never invent Quickshell APIs (check the installed 0.3.2 types/docs), one concern per file around 300 lines (`Config.qml` is the documented exception), shell starts clean after every step.
- Do not install packages. Do not modify `AGENTS.md` or `PROMPTS.md` (they contain pre-existing user edits) and never stage them. Stage only files named in the current task.
- Config stays `~/.config/isleap-shell/config.json` via the single `Config.qml` FileView+JsonAdapter; existing keys keep their names and values. UI strings stay English.
- The registered config here is `~/.config/quickshell` -> repo `quickshell`; `qs -c isleap` does not exist on this machine. Run/verify with `qs -p "$REPO/quickshell"` through the test helpers. Known baseline log lines allowed to reappear: the Quickshell/Qt rebuild warning, the two "notification server already registered" warnings, and `WARN qt.svg: Invalid path data; path truncated.`; any other WARN/ERROR fails the test.
- Tests: `node --test tests/js` (Node 26, ESM) and `tests/run-shell.sh` / `tests/qml-smoke.sh` (bash, start a fresh shell with `--path`, wait for "Configuration Loaded", expose an `ipc` helper bound to that shell's PID, fail on unexpected log lines).
- Commit after every task with the message given in the task, using `git add <exact files> && git commit -m "..."`.

## Review Focus

1. **Existing config survives** — a user `config.json` with old keys and custom values must keep them while new keys take defaults (Task 1 test + smoke + jq check).
2. **Missing/failing tools stay quiet** — `brightnessctl` has no backlight on this desktop, `gdbus`/`cava`/`nmcli` may fail or be absent; the shell must still load and the service must degrade without log spam (Tasks 2, 3, 7, 8 smoke/IPC tests; `Brightness.get()` may be `-1` only when unavailable, and is checked with a retry loop).
3. **Hostile parser input** — escaped nmcli colons/backslashes, password errors containing "successfully", empty/invalid VPN status JSON, malformed cava frames, relative brightness arguments, empty SSIDs (Tasks 5–8 node tests).
4. **No spurious startup toasts** — after boot `toaster count` is exactly 1 (the Config-loaded toast); toggling DND adds one; opening the audio drawer must not add audio-device toasts (Tasks 3, 7).
5. **No orphan child processes** — the `gdbus monitor` logind watcher started by `SessionManager` must disappear when its shell exits (Task 3 records the test shell's child PID and checks it is gone after `run-shell.sh` returns; the check is per-PID so a separately running user shell does not confuse it).

---

### Task 1: Test harness and config schema expansion

**Files:**
- Create: `tests/run-shell.sh`
- Create: `tests/qml-smoke.sh`
- Create: `tests/js/config-schema.test.mjs`
- Modify: `quickshell/config/Config.qml`
- Modify: `quickshell/modules/settings/SettingsDefaults.js`

**Interfaces:**
- Consumes: existing `Config` aliases and FileView setup in `Config.qml`.
- Produces: `Config.general`, `Config.background`, `Config.osd`, `Config.session`, `Config.sidebar`, `Config.utilities`, `Config.lock`, `Config.nexus`, `Config.paths`; `Config.loaded: bool`; `Config.loadError: string`; `tests/run-shell.sh` (stdin script, `ipc <target> <fn> [args...]` helper); `tests/qml-smoke.sh`.

- [ ] **Step 1: Write the harness and the failing schema test**

`tests/run-shell.sh` (chmod +x):

```bash
#!/usr/bin/env bash
set -uo pipefail
REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
LOG="$(mktemp "${TMPDIR:-/tmp}/isleap-shell-test.XXXXXX.log")"
qs -p "$REPO/quickshell" --no-color >"$LOG" 2>&1 &
PID=$!
cleanup() { kill "$PID" 2>/dev/null; wait "$PID" 2>/dev/null; }
trap cleanup EXIT
ready=0
for _ in $(seq 1 120); do
    if grep -q "Configuration Loaded" "$LOG"; then ready=1; break; fi
    if ! kill -0 "$PID" 2>/dev/null; then break; fi
    sleep 0.1
done
if [ "$ready" != 1 ]; then echo "shell failed to load:" >&2; cat "$LOG" >&2; exit 1; fi
ipc() { qs ipc --pid "$PID" call "$@"; }
export PID
export -f ipc
script="$(cat)"
bash -euo pipefail -c "$script"
rc=$?
sleep 0.3
cleanup
trap - EXIT
bad="$(grep -E "ERROR|WARN" "$LOG" | grep -Ev "Quickshell was built against Qt|Could not register notification server|Registration will be attempted again|Invalid path data; path truncated" || true)"
if [ "$rc" = 0 ] && [ -n "$bad" ]; then
    echo "unexpected shell log lines:" >&2
    printf '%s\n' "$bad" >&2
    rc=1
fi
if [ "$rc" != 0 ]; then echo "--- shell log ---" >&2; cat "$LOG" >&2; fi
rm -f "$LOG"
exit "$rc"
```

`tests/qml-smoke.sh` (chmod +x):

```bash
#!/usr/bin/env bash
exec "$(dirname "$0")/run-shell.sh" <<< "true"
```

`tests/js/config-schema.test.mjs`:

```js
import test from "node:test";
import assert from "node:assert";
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../..");
const config = fs.readFileSync(path.join(root, "quickshell/config/Config.qml"), "utf8");
const defaults = fs.readFileSync(path.join(root, "quickshell/modules/settings/SettingsDefaults.js"), "utf8");

test("Config.qml exposes the new sections", () => {
    for (const name of ["general", "background", "osd", "session", "sidebar", "utilities", "lock", "nexus", "paths"])
        assert.match(config, new RegExp(`readonly property alias ${name}: adapter\\.${name}`), name);
    for (const name of ["general", "background", "osd", "session", "sidebar", "utilities", "lock", "nexus", "paths"])
        assert.match(config, new RegExp(`property JsonObject ${name}: JsonObject \\{`), name);
});

test("Config.qml exposes load state", () => {
    assert.ok(config.includes("property bool loaded: false"));
    assert.ok(config.includes('property string loadError: ""'));
});

test("Config.qml declares the new keys with defaults", () => {
    for (const decl of [
        "property JsonObject transparency: JsonObject {",
        "property JsonObject popouts: JsonObject {",
        "property bool showWindowsOnSpecialWorkspaces: true",
        "property int mediaUpdateInterval: 500",
        'property string specialPrefix: "@"',
        "property bool enableDangerousActions: false",
        "property JsonObject useFuzzy: JsonObject {",
        "property var actions: []",
        "property bool expire: true",
        'property string fullscreen: "on"',
        "property int fullscreenExpireTimeout: 2000",
        "property bool actionOnClick: false",
        "property real clearThreshold: 0.3",
        "property int expandThreshold: 20",
        "property int groupPreviewNum: 3",
        "property bool openExpanded: false",
        "property int hideDelay: 2000",
        "property bool enableBrightness: true",
        "property bool enableMicrophone: false",
        "property bool vimKeybinds: false",
        "property int minHoverThreshold: 200",
        "property int maxToasts: 4",
        "property JsonObject toasts: JsonObject {",
        "property JsonObject vpn: JsonObject {",
        "property JsonObject cards: JsonObject {",
        "property var quickToggles:",
        "property JsonObject gameMode: JsonObject {",
        'property string wallpaperTransition: "crossfade"',
        "property JsonObject desktopClock: JsonObject {",
        "property JsonObject visualiser: JsonObject {",
        'property string weatherLocation: ""',
        'property string weatherUnits: "auto"',
        'property string sensorUnits: "celsius"',
        'property string dataUnits: "binary"',
        'property string clockFormat: "auto"',
        'property string gpuType: "auto"',
        "property int visualiserBars: 60",
        "property real audioIncrement: 0.1",
        "property real brightnessIncrement: 0.1",
        "property real maxVolume: 1.0",
        "property bool smartScheme: true",
        'property string defaultPlayer: "Spotify"',
        "property var playerAliases:",
        'property string lyricsBackend: "auto"',
        'property string lyricsDir: "~/Music/Lyrics/"',
        "property var warnLevels:",
        "property int criticalLevel: 3",
        "property var timeouts:",
        "property bool lockBeforeSleep: true",
        "property bool showOverFullscreen: false",
        "property real mediaGifSpeedAdjustment: 300",
        "property real sessionGifSpeed: 0.7",
        'property string faceAuthProvider: "howdy"',
        "property int maxFprintTries: 3"
    ])
        assert.ok(config.includes(decl), decl);
});

test("existing isleap keys are still present", () => {
    for (const decl of ['property string edge: "left"', 'property string workspaceStyle: "shapes"',
        'property string schemeName: "dynamic"', 'property string mode: "dark"', "property bool weather: false"])
        assert.ok(config.includes(decl), decl);
});

test("SettingsDefaults.js mirrors the new sections", () => {
    for (const name of ["general", "background", "osd", "session", "sidebar", "utilities", "lock", "nexus", "paths"])
        assert.match(defaults, new RegExp(`var ${name} = \\{`), name);
    assert.match(defaults, /weatherUnits: "auto"/);
    assert.match(defaults, /visualiserBars: 60/);
});
```

- [ ] **Step 2: Run the tests to see the schema test fail and the smoke pass**

Run: `node --test tests/js/config-schema.test.mjs`
Expected: FAIL (`Config.qml exposes the new sections` missing `general`).
Run: `tests/qml-smoke.sh`
Expected: exit 0, no output.

- [ ] **Step 3: Expand `quickshell/config/Config.qml`**

Add the root aliases above (next to the existing `readonly property alias` lines), `property bool loaded: false`, `property string loadError: ""`.

Add to the `FileView`: `onLoaded: { root.loaded = true; root.loadError = ""; }` and `onLoadFailed: err => { if (err !== FileViewError.FileNotFound) root.loadError = String(err); }`. In `mkdirProc.onExited`, after `configFile.writeAdapter()` set `root.loaded = true`.

Add every section/key/default in spec §1 (keep existing keys untouched): extend `appearance`, `bar`, `dashboard`, `launcher`, `notifications`, `services`; add `general`, `background`, `osd`, `session`, `sidebar`, `utilities`, `lock`, `nexus`, `paths`. Use `JsonObject` for nested objects and `property var` with the spec default literals for arrays/complex objects (idle timeouts, battery warnLevels, launcher actions, quickToggles, VPN providers, gameMode options, playerAliases, workspace icon rule lists, tray iconSubs/hiddenIcons, session icons/commands, utilities toasts). Do not add duplicate keys the spec skips (`bar.entries`, `excludedScreens`, `defaultExpireTimeout`).

- [ ] **Step 4: Mirror the defaults in `quickshell/modules/settings/SettingsDefaults.js`**

Add `var general`, `var background`, `var osd`, `var session`, `var sidebar`, `var utilities`, `var lock`, `var nexus`, `var paths` with the same defaults; extend the existing `appearance`, `bar`, `dashboard`, `launcher`, `notifications`, `services` objects with the added keys.

- [ ] **Step 5: Verify**

Run: `node --test tests/js/config-schema.test.mjs`
Expected: all tests pass.
Run:
```bash
CFG="$HOME/.config/isleap-shell/config.json"
old="$(jq -c '{mode: .appearance.mode, schemeName: .appearance.schemeName, edge: .bar.edge, modules: .bar.modules, weather: .services.weather}' "$CFG")"
tests/qml-smoke.sh
new="$(jq -c '{mode: .appearance.mode, schemeName: .appearance.schemeName, edge: .bar.edge, modules: .bar.modules, weather: .services.weather}' "$CFG")"
[ "$old" = "$new" ]
jq -e '.general.idle.lockBeforeSleep == true and .lock.enabled == true and .services.lyricsBackend == "auto" and .paths.lyricsDir == "~/Music/Lyrics/"' "$CFG"
```
Expected: exit 0 and `true` (existing values preserved, new defaults written).

- [ ] **Step 6: Commit**

```bash
git add quickshell/config/Config.qml quickshell/modules/settings/SettingsDefaults.js tests/run-shell.sh tests/qml-smoke.sh tests/js/config-schema.test.mjs
git commit -m "Expand shell config schema for Caelestia parity"
```

---

### Task 2: `Cli`, `Units`, `Time`, Hypr extensions

**Files:**
- Create: `quickshell/services/Cli.qml`
- Create: `quickshell/services/Units.js`
- Create: `quickshell/services/Units.qml`
- Create: `quickshell/services/Time.qml`
- Create: `quickshell/services/HyprOptions.js`
- Modify: `quickshell/services/Hypr.qml`
- Create: `tests/lib/qml-library.mjs`
- Create: `tests/js/units.test.mjs`
- Create: `tests/js/hypr-options.test.mjs`

**Interfaces:**
- Consumes: `Config.services.clockFormat`, `Config.services.weatherUnits`, `Config.dashboard.weather.unit`.
- Produces: `Cli.runner: string` (`$HOME/Documents/GitHub/isleap-shell/scripts/isleap`); `Units` singleton (`weatherUnit`, `twelveHourClock`, `toTemperature(c, unit)`, `formatTemp(c, unit, compact)`, `formatData(bytes)`, `formatSpeed(bps)`, `formatPercent(fraction)`, `clockTime(date)`); `Time` singleton (`date`, `hours`, `minutes`, `seconds`, `timeStr`, `hourStr`, `minuteStr`, `amPmStr`, `format(pattern)`); `Hypr.hasFullscreenWindow(mon)`, `Hypr.hasFullscreenWindowOnWs(ws)`, `Hypr.workspaceByAddress(ws)`, `Hypr.specialWorkspaceFor(mon)`, `Hypr.applyOptions(options)`, `Hypr.reloadConfig()`, `signal configReloaded()`.

- [ ] **Step 1: Write the failing tests**

`tests/lib/qml-library.mjs`:

```js
import fs from "node:fs";
import vm from "node:vm";

export function loadQmlLibrary(path, names) {
    const source = fs.readFileSync(path, "utf8").replace(/^\s*\.pragma\s+library\s*$/m, "");
    const context = {};
    vm.createContext(context);
    vm.runInContext(source, context, { filename: path });
    const out = {};
    for (const name of names) {
        if (typeof context[name] !== "function")
            throw new Error(`Missing function ${name} in ${path}`);
        out[name] = context[name];
    }
    return out;
}
```

`tests/js/units.test.mjs`:

```js
import test from "node:test";
import assert from "node:assert";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { loadQmlLibrary } from "../lib/qml-library.mjs";

const dir = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../../quickshell/services");
const U = loadQmlLibrary(path.join(dir, "Units.js"),
    ["resolveWeatherUnit", "toTemperature", "formatTemp", "formatData", "formatSpeed", "resolveTwelveHour", "formatClockTime"]);

test("resolveWeatherUnit maps auto via legacy unit and keeps explicit units", () => {
    assert.equal(U.resolveWeatherUnit("auto", "metric"), "celsius");
    assert.equal(U.resolveWeatherUnit("auto", "imperial"), "fahrenheit");
    assert.equal(U.resolveWeatherUnit("kelvin", "metric"), "kelvin");
    assert.equal(U.resolveWeatherUnit("bogus", "metric"), "celsius");
});

test("toTemperature converts from celsius", () => {
    assert.equal(U.toTemperature(0, "fahrenheit"), 32);
    assert.equal(U.toTemperature(100, "celsius"), 100);
    assert.equal(U.toTemperature(0, "kelvin"), 273.15);
});

test("formatTemp formats converted temperatures", () => {
    assert.equal(U.formatTemp(20, "celsius"), "20°C");
    assert.equal(U.formatTemp(20, "fahrenheit"), "68°F");
    assert.equal(U.formatTemp(0, "kelvin"), "273 K");
    assert.equal(U.formatTemp(20, "celsius", true), "20°");
});

test("formatData and formatSpeed use binary/decimal suffixes", () => {
    assert.equal(U.formatData(512, false), "512 B");
    assert.equal(U.formatData(1536, false), "1.5 KiB");
    assert.equal(U.formatData(1536, true), "1.5 KB");
    assert.equal(U.formatData(2147483648, false), "2.0 GiB");
    assert.equal(U.formatSpeed(1536, false), "1.5 KiB/s");
});

test("resolveTwelveHour honours explicit and auto", () => {
    assert.equal(U.resolveTwelveHour("auto", true), true);
    assert.equal(U.resolveTwelveHour("auto", false), false);
    assert.equal(U.resolveTwelveHour("twelveHour", false), true);
    assert.equal(U.resolveTwelveHour("twentyFourHour", true), false);
});

test("formatClockTime", () => {
    assert.equal(U.formatClockTime(new Date(2026, 0, 1, 14, 5), false), "14:05");
    assert.equal(U.formatClockTime(new Date(2026, 0, 1, 14, 5), true), "2:05 PM");
    assert.equal(U.formatClockTime(new Date(2026, 0, 1, 0, 7), true), "12:07 AM");
});
```

`tests/js/hypr-options.test.mjs`:

```js
import test from "node:test";
import assert from "node:assert";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { loadQmlLibrary } from "../lib/qml-library.mjs";

const dir = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../../quickshell/services");
const H = loadQmlLibrary(path.join(dir, "HyprOptions.js"), ["luaString", "buildBatch"]);

test("luaString escapes quotes and backslashes", () => {
    assert.equal(H.luaString('a"b\\c'), '"a\\"b\\\\c"');
});

test("buildBatch nests colon-separated keys", () => {
    assert.equal(H.buildBatch({}), "");
    assert.equal(H.buildBatch({ "animations:enabled": 0 }), "eval hl.config({ animations = { enabled = 0 } })");
    assert.equal(H.buildBatch({ "animations:enabled": 0, "decoration:blur:enabled": false }),
        "eval hl.config({ animations = { enabled = 0 } });eval hl.config({ decoration = { blur = { enabled = false } } })");
    assert.equal(H.buildBatch({ "general:col.active_border": "rgb(ff0000)" }),
        'eval hl.config({ general = { col = { active_border = "rgb(ff0000)" } } })');
});
```

- [ ] **Step 2: Run the tests to confirm they fail**

Run: `node --test tests/js/units.test.mjs tests/js/hypr-options.test.mjs`
Expected: FAIL with ENOENT for `Units.js` / `HyprOptions.js`.

- [ ] **Step 3a: Implement `Units.js`, `Units.qml`, `Time.qml`, `Cli.qml`**

`quickshell/services/Units.js` (`.pragma library`): `resolveWeatherUnit(weatherUnits, legacyUnit)`, `toTemperature(celsius, unit)`, `formatTemp(celsius, unit, compact = false)` (rounded integer + `°C` / `°F` / ` K`, compact drops `C`/`F`), `formatData(bytes, decimal = false)` (`B`, then KiB/MiB/GiB/TiB at 1024 or KB/MB/GB/TB at 1000, one decimal), `formatSpeed(bytesPerSec, decimal = false)` (formatData + `/s`), `resolveTwelveHour(clockFormat, localeIsTwelve)`, `formatClockTime(date, twelveHour, withSeconds = false)` (`1:05 PM` / `14:05`).

`quickshell/services/Units.qml` singleton: imports `Units.js` as `Helper`; exposes the properties/functions listed in Interfaces; `weatherUnit` uses `Config.services.weatherUnits` + `Config.dashboard.weather.unit`; `twelveHourClock` resolves `auto` from `Qt.locale().timeFormat(Locale.ShortFormat)` containing `AP`/`ap`; `clockTime(date)` delegates to `formatClockTime`.

`quickshell/services/Time.qml` singleton: 1 s `Timer` (`triggeredOnStart`) updating `date`; computed `hours/minutes/seconds/hourStr` (2-digit)/`minuteStr`/`amPmStr`; `timeStr` = `Units.clockTime(date)`; `format(pattern)` replaces `HH`, `hh`, `mm`, `ss`, `A`, `a`.

`quickshell/services/Cli.qml` singleton: `readonly property string runner: Quickshell.env("HOME") + "/Documents/GitHub/isleap-shell/scripts/isleap"`.

- [ ] **Step 3b: Implement `HyprOptions.js`**

`quickshell/services/HyprOptions.js` (`.pragma library`): `luaString(value)` (double-quoted, escapes `\`, `"`, control chars); `buildBatch(options)` (empty -> `""`; for each key split on `:`, nest with ` = { ... }`, values: numbers/booleans raw, strings `luaString`, entries joined with `;`, each `eval hl.config({ ... })`).

- [ ] **Step 3c: Extend `Hypr.qml`**

`quickshell/services/Hypr.qml`: add the four helper functions using `workspaces.values`, `lastIpcObject.specialWorkspace?.address`, `toplevels.values.some(t => t.lastIpcObject.fullscreen > 1)`; add `signal configReloaded()`; in the existing `Hyprland.rawEvent` handler emit it for `event.name === "configreloaded"`; `applyOptions(options)` runs `Quickshell.execDetached(["hyprctl", "--batch", HyprOptions.buildBatch(options)])` when non-empty; `reloadConfig()` runs `Quickshell.execDetached(["hyprctl", "reload"])`.

- [ ] **Step 4: Run the tests and the smoke check**

Run: `node --test tests/js/units.test.mjs tests/js/hypr-options.test.mjs`
Expected: PASS.
Run: `tests/run-shell.sh <<< 'ipc drawers list'`
Expected: prints `launcher,dashboard,controlcenter,power,audio,network,bluetooth,battery`.

- [ ] **Step 5: Commit**

```bash
git add quickshell/services/Cli.qml quickshell/services/Units.js quickshell/services/Units.qml quickshell/services/Time.qml quickshell/services/HyprOptions.js quickshell/services/Hypr.qml tests/lib/qml-library.mjs tests/js/units.test.mjs tests/js/hypr-options.test.mjs
git commit -m "Add CLI path, unit/time helpers and Hyprland option batching"
```

---

### Task 3: `SessionManager`, `Toaster`, config/DND toasts

**Files:**
- Create: `quickshell/services/SessionSignals.js`
- Create: `quickshell/services/SessionManager.qml`
- Create: `quickshell/services/Toaster.qml`
- Modify: `quickshell/shell.qml`
- Create: `tests/js/session-signals.test.mjs`

**Interfaces:**
- Consumes: `Config.loaded`, `Config.loadError`, `Config.utilities.toasts.*`, `Config.notifications.doNotDisturb`, `Quickshell.execDetached`.
- Produces: `SessionManager` singleton (`locked: bool`, signals `lockRequested()`, `unlockRequested()`, `aboutToSleep()`, `resumed()`, functions `lock()`, `unlock()`, `logout()`, `suspend()`, `suspendThenHibernate()`, `hibernate()`, `poweroff()`, `reboot()`, `exec(command: list<string>): bool`); `Toaster` singleton (`toasts: list`, constants `info`/`success`/`warning`/`error`, `toast(title, message, icon, type = "info", timeout = 5000)`, `clear()`, `count: int`); IPC `toaster` (`info`, `success`, `warn`, `error`, `count`, `clear`).

- [ ] **Step 1: Write the failing parser test**

`tests/js/session-signals.test.mjs`:

```js
import test from "node:test";
import assert from "node:assert";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { loadQmlLibrary } from "../lib/qml-library.mjs";

const dir = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../../quickshell/services");
const S = loadQmlLibrary(path.join(dir, "SessionSignals.js"), ["parseLine"]);

test("parseLine recognises login1 signals", () => {
    assert.deepEqual(S.parseLine("/org/freedesktop/login1: org.freedesktop.login1.Manager.PrepareForSleep (true,)"), { kind: "sleep", sleeping: true });
    assert.deepEqual(S.parseLine("/org/freedesktop/login1: org.freedesktop.login1.Manager.PrepareForSleep (false,)"), { kind: "sleep", sleeping: false });
    assert.deepEqual(S.parseLine("/org/freedesktop/login1/session/_32: org.freedesktop.login1.Session.Lock ()"), { kind: "lock" });
    assert.deepEqual(S.parseLine("/org/freedesktop/login1/session/_32: org.freedesktop.login1.Session.Unlock ()"), { kind: "unlock" });
    assert.equal(S.parseLine("/org/freedesktop/login1: org.freedesktop.login1.Manager.SessionNew (\"x\", o \"/org/x\")"), null);
    assert.equal(S.parseLine(""), null);
});
```

- [ ] **Step 2: Run it to confirm it fails**

Run: `node --test tests/js/session-signals.test.mjs`
Expected: FAIL (ENOENT `SessionSignals.js`).

- [ ] **Step 3a: Implement `SessionSignals.js` and `SessionManager.qml`**

`SessionSignals.js` (`.pragma library`): `parseLine(line)` returns `{ kind: "sleep", sleeping: /\(true/.test(line) }` when the line contains `PrepareForSleep`; `{ kind: "lock" }` for `.Session.Lock`; `{ kind: "unlock" }` for `.Session.Unlock`; else `null`.

`SessionManager.qml`: per spec §2 — `locked`, the four signals, action functions (`logout()` uses `loginctl terminate-session` with `Quickshell.env("XDG_SESSION_ID")` when non-empty, otherwise `hyprctl dispatch hl.dsp.exit()`; the others run `systemctl`); `exec(command)` normalises the first element (strip `-`/`_`, lowercase; unwrap a two-element `systemctl`/`loginctl` prefix; `["loginctl","terminate-user",""]` -> logout) and maps `logout`, `suspend`, `suspendthenhibernate`, `hibernate`, `poweroff`, `reboot`, returning false when unknown; `lock()` sets `locked = true`, emits `lockRequested()` and launches `hyprlock` via `Quickshell.execDetached` (temporary until the lock slice); `unlock()` sets `locked = false` and emits `unlockRequested()`. Long-lived `Process` running `["gdbus","monitor","--system","--dest","org.freedesktop.login1"]` with a `SplitParser` feeding `parseLine`: sleep -> `aboutToSleep()`/`resumed()`; lock/unlock -> set `locked` and emit the signal. Restart the monitor with a 2 s `Timer` if it exits; do nothing if `gdbus` is missing.

- [ ] **Step 3b: Implement `Toaster.qml` and its config/DND hooks**

`Toaster.qml`: per spec §2. Toast entries expose `title`, `message`, `icon`, `type`, `timeout`, `closed`, `close()`, `lock(owner)`, `unlock(owner)`; entries sit newest-first in `toasts`; auto-close after `timeout` ms only while no owners hold a lock; `count` mirrors `toasts.length`; `toastCount`-style IPC `count()` returns it. IPC target `toaster` exposes `info/success/warn/error(title, message, icon)` mapping to types `"info"/"success"/"warning"/"error"`, plus `count()` and `clear()`.

Toast hooks in `Toaster.qml`:
- On config load (check `Config.loaded` at `Component.onCompleted` and via Connections): success `toast("Config loaded", "Configuration loaded successfully", "settings", "success")` gated by `Config.utilities.toasts.configLoaded`; when `Config.loadError` becomes non-empty: `toast("Config load failed", Config.loadError, "error", "error")`.
- DND: seed the current value at `Component.onCompleted`, then on `Config.notifications.doNotDisturb` changes push `"Do not disturb enabled"/"Notifications are muted"/"do_not_disturb_on"` or `"Do not disturb disabled"/"Notifications are shown"/"do_not_disturb_off"` (type `info`), gated by `Config.utilities.toasts.dndChanged`. No toast for the initial seeding.

- [ ] **Step 3c: Force-load both singletons in `shell.qml`**

`shell.qml`: reference `Toaster; SessionManager;` in `Component.onCompleted` so both singletons are instantiated at startup.

- [ ] **Step 4: Run parser test, IPC test, and orphan check**

Run: `node --test tests/js/session-signals.test.mjs`
Expected: PASS.
Run:
```bash
tests/run-shell.sh <<'EOF'
[ "$(ipc toaster count)" = "1" ]
ipc toaster info Title Message settings >/dev/null
[ "$(ipc toaster count)" = "2" ]
before=$(ipc toaster count)
dnd=$(ipc notifs isDnd)
ipc notifs toggleDnd >/dev/null
[ "$(ipc notifs isDnd)" != "$dnd" ]
[ "$(ipc toaster count)" = "$((before + 1))" ]
ipc notifs toggleDnd >/dev/null
[ "$(ipc notifs isDnd)" = "$dnd" ]
child=$(pgrep -P "$PID" -f "gdbus monitor --system --dest org.freedesktop.login1")
[ -n "$child" ]
echo "$child" > /tmp/opencode/isleap-test-gdbus.pid
EOF
! kill -0 "$(cat /tmp/opencode/isleap-test-gdbus.pid)" 2>/dev/null
```
Expected: exit 0, no output (the child PID is the test shell's own logind watcher; after `run-shell.sh` kills that shell the PID is gone, proving no orphan — a separately running user shell does not affect this check; the DND toggle is restored).

- [ ] **Step 5: Commit**

```bash
git add quickshell/services/SessionSignals.js quickshell/services/SessionManager.qml quickshell/services/Toaster.qml quickshell/shell.qml tests/js/session-signals.test.mjs
git commit -m "Add session manager and shell toast service"
```

---

### Task 4: Daemons and GameMode upgrade

**Files:**
- Create: `quickshell/services/BatteryWarn.js`
- Create: `quickshell/services/IdleActions.js`
- Create: `quickshell/daemons/BatteryMonitor.qml`
- Create: `quickshell/daemons/IdleInhibit.qml`
- Create: `quickshell/daemons/IdleMonitors.qml`
- Modify: `quickshell/services/GameMode.qml`
- Modify: `quickshell/services/Keyboard.qml`
- Modify: `quickshell/shell.qml`
- Create: `tests/js/daemons-helpers.test.mjs`

**Interfaces:**
- Consumes: `Toaster.toast`, `SessionManager`, `Hypr.applyOptions`, `Hypr.reloadConfig`, `Hypr.dispatch`, `Config.general.*`, `Config.utilities.gameMode.options`, `Player.players`, `Battery`, `Keyboard`.
- Produces: daemon singletons `BatteryMonitor`, `IdleInhibit` (`inhibitIdle`, `active`, `inhibitingSince`), `IdleMonitors`; IPC `idleInhibitor` (`isEnabled`, `toggle`, `enable`, `disable`), IPC `gameMode` (`isEnabled`, `toggle`, `enable`, `disable`).

- [ ] **Step 1: Write the failing helper tests**

`tests/js/daemons-helpers.test.mjs`:

```js
import test from "node:test";
import assert from "node:assert";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { loadQmlLibrary } from "../lib/qml-library.mjs";

const dir = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../../quickshell/services");
const B = loadQmlLibrary(path.join(dir, "BatteryWarn.js"), ["crossedWarnLevel"]);
const I = loadQmlLibrary(path.join(dir, "IdleActions.js"), ["classifyIdleAction"]);

test("crossedWarnLevel finds the first level crossed downwards", () => {
    const levels = [{ level: 20, title: "20" }, { level: 5, title: "5", critical: true }, { level: 10, title: "10" }];
    assert.equal(B.crossedWarnLevel(21, 19, levels).level, 20);
    assert.equal(B.crossedWarnLevel(12, 9, levels).level, 10);
    assert.equal(B.crossedWarnLevel(21, 4, levels).level, 5);
    assert.equal(B.crossedWarnLevel(19, 20, levels), null);
    assert.equal(B.crossedWarnLevel(10, 10, levels), null);
    assert.equal(B.crossedWarnLevel(5, 1, []), null);
});

test("classifyIdleAction", () => {
    assert.deepEqual(I.classifyIdleAction("lock"), { kind: "lock" });
    assert.deepEqual(I.classifyIdleAction("unlock"), { kind: "unlock" });
    assert.deepEqual(I.classifyIdleAction("dpms off"), { kind: "dpms", enable: false });
    assert.deepEqual(I.classifyIdleAction("dpms on"), { kind: "dpms", enable: true });
    assert.deepEqual(I.classifyIdleAction("workspace 2"), { kind: "command", command: "workspace 2" });
    assert.deepEqual(I.classifyIdleAction(["systemctl", "suspend"]), { kind: "command", command: ["systemctl", "suspend"] });
    assert.equal(I.classifyIdleAction(null), null);
});
```

- [ ] **Step 2: Run the tests to confirm they fail**

Run: `node --test tests/js/daemons-helpers.test.mjs`
Expected: FAIL (ENOENT `BatteryWarn.js`).

- [ ] **Step 3a: Implement `BatteryWarn.js` and `IdleActions.js`**

`BatteryWarn.js`: `crossedWarnLevel(prev, current, levels)` sorts a copy of `levels` by `level` ascending and returns the first entry where `current <= level && prev > level`, else `null`.

`IdleActions.js`: `classifyIdleAction(action)` per test (`null`/empty -> `null`; `"lock"`, `"unlock"`, `"dpms off"`, `"dpms on"`; array -> command array; other string -> command string).

- [ ] **Step 3b: Implement `IdleInhibit.qml`**

`quickshell/daemons/IdleInhibit.qml`: singleton with `inhibitIdle` (false), `active` (= `inhibitIdle`), `inhibitingSince` (epoch ms set when enabled); a `Quickshell.Wayland.IdleInhibitor` (`enabled: root.inhibitIdle`) whose window is a 0x0 transparent `PanelWindow` with `mask: Region {}`; IPC target `idleInhibitor` with `isEnabled()`, `toggle()`, `enable()`, `disable()`.

- [ ] **Step 3c: Implement `BatteryMonitor.qml` and `IdleMonitors.qml`**

`quickshell/daemons/BatteryMonitor.qml`: singleton per spec §2 using `Battery` (`available`, `onBattery`, `percentage`) + `BatteryWarn.crossedWarnLevel`, `Toaster` (critical -> `"error"`, else `"warning"`, icon/title/message from the level with fallbacks `"battery_android_alert"` / `"Battery warning"` / `"Battery level is low"`), 5 s hibernate timer calling `SessionManager.hibernate()` with toast `"Hibernating in 5 seconds"` / `"Hibernating to prevent data loss"`; charging/unplugging toasts gated by `Config.utilities.toasts.chargingChanged`; initial state must not toast.

`quickshell/daemons/IdleMonitors.qml`: singleton with `pragma ComponentBehavior: Bound`; `Variants { model: Config.general.idle.timeouts; delegate: IdleMonitor { ... } }` (`import Quickshell.Wayland`): per-entry `enabled` (default true), `timeout` (default 300), `idleAction`, `returnAction`, `inhibitWhenAudio`, `inhibitWhenCharging`, `respectInhibitors` (default true). Global enable: not `IdleInhibit.active`, not (`Config.general.idle.inhibitWhenAudio` && any `Player.players` is playing), not (`Config.general.idle.inhibitWhenCharging` && `!Battery.onBattery`). Entry enable also honours its own `enabled`/audio/charging flags. On `isIdleChanged`: `IdleActions.classifyIdleAction(isIdle ? idleAction : returnAction)`; `lock` -> `SessionManager.lock()`, `unlock` -> `SessionManager.unlock()`, `dpms` -> `Hypr.dispatch('hl.dsp.dpms({ action = "' + (enable ? "enable" : "disable") + '" })')`, string command -> `SessionManager.exec([cmd]) || Hypr.dispatch(cmd)`, array command -> `SessionManager.exec(cmd)` else `Quickshell.execDetached(cmd)`. `SessionManager.aboutToSleep` -> if `Config.general.idle.lockBeforeSleep` call `SessionManager.lock()`.

- [ ] **Step 3d: Upgrade `GameMode.qml`**

`GameMode.qml`: replace the animations-only write with spec §2 behaviour: `setEnabled(next)` sets `enabled`, `writing = true`, calls `Hypr.applyOptions(Config.utilities.gameMode.options)` when enabling or `Hypr.reloadConfig()` when disabling, releases `writing` after a ~600 ms settle timer, then polls; toast on transitions only (`"Game mode enabled"`/`"Disabled Hyprland animations, blur, gaps and shadows"`, `"Game mode disabled"`/`"Hyprland settings restored"`, icon `"gamepad"`) gated by `GameModeChanged` config `utilities.toasts.gameModeChanged`; keep existing poll of `animations:enabled` so external changes reflect; when `Hypr.configReloaded` fires while `enabled` and not `writing`, re-apply options; add IPC `gameMode` with `isEnabled/toggle/enable/disable`. Keep the existing public `enabled`, `available`, `toggle()`, `setEnabled()` API and `available = false` fallback when hyprctl fails.

- [ ] **Step 3e: Add keyboard change toasts and force-load the daemons**

`Keyboard.qml`: seed current values on first successful parse (no toast); on subsequent changes push `Toaster` toasts gated by `Config.utilities.toasts.capsLockChanged` (`"Caps Lock enabled"`/`"Caps Lock disabled"`, icon `"keyboard_capslock"`), `numLockChanged` (`"Num Lock enabled"`/`"Num Lock disabled"`, icon `"keyboard"`), `kbLayoutChanged` (`"Keyboard layout changed"`, message = new layout, icon `"keyboard"`). (`kbLimit` has no underlying event; skip it here.)

`shell.qml`: add `import qs.daemons` and reference `BatteryMonitor; IdleInhibit; IdleMonitors;` in `Component.onCompleted`.

- [ ] **Step 4: Run helper tests and IPC tests**

Run: `node --test tests/js/daemons-helpers.test.mjs`
Expected: PASS.
Run:
```bash
tests/run-shell.sh <<'EOF'
[ "$(ipc idleInhibitor isEnabled)" = "false" ]
ipc idleInhibitor toggle
[ "$(ipc idleInhibitor isEnabled)" = "true" ]
ipc idleInhibitor disable
[ "$(ipc idleInhibitor isEnabled)" = "false" ]
[ "$(ipc gameMode isEnabled)" = "false" ]
ipc gameMode enable
sleep 2
[ "$(hyprctl getoption animations:enabled -j | jq -r .bool)" = "false" ]
ipc gameMode disable
sleep 2
[ "$(hyprctl getoption animations:enabled -j | jq -r .bool)" = "true" ]
[ "$(ipc gameMode isEnabled)" = "false" ]
EOF
```
Expected: exit 0, no output; animations restored to true even if an assertion fails mid-way (run `hyprctl reload` manually if the stanza aborts after enabling).

- [ ] **Step 5: Commit**

```bash
git add quickshell/services/BatteryWarn.js quickshell/services/IdleActions.js quickshell/daemons/BatteryMonitor.qml quickshell/daemons/IdleInhibit.qml quickshell/daemons/IdleMonitors.qml quickshell/services/GameMode.qml quickshell/services/Keyboard.qml quickshell/shell.qml tests/js/daemons-helpers.test.mjs
git commit -m "Add idle, battery and full game-mode daemons"
```

---

### Task 5: `Nmcli` service, parsers, `Network` facade

**Files:**
- Create: `quickshell/services/NmcliParse.js`
- Create: `quickshell/services/Nmcli.qml`
- Modify: `quickshell/services/Network.qml`
- Create: `tests/js/nmcli-parse.test.mjs`

**Interfaces:**
- Consumes: `Config.nexus.networkRescanInterval`, `Config.utilities.toasts.*` (none required yet), `nmcli`.
- Produces: `NmcliParse.js` (`splitTerse`, `parseDevices`, `parseWifiList`, `parseSavedConnections`, `parseDeviceShowBlocks`, `extractDetails`, `detectPasswordRequired`, `parseRadio`, `formatLinkSpeed`, `securityRequiresPassword`); `Nmcli` singleton (state/ops in spec §3 plus `connectionInfo(name): var` returning a parsed `nmcli -s -t connection show <name>` key/value object for the later network-detail page); `Network` facade keeping its existing public API (`wifiEnabled`, `wifiHardwareEnabled`, `wifiDevice`, `wiredDevice`, `wiredConnected`, `wifiNetworks`, `wifiConnected`, `connected`, `activeName`, `icon`, `toggleWifi()`, `needsPassword(network)`, `connectNetwork(network)`, `connectWithPassword(network, password)`, `requestScan()`).

- [ ] **Step 1: Write the failing parser tests**

`tests/js/nmcli-parse.test.mjs`:

```js
import test from "node:test";
import assert from "node:assert";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { loadQmlLibrary } from "../lib/qml-library.mjs";

const dir = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../../quickshell/services");
const N = loadQmlLibrary(path.join(dir, "NmcliParse.js"), ["splitTerse", "parseDevices", "parseWifiList",
    "parseSavedConnections", "parseDeviceShowBlocks", "extractDetails", "detectPasswordRequired", "parseRadio",
    "formatLinkSpeed", "securityRequiresPassword"]);

test("splitTerse honours escaped colons and backslashes", () => {
    assert.deepEqual(Array.from(N.splitTerse("My\\:Net:70:WPA2:yes")), ["My:Net", "70", "WPA2", "yes"]);
    assert.deepEqual(Array.from(N.splitTerse("a\\\\b:c")), ["a\\b", "c"]);
});

test("parseDevices reads terse device rows", () => {
    const rows = N.parseDevices("enp6s0:ethernet:connected:Wired connection 1\nlo:loopback:connected (externally):lo\n");
    assert.deepEqual(rows[0], { device: "enp6s0", type: "ethernet", state: "connected", connection: "Wired connection 1" });
    assert.equal(rows[1].state, "connected (externally)");
});

test("parseWifiList parses rows and skips empty SSIDs", () => {
    const rows = N.parseWifiList("HomeNet:72:WPA1 WPA2:yes\nCafe Guest:40:--:no\n:30:WPA2:no\n");
    assert.deepEqual(rows, [
        { ssid: "HomeNet", signal: 72, security: "WPA1 WPA2", active: true },
        { ssid: "Cafe Guest", signal: 40, security: "--", active: false }
    ]);
});

test("parseSavedConnections", () => {
    const rows = N.parseSavedConnections("Wired connection 1:802-3-ethernet\nHome:802-11-wireless\n");
    assert.deepEqual(rows, [{ name: "Wired connection 1", type: "802-3-ethernet" }, { name: "Home", type: "802-11-wireless" }]);
});

test("device show blocks and details", () => {
    const show = "GENERAL.DEVICE:                         enp6s0\nGENERAL.TYPE:                           ethernet\nGENERAL.HWADDR:                         04:42:1A:27:E6:40\nGENERAL.STATE:                          100 (connected)\nGENERAL.CONNECTION:                     Wired connection 1\nIP4.ADDRESS[1]:                         192.168.1.11/24\nIP4.GATEWAY:                            192.168.1.1\nIP4.DNS[1]:                             192.168.1.1\nIP6.ADDRESS[1]:                         fe80::6c7c:c3ad:5c84:4e7d/64\nIP6.GATEWAY:                            --\n";
    const blocks = N.parseDeviceShowBlocks(show);
    assert.equal(blocks.length, 1);
    const d = N.extractDetails(blocks[0]);
    assert.equal(d.device, "enp6s0");
    assert.equal(d.mac, "04:42:1A:27:E6:40");
    assert.deepEqual(Array.from(d.ipv4), ["192.168.1.11/24"]);
    assert.equal(d.gateway4, "192.168.1.1");
    assert.deepEqual(Array.from(d.dns4), ["192.168.1.1"]);
    assert.deepEqual(Array.from(d.ipv6), ["fe80::6c7c:c3ad:5c84:4e7d/64"]);
    assert.equal(d.gateway6, "");
});

test("detectPasswordRequired avoids success false positives", () => {
    assert.equal(N.detectPasswordRequired("Error: Connection activation failed: (7) Secrets were required, but not provided."), true);
    assert.equal(N.detectPasswordRequired("Error: Connection activation failed: No secrets provided"), true);
    assert.equal(N.detectPasswordRequired("Error: Connection 'X' is not available on device wlan0 because device is not ready"), false);
    assert.equal(N.detectPasswordRequired("Connection successfully activated (D-Bus active path: /org/...)"), false);
    assert.equal(N.detectPasswordRequired(""), false);
});

test("radio, link speed and security helpers", () => {
    assert.equal(N.parseRadio("enabled"), true);
    assert.equal(N.parseRadio("disabled"), false);
    assert.equal(N.formatLinkSpeed("1000"), "1 Gbps");
    assert.equal(N.formatLinkSpeed("100"), "100 Mbps");
    assert.equal(N.formatLinkSpeed("2500"), "2.5 Gbps");
    assert.equal(N.formatLinkSpeed("10000"), "10 Gbps");
    assert.equal(N.formatLinkSpeed(""), "");
    assert.equal(N.securityRequiresPassword("WPA1 WPA2"), true);
    assert.equal(N.securityRequiresPassword("WPA3"), true);
    assert.equal(N.securityRequiresPassword("--"), false);
    assert.equal(N.securityRequiresPassword(""), false);
    assert.equal(N.securityRequiresPassword("OWE"), false);
});
```

- [ ] **Step 2: Run the tests to confirm they fail**

Run: `node --test tests/js/nmcli-parse.test.mjs`
Expected: FAIL (ENOENT `NmcliParse.js`).

- [ ] **Step 3: Implement `NmcliParse.js`**

Per the tests above and spec §3: `splitTerse`/`parse*` unescape `\:` and `\\`; `parseDeviceShowBlocks` splits on `GENERAL.DEVICE:` into objects keyed by the text before the first `:` (trimmed); `extractDetails(block)` returns `{ device, type, state, connection, mac, mtu, ipv4: [], gateway4, dns4: [], ipv6: [], gateway6, dns6: [] }` collecting indexed keys (`IP4.ADDRESS[n]`, `IP4.DNS[n]`, ...), turning `--` into `""`; `detectPasswordRequired` mirrors the phrase checks in design (must be true for secrets/password phrases, false when the text contains `Connection activated` or `successfully`); `securityRequiresPassword` false for empty/`--`/`open`/`owe` (case-insensitive) else true; `formatLinkSpeed` maps Mbps to `"100 Mbps"`, `"1 Gbps"`, `"2.5 Gbps"` etc. (divide by 1000, drop `.0`).

- [ ] **Step 4a: Implement `Nmcli.qml`**

`Nmcli.qml`: properties/functions from spec §3 (including `connectionInfo(name)`). Commands (verify on this machine when implementing; sample outputs in tests above):
- devices: `nmcli -t -f DEVICE,TYPE,STATE,CONNECTION device`
- radio: `nmcli radio wifi`
- wifi list: `nmcli -t -f SSID,SIGNAL,SECURITY,ACTIVE device wifi list` (rescan via `nmcli device wifi rescan`, ignoring "Scanning not allowed" errors; timer uses `Config.nexus.networkRescanInterval` while enabled)
- saved: `nmcli -t -f NAME,TYPE connection show`; for `802-11-wireless` connections fetch the ssid with `nmcli -g 802-11-wireless.ssid connection show <name>` (verified: exits 0 with empty output for non-wifi connections); build `savedConnectionSsids`/`savedConnectionSecurity` (security via `nmcli -g 802-11-wireless-security.key-mgmts connection show <name>` or the scan's security when available)
- connect: `nmcli device wifi connect <ssid>` / `nmcli device wifi connect <ssid> password <password>`; queue sequentially through `wifiConnectionQueue`; on failure detect password requirement with `NmcliParse.detectPasswordRequired` and emit `connectionFailed(ssid)`; expose `connecting`, `pendingConnection`
- disconnect: `nmcli device disconnect <wifi interface>`; forget: `nmcli connection delete <saved connection name>`
- details: `nmcli device show <device>` parsed with `NmcliParse.parseDeviceShowBlocks`/`extractDetails` into `wirelessDeviceDetails`/`ethernetDeviceDetails`; `ethernetDevices` entries `{ name, state, connection, connected, speed, details }`; link speed read from `/sys/class/net/<iface>/speed`; `hasAvailableEthernet` = any ethernet device state !== "unavailable"; `activeEthernet` = first connected; `isConnected` / `activeInterface` / `activeConnection` from devices.
- Poll devices every 5 s (timer) and refresh saved connections after connect/disconnect; `available` set true after first successful nmcli call, false if nmcli is missing.

- [ ] **Step 4b: Rewrite `Network.qml` as the facade**

`Network.qml` becomes a facade over `Nmcli` keeping the existing API and object shapes used by `StatusCapsule` and `NetworkSection`: `wifiNetworks` maps `Nmcli.networks` to `{ name: ssid, connected: active, known: savedConnectionSsids matches ssid case-insensitively, security, signalStrength: signal, needsPassword: NmcliParse.securityRequiresPassword(security) }` sorted connected first, known next, strongest first; `wifiEnabled` = `Nmcli.wifiEnabled`; `wifiHardwareEnabled` = `Nmcli.wifiEnabled`; `wiredConnected` = any `Nmcli.ethernetDevices` connected; `wifiConnected` = any active network; `connected` = either; `activeName` = active ssid or active ethernet connection; `icon` matches the current behaviour (`lan`, `wifi`, `wifi_off`); `toggleWifi()` -> `Nmcli.toggleWifi()`; `needsPassword(n)` -> `!!n.needsPassword`; `connectNetwork(n)` -> disconnect when connected, else `Nmcli.connect(n.name, "")` when known or open; `connectWithPassword(n, p)` -> `Nmcli.connect(n.name, p)`; `requestScan()` -> `Nmcli.scan()`; `wifiDevice`/`wiredDevice` expose `{ connected, name }` views or null (check existing consumers with `grep -rn "Network\\.wifiDevice\\|Network\\.wiredDevice" quickshell` and keep only what is used).

- [ ] **Step 5: Run tests and the smoke check with the network popup**

Run: `node --test tests/js/nmcli-parse.test.mjs`
Expected: PASS.
Run:
```bash
tests/run-shell.sh <<'EOF'
ipc drawers open network
sleep 0.5
ipc drawers close
EOF
```
Expected: exit 0, no output.

- [ ] **Step 6: Commit**

```bash
git add quickshell/services/NmcliParse.js quickshell/services/Nmcli.qml quickshell/services/Network.qml tests/js/nmcli-parse.test.mjs
git commit -m "Add nmcli-backed network service with parse helpers"
```

---

### Task 6: `Vpn` service and provider adapters

**Files:**
- Create: `quickshell/services/VpnProviders.js`
- Create: `quickshell/services/Vpn.qml`
- Modify: `quickshell/shell.qml`
- Create: `tests/js/vpn-providers.test.mjs`

**Interfaces:**
- Consumes: `Config.utilities.vpn` (`enabled`, `selectedProvider`, `providers`), `Config.utilities.toasts.vpnChanged`, `Toaster`.
- Produces: `VpnProviders.js` (`resolveProvider`, `parseTailscaleStatus`, `parseNetBirdStatus`, `parseWarpStatus`, `parseInterfaceStatus`, `parseWarpServer`, `extractAuthUrl`); `Vpn` singleton (`providers`, `selectedProvider`, `selected`, `active`, `enabled`, `connected`, `connecting`, `disconnecting`, `status`, `connectedSince`, `bytesIn`, `bytesOut`, `pingMs`, `serverLocation`, `addProvider`, `updateProvider`, `deleteProvider`, `setActiveProvider`, `ensureSelection`, `connect`, `disconnect`, `toggle`, `checkStatus`, `refreshStats`).

- [ ] **Step 1: Write the failing provider tests**

`tests/js/vpn-providers.test.mjs`:

```js
import test from "node:test";
import assert from "node:assert";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { loadQmlLibrary } from "../lib/qml-library.mjs";

const dir = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../../quickshell/services");
const V = loadQmlLibrary(path.join(dir, "VpnProviders.js"), ["resolveProvider", "parseTailscaleStatus",
    "parseNetBirdStatus", "parseWarpStatus", "parseInterfaceStatus", "parseWarpServer", "extractAuthUrl"]);

test("resolveProvider merges adapter defaults and custom overrides", () => {
    const ts = V.resolveProvider({ id: "a", name: "tailscale" });
    assert.equal(ts.displayName, "Tailscale");
    assert.equal(ts.interface, "tailscale0");
    assert.deepEqual(Array.from(ts.connectCmd), ["tailscale", "up"]);
    assert.equal(ts.statusCmd ? ts.statusCmd[0] : null, "tailscale");
    const custom = V.resolveProvider({ id: "b", name: "tailscale", displayName: "Work", interface: "ts9", connectCmd: ["ts", "up"], disconnectCmd: ["ts", "down"] });
    assert.equal(custom.displayName, "Work");
    assert.equal(custom.interface, "ts9");
    assert.deepEqual(Array.from(custom.connectCmd), ["ts", "up"]);
    const unknown = V.resolveProvider({ id: "c", name: "myvpn" });
    assert.equal(unknown.displayName, "myvpn");
    assert.equal(unknown.interface, "myvpn");
    assert.deepEqual(Array.from(unknown.connectCmd), ["myvpn", "up"]);
    assert.deepEqual(Array.from(unknown.disconnectCmd), ["myvpn", "down"]);
    const wg = V.resolveProvider({ id: "d", name: "wireguard", interface: "wg0" });
    assert.deepEqual(Array.from(wg.connectCmd), ["pkexec", "wg-quick", "up", "wg0"]);
    assert.equal(wg.statusCmd, null);
});

test("tailscale status parsing", () => {
    const running = V.parseTailscaleStatus(JSON.stringify({ BackendState: "Running", Peer: { "nodekey:1": { ExitNode: true, DNSName: "exit.example.ts.net." } } }));
    assert.equal(running.connected, true);
    assert.equal(running.state, "connected");
    assert.equal(running.server, "exit.example.ts.net");
    const needs = V.parseTailscaleStatus(JSON.stringify({ BackendState: "NeedsLogin", AuthURL: "https://login.tailscale.com/a/xyz" }));
    assert.equal(needs.state, "needs-auth");
    assert.equal(needs.authUrl, "https://login.tailscale.com/a/xyz");
    assert.equal(V.parseTailscaleStatus("").state, "disconnected");
    assert.equal(V.parseTailscaleStatus("Tailscale is not running").state, "disconnected");
});

test("netbird status parsing", () => {
    const ok = V.parseNetBirdStatus(JSON.stringify({ management: { connected: true, url: "https://api.netbird.io:443" }, signal: { connected: true } }));
    assert.equal(ok.connected, true);
    assert.equal(ok.server, "api.netbird.io");
    const auth = V.parseNetBirdStatus(JSON.stringify({ management: { connected: false, error: "login required" }, signal: { connected: false } }));
    assert.equal(auth.state, "needs-auth");
    assert.equal(V.parseNetBirdStatus("not json").state, "error");
});

test("warp status parsing checks disconnected before connected", () => {
    assert.equal(V.parseWarpStatus("Status update: Disconnected").state, "disconnected");
    assert.equal(V.parseWarpStatus("Status update: Connected").connected, true);
    assert.equal(V.parseWarpStatus("Registration Missing").state, "needs-auth");
    assert.equal(V.parseWarpStatus("Connecting").state, "connecting");
    assert.equal(V.parseWarpStatus("weird").state, "error");
});

test("generic provider helpers", () => {
    assert.equal(V.parseInterfaceStatus("2: wg0: <POINTOPOINT> mtu 1420", "wg0").connected, true);
    assert.equal(V.parseInterfaceStatus("1: lo: <LOOPBACK>", "wg0").connected, false);
    assert.equal(V.parseWarpServer("Endpoint: 162.159.192.1:2408"), "162.159.192.1");
    assert.equal(V.extractAuthUrl("To authenticate, visit https://login.tailscale.com/a/abc123"), "https://login.tailscale.com/a/abc123");
    assert.equal(V.extractAuthUrl("no url here"), "");
});
```

- [ ] **Step 2: Run it to confirm it fails**

Run: `node --test tests/js/vpn-providers.test.mjs`
Expected: FAIL (ENOENT `VpnProviders.js`).

- [ ] **Step 3: Implement `VpnProviders.js`**

Per spec §3 / tests: adapters `wireguard` (iface from config, `pkexec wg-quick up/down <iface>`, no status command), `warp` (`CloudflareWARP`, service `warp-svc`, `warp-cli connect/disconnect/status`, register/server commands), `netbird` (`wt0`, service `netbird`, `netbird up --no-browser` / `down`, `netbird status --json`), `tailscale` (`tailscale0`, service `tailscaled`, `tailscale up/down`, `tailscale status --json`); `resolveProvider(entry)` returns `{ id, name, displayName, interface, connectCmd, disconnectCmd, statusCmd, service, registerCmd, serverCmd, parse, parseServer, connectHint }` merging config overrides over adapter defaults, unknown names -> displayName/interface = name, `["<name>","up"]`/`["<name>","down"]`, `statusCmd: null`; status parsers return `{ connected, state, reason, authUrl, server }` with the states exercised by the tests.

- [ ] **Step 4a: Implement `Vpn.qml`**

Per spec §3: providers from `Config.utilities.vpn.providers` (reassign the array on add/update/delete/setActiveProvider because it is a `var` config list); provider CRUD + selection helpers; status polling timer (2 s) only while `enabled && selected`; connect/disconnect via `Process`, auth URL extraction from output lines, failure toasts gated by `Config.utilities.toasts.vpnChanged`; `refreshStats()` fills `connectedSince`, `bytesIn`/`bytesOut` (from `/sys/class/net/<iface>/statistics/rx_bytes|tx_bytes` formatted with `Units.formatData`), `pingMs`/`serverLocation` where provider output supplies them; auto-connect at startup when `enabled` and a provider is selected; `connect()`/`disconnect()` set `Config.utilities.vpn.enabled`; `setActiveProvider(index)` while connected disconnects and reconnects with the new provider.

- [ ] **Step 4b: Force-load `Vpn` in `shell.qml`**

Add `Vpn` to the `shell.qml` `Component.onCompleted` references.

- [ ] **Step 5: Run tests and smoke**

Run: `node --test tests/js/vpn-providers.test.mjs`
Expected: PASS.
Run: `tests/qml-smoke.sh`
Expected: exit 0.

- [ ] **Step 6: Commit**

```bash
git add quickshell/services/VpnProviders.js quickshell/services/Vpn.qml quickshell/shell.qml tests/js/vpn-providers.test.mjs
git commit -m "Add VPN service with provider adapters"
```

---

### Task 7: `Cava` and `Audio` extensions

**Files:**
- Create: `quickshell/services/CavaParse.js`
- Create: `quickshell/services/Cava.qml`
- Modify: `quickshell/services/Audio.qml`
- Modify: `quickshell/shell.qml`
- Create: `tests/js/cava-parse.test.mjs`

**Interfaces:**
- Consumes: `Config.services.visualiserBars`, `Config.utilities.toasts.audioOutputChanged`/`audioInputChanged`, `Pipewire`, `Toaster`.
- Produces: `CavaParse.js` (`parseFrame`); `Cava` singleton (`bars`, `values: list<real>`, `available`, `running`, `acquire(owner)`, `release(owner)`); `Audio` additions (`sources`, `streams`, `previousSinkName`, `previousSourceName`, `cava`, `setSourceVolume(v)`, `incrementSourceVolume(amount)`, `decrementSourceVolume(amount)`, `setAudioSource(node)`, `cycleNextAudioOutput()`, `setStreamVolume(stream, v)`, `setStreamMuted(stream, muted)`, `getStreamVolume(stream)`, `getStreamMuted(stream)`, `getStreamName(stream)`), IPC `audio cycleOutput()`.

- [ ] **Step 1: Write the failing cava parser test**

`tests/js/cava-parse.test.mjs`:

```js
import test from "node:test";
import assert from "node:assert";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { loadQmlLibrary } from "../lib/qml-library.mjs";

const dir = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../../quickshell/services");
const C = loadQmlLibrary(path.join(dir, "CavaParse.js"), ["parseFrame"]);

test("parseFrame normalises values and pads/ignores bad tokens", () => {
    assert.deepEqual(Array.from(C.parseFrame("0;25;100;150", 4)), [0, 0.25, 1, 1]);
    assert.deepEqual(Array.from(C.parseFrame("10;20", 4)), [0.1, 0.2, 0, 0]);
    assert.deepEqual(Array.from(C.parseFrame("bad;;50;", 3)), [0, 0, 0.5]);
    assert.deepEqual(Array.from(C.parseFrame("", 3)), [0, 0, 0]);
});
```

- [ ] **Step 2: Run it to confirm it fails**

Run: `node --test tests/js/cava-parse.test.mjs`
Expected: FAIL (ENOENT `CavaParse.js`).

- [ ] **Step 3a: Implement `CavaParse.js`**

`CavaParse.js`: `parseFrame(line, bars)` per the test (split on `;`, first `bars` tokens, numeric `value / 100` clamped to `0..1`, anything else `0`).

- [ ] **Step 3b: Implement `Cava.qml`**

`Cava.qml`: per spec §4 — consumer set via `acquire(owner)`/`release(owner)`; when consumers exist, ensure `$HOME/.local/state/isleap-shell/cava-raw.conf` is written (`mkdir -p` then FileView `setText`) with the config from spec §4 and run `Process` `["cava", "-p", configPath]`; stdout `SplitParser` lines -> `values = CavaParse.parseFrame(line, bars)`; restart when `Config.services.visualiserBars` changes and running; stop the process when no consumers remain; on non-zero exit/missing cava set `available = false` and leave values zero (retry on next acquire); `running` reflects the process; `bars` = config value; `values` initialised to `bars` zeros. Do not log warnings on expected failures.

- [ ] **Step 4a: Implement `Audio.qml` extensions**

Per spec §4:
- Use `Cava` and `Toaster` singletons directly by name (same `qs.services` module).
- Replace the computed `sinks` with computed `sinks`, `sources`, `streams` lists using the node rules: `!isStream && isSink` -> sinks, `!isStream && audio` -> sources, `isStream && audio` -> streams; refresh in `Component.onCompleted` and on `Pipewire.nodes` values changes. Add `previousSinkName`/`previousSourceName` strings; `PwObjectTracker.objects` includes sink, source, sinks, sources, streams.
- Functions: leave existing `setVolume` clamp (1.5) unchanged. `increment(step)`/`decrement(step)` default to `Config.services.audioIncrement` when step omitted (keep explicit step working for existing callers). `setSourceVolume(v)` sets `source.audio.volume` clamped `0..1`; increment/decrement source using `audioIncrement`; `setAudioSource(node)` sets `Pipewire.preferredDefaultAudioSource`; `setAudioSink(node)` exists; `cycleNextAudioOutput()` picks the sink after the current in `sinks` (wraps) and calls `setAudioSink`; stream helpers use `stream.audio.volume`/`muted`; `getStreamName(stream)` = `stream.properties["application.name"] || stream.description || stream.name || "Unknown application"`.
- `readonly property alias cava: Cava` (or property var) exposing the Cava singleton.
- Toasts: `onSinkChanged`/`onSourceChanged` compare `description || name || "Unknown audio device"` with previous; toast only when a previous non-empty name existed and changed, gated by `Config.utilities.toasts.audioOutputChanged` / `audioInputChanged`: `"Audio output changed"/"Now using: <name>"/"volume_up"` and `"Audio input changed"/"Now using: <name>"/"mic"`; seed previous names in `Component.onCompleted`.
- IPC target `audio`: `cycleOutput()` calls `cycleNextAudioOutput()`.

- [ ] **Step 4b: Force-load `Cava` in `shell.qml`**

Add `Cava` to the `shell.qml` `Component.onCompleted` references.

- [ ] **Step 5: Run tests and integration check**

Run: `node --test tests/js/cava-parse.test.mjs`
Expected: PASS.
Run:
```bash
tests/run-shell.sh <<'EOF'
[ "$(ipc toaster count)" = "1" ]
ipc drawers open audio
sleep 0.6
ipc drawers close
[ "$(ipc toaster count)" = "1" ]
EOF
```
Expected: exit 0, no output (opening the audio drawer loads `Audio` and must not create startup toasts).

- [ ] **Step 6: Commit**

```bash
git add quickshell/services/CavaParse.js quickshell/services/Cava.qml quickshell/services/Audio.qml quickshell/shell.qml tests/js/cava-parse.test.mjs
git commit -m "Add cava visualiser provider and per-app audio APIs"
```

---

### Task 8: Brightness per-monitor + IPC, Player extensions

**Files:**
- Create: `quickshell/services/BrightnessParse.js`
- Modify: `quickshell/services/Brightness.qml`
- Create: `quickshell/services/PlayerHelpers.js`
- Modify: `quickshell/services/Player.qml`
- Create: `tests/js/brightness-parse.test.mjs`
- Create: `tests/js/player-helpers.test.mjs`

**Interfaces:**
- Consumes: `Config.services.brightnessIncrement`, `Config.services.defaultPlayer`, `Config.services.playerAliases`, `Config.utilities.toasts.nowPlaying`, `Toaster`, `Hypr.focusedMonitor`.
- Produces: `BrightnessParse.js` (`parseBrightnessctlInfo`, `parseDdcInfo`, `parseDdcDetect`, `parseValueArg`); `Brightness` with added `monitors` and IPC `brightness` (`get`, `getFor`, `set`, `setFor`, `increase`, `decrease`); `PlayerHelpers.js` (`resolveIdentity`, `resolveArtUrl`, `pickActivePlayer`); `Player` with alias identity, art fallback, default-player tie-break and now-playing toast.

- [ ] **Step 1: Write the failing tests**

`tests/js/brightness-parse.test.mjs`:

```js
import test from "node:test";
import assert from "node:assert";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { loadQmlLibrary } from "../lib/qml-library.mjs";

const dir = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../../quickshell/services");
const B = loadQmlLibrary(path.join(dir, "BrightnessParse.js"), ["parseBrightnessctlInfo", "parseDdcInfo", "parseDdcDetect", "parseValueArg"]);

test("brightnessctl and ddcutil info parsing", () => {
    assert.deepEqual(B.parseBrightnessctlInfo("intel_backlight,backlight,120,50,960\n"), { percent: 50, max: 960 });
    assert.deepEqual(B.parseDdcInfo("VCP 10 C 50 100"), { percent: 50, max: 100 });
    assert.equal(B.parseDdcInfo("garbage"), null);
});

test("ddcutil detect --brief parsing", () => {
    const displays = B.parseDdcDetect("Display 1\n   I2C bus:          /dev/i2c-6\n   DRM connector:    card1-DP-2\n   drm_connector_id: 1150\n   Monitor:          ACR:KG242Y P:\n\nDisplay 2\n   I2C bus:          /dev/i2c-7\n   DRM connector:    card1-DP-3\n   Monitor:          DEL:ABC123\n");
    assert.equal(displays.length, 2);
    assert.deepEqual(displays[0], { display: 1, bus: "/dev/i2c-6", connector: "card1-DP-2", model: "ACR:KG242Y P:" });
    assert.equal(displays[1].connector, "card1-DP-3");
});

test("parseValueArg supports brightnessctl-style values", () => {
    assert.equal(B.parseValueArg("50%", 20), 50);
    assert.equal(B.parseValueArg("+10%", 20), 30);
    assert.equal(B.parseValueArg("10%-", 20), 10);
    assert.equal(B.parseValueArg("-10%", 20), 10);
    assert.equal(B.parseValueArg("0.5", 20), 50);
    assert.equal(B.parseValueArg("+0.1", 20), 30);
    assert.equal(B.parseValueArg("0.1-", 20), 10);
    assert.equal(B.parseValueArg("+200%", 50), 100);
    assert.equal(B.parseValueArg("-90%", 20), 1);
    assert.equal(B.parseValueArg("abc", 20), null);
});
```

`tests/js/player-helpers.test.mjs`:

```js
import test from "node:test";
import assert from "node:assert";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { loadQmlLibrary } from "../lib/qml-library.mjs";

const dir = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../../quickshell/services");
const P = loadQmlLibrary(path.join(dir, "PlayerHelpers.js"), ["resolveIdentity", "resolveArtUrl", "pickActivePlayer"]);

test("resolveIdentity maps aliases", () => {
    const aliases = [{ from: "com.github.th_ch.youtube_music", to: "YT Music" }];
    assert.equal(P.resolveIdentity("com.github.th_ch.youtube_music", aliases), "YT Music");
    assert.equal(P.resolveIdentity("Spotify", aliases), "Spotify");
});

test("resolveArtUrl adds YouTube fallback", () => {
    assert.equal(P.resolveArtUrl("https://art/1.jpg", "https://www.youtube.com/watch?v=abc"), "https://art/1.jpg");
    assert.equal(P.resolveArtUrl("", "https://www.youtube.com/watch?v=dQw4w9WgXcQ"), "https://img.youtube.com/vi/dQw4w9WgXcQ/hqdefault.jpg");
    assert.equal(P.resolveArtUrl("", "https://example.com/x"), "");
});

test("pickActivePlayer prefers playing, then default player", () => {
    const players = [
        { identity: "A", isPlaying: false, playbackState: 1 },
        { identity: "Spotify", isPlaying: false, playbackState: 1 },
        { identity: "com.github.th_ch.youtube_music", isPlaying: false, playbackState: 1 }
    ];
    const map = id => P.resolveIdentity(id, [{ from: "com.github.th_ch.youtube_music", to: "YT Music" }]);
    assert.equal(P.pickActivePlayer(players, null, "YT Music", map, 2).identity, "com.github.th_ch.youtube_music");
    assert.equal(P.pickActivePlayer([{ identity: "A", isPlaying: true, playbackState: 0 }, ...players], null, "Spotify", map, 2).identity, "A");
    assert.equal(P.pickActivePlayer(players, players[0], "Spotify", map, 2).identity, "A");
    assert.equal(P.pickActivePlayer([], null, "Spotify", map, 2), null);
});
```

- [ ] **Step 2: Run tests to confirm they fail**

Run: `node --test tests/js/brightness-parse.test.mjs tests/js/player-helpers.test.mjs`
Expected: FAIL (ENOENT for both helper modules).

- [ ] **Step 3a: Implement `BrightnessParse.js` and the `Brightness.qml` rewrite**

`BrightnessParse.js`: per tests; `parseBrightnessctlInfo` takes line 0 of the machine-readable info, splits `,`, percent = field 3, max = field 4 (matches current `parseInfo`); `parseDdcInfo` regex `VCP\s+10\s+\w+\s+(\d+)\s+(\d+)`, returns null when no match; `parseDdcDetect` parses `Display N` blocks (`I2C bus`, `DRM connector`, `Monitor`); `parseValueArg(arg, currentPercent)`: `%` values are percentages, otherwise fractions of 100 (`0.5` = 50), leading `+`/`-` or trailing `-` are relative to current, others absolute; round and clamp `1..100`; unparseable -> null.

`Brightness.qml`: per spec §4:
- Controllers per `Quickshell.screens` monitor; detection order `asdbctl` (when installed and monitor model starts with `StudioDisplay`) -> `ddcutil --display <n>` matched from `parseDdcDetect` connector (strip `cardN-` prefix to match the Hyprland monitor name, e.g. `card1-DP-2` -> `DP-2`) -> `brightnessctl` backlight (existing single-backlight behaviour for laptop panels). Expose `monitors` entries `{ screenName, brightness (0..1), percent (int), available, method, setBrightness(v), setPercent(p), increment(), decrement() }`. Detection is async and must not block shell start.
- Legacy API (`available`, `percent`, `max`, `backend`, `setPercent(v)`, `increment(step)`, `decrement(step)`) delegates to the focused monitor (matching `Hypr.focusedMonitor?.name`), falling back to the first available / first monitor; keep `setPercent` clamping 1..100 and the existing OSD/control-center behaviour. `increment`/`decrement` without a step use `Config.services.brightnessIncrement * 100` when available (existing explicit-step callers still work).
- IPC `brightness`: `get()` returns the focused monitor percent (`-1` when unavailable); `getFor(query)` finds a monitor by case-insensitive substring of screenName/connector/model or display index; `set(value)` / `setFor(query, value)` parse with `parseValueArg` against the current percent and set; `increase()`/`decrease()` step by `brightnessIncrement`; return the new percent or `-1` on failure/unknown monitor.
- Poll active backends (existing poll timer pattern; ~4 s for DDC, keep 750 ms for brightnessctl), flushing pending sets.

- [ ] **Step 3b: Implement `PlayerHelpers.js` and the `Player.qml` extensions**

`PlayerHelpers.js`: per tests; `pickActivePlayer(players, manual, defaultIdentity, mapIdentity, stoppedState)` order: manual if present -> first `isPlaying` -> first whose `mapIdentity(p.identity) === defaultIdentity` (when non-empty) -> first `playbackState !== stoppedState` -> first -> null; `resolveArtUrl(artUrl, metadataUrl)` returns artUrl when non-empty, else for `https://www.youtube.com/watch?v=<11 chars>` returns `https://img.youtube.com/vi/<id>/hqdefault.jpg`, else `""`.

`Player.qml`: keep existing API/IPC; add `import "PlayerHelpers.js" as Helpers`; `identity` uses `Helpers.resolveIdentity(player.identity || "", Config.services.playerAliases)`; `artUrl` uses `Helpers.resolveArtUrl(player.trackArtUrl || "", player.metadata?.["xesam:url"] || "")`; `player` selection uses `Helpers.pickActivePlayer(players, manualPlayer, Config.services.defaultPlayer, id => Helpers.resolveIdentity(id, Config.services.playerAliases), MprisPlaybackState.Stopped)`. Now-playing toast: debounce title/artist/length changes (250 ms) — compute key `identity|title|artist`; skip at startup by seeding the key in `Component.onCompleted` from the current track; when key changes, both title and artist are non-empty, and `Config.utilities.toasts.nowPlaying`, push `Toaster.toast(title, artist, "music_note", "info")` (icon or `artUrl` optional; keep `"music_note"`).

- [ ] **Step 4: Run tests and IPC checks**

Run: `node --test tests/js/brightness-parse.test.mjs tests/js/player-helpers.test.mjs`
Expected: PASS.
Run:
```bash
tests/run-shell.sh <<'EOF'
v=-1
for _ in $(seq 1 40); do
  v=$(ipc brightness get)
  [ "$v" != "-1" ] && break
  sleep 0.5
done
case "$v" in ''|*[!0-9]*) exit 1;; esac
[ "$v" -ge 1 ] && [ "$v" -le 100 ]
ipc mpris list >/dev/null
EOF
```
Expected: exit 0, no output (DDC brightness on this machine resolves to a number; `-1` only acceptable if no monitor backend is available).

- [ ] **Step 5: Commit**

```bash
git add quickshell/services/BrightnessParse.js quickshell/services/Brightness.qml quickshell/services/PlayerHelpers.js quickshell/services/Player.qml tests/js/brightness-parse.test.mjs tests/js/player-helpers.test.mjs
git commit -m "Add per-monitor brightness IPC and player identity/art helpers"
```

---

### Task 9: Weather and Lyrics extensions

**Files:**
- Create: `quickshell/services/WeatherHelpers.js`
- Modify: `quickshell/services/Weather.qml`
- Create: `quickshell/services/LyricsFiles.js`
- Create: `quickshell/services/NeteaseLyrics.js`
- Modify: `quickshell/services/Lyrics.qml`
- Create: `tests/js/weather-helpers.test.mjs`
- Create: `tests/js/lyrics-files.test.mjs`
- Create: `tests/js/netease-lyrics.test.mjs`

**Interfaces:**
- Consumes: `Units.weatherUnit`, `Config.services.weatherLocation`, `Config.services.weatherUnits`, `Config.services.lyricsBackend`, `Config.paths.lyricsDir`, `LrcParser.js`, existing `Weather` and `Lyrics` public properties/functions.
- Produces: `WeatherHelpers.js` (`resolveLocation`, `applyUnit`, `parseHourly`); `Weather` adds `hourlyForecast`, `unit` is now `"celsius"|"fahrenheit"|"kelvin"`, existing properties preserved; `LyricsFiles.js` (`backendOrder`, `normalizeName`, `findLocalFile`); `NeteaseLyrics.js` (`parseSearch`, `parseLyric`); `Lyrics` adds `backend`, `offset`, `candidates`, `selectCandidate(index)`.

- [ ] **Step 1: Write the failing tests**

`tests/js/weather-helpers.test.mjs`:

```js
import test from "node:test";
import assert from "node:assert";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { loadQmlLibrary } from "../lib/qml-library.mjs";

const dir = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../../quickshell/services");
const W = loadQmlLibrary(path.join(dir, "WeatherHelpers.js"), ["resolveLocation", "applyUnit", "parseHourly"]);

test("resolveLocation precedence", () => {
    assert.deepEqual(W.resolveLocation("", "London", null, null), { kind: "city", city: "London" });
    assert.deepEqual(W.resolveLocation("", "", 51.5, -0.12), { kind: "coords", lat: 51.5, lon: -0.12 });
    assert.deepEqual(W.resolveLocation("48.2, 16.37", "", null, null), { kind: "coords", lat: 48.2, lon: 16.37 });
    assert.deepEqual(W.resolveLocation("Vienna", "", 48, 16), { kind: "city", city: "Vienna" });
    assert.deepEqual(W.resolveLocation("", "", null, null), { kind: "ip" });
});

test("applyUnit converts to kelvin and passes other units through", () => {
    const parsed = { current: { temp: 20, feelsLike: 19 }, daily: [{ high: 25, low: 10 }] };
    const same = W.applyUnit(parsed, "celsius");
    assert.equal(same.current.temp, 20);
    const k = W.applyUnit(parsed, "kelvin");
    assert.equal(k.current.temp, 293.15);
    assert.equal(k.current.feelsLike, 292.15);
    assert.equal(k.daily[0].high, 298.15);
    assert.equal(parsed.current.temp, 20);
});

test("parseHourly maps time/temp/code with optional kelvin offset", () => {
    const data = { hourly: { time: ["2026-12-17T10:00", "2026-12-17T11:00"], temperature_2m: [3.2, 4.5], weather_code: [1, 3] } };
    const h = W.parseHourly(data, 0);
    assert.equal(h.length, 2);
    assert.deepEqual(h[0], { time: "2026-12-17T10:00", temp: 3.2, code: 1 });
    const k = W.parseHourly(data, 273.15);
    assert.ok(Math.abs(k[0].temp - 276.35) < 1e-9);
});
```

`tests/js/lyrics-files.test.mjs`:

```js
import test from "node:test";
import assert from "node:assert";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { loadQmlLibrary } from "../lib/qml-library.mjs";

const dir = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../../quickshell/services");
const L = loadQmlLibrary(path.join(dir, "LyricsFiles.js"), ["backendOrder", "normalizeName", "findLocalFile"]);

test("backendOrder cycles by preferred backend", () => {
    assert.deepEqual(Array.from(L.backendOrder("auto")), ["local", "lrclib", "netease"]);
    assert.deepEqual(Array.from(L.backendOrder("local")), ["local", "lrclib", "netease"]);
    assert.deepEqual(Array.from(L.backendOrder("lrclib")), ["lrclib", "netease", "local"]);
    assert.deepEqual(Array.from(L.backendOrder("netease")), ["netease", "local", "lrclib"]);
});

test("findLocalFile matches normalised artist/title filenames", () => {
    assert.equal(L.normalizeName("  Queen - Bohemian Rhapsody! "), "queen bohemian rhapsody");
    assert.equal(L.findLocalFile(["Other.lrc", "Queen - Bohemian Rhapsody.LRC"], "Queen", "Bohemian Rhapsody"), "Queen - Bohemian Rhapsody.LRC");
    assert.equal(L.findLocalFile(["Bohemian Rhapsody.lrc"], "Queen", "Bohemian Rhapsody"), "Bohemian Rhapsody.lrc");
    assert.equal(L.findLocalFile(["Nope.lrc"], "Queen", "Bohemian Rhapsody"), "");
});
```

`tests/js/netease-lyrics.test.mjs`:

```js
import test from "node:test";
import assert from "node:assert";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { loadQmlLibrary } from "../lib/qml-library.mjs";

const dir = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../../quickshell/services");
const N = loadQmlLibrary(path.join(dir, "NeteaseLyrics.js"), ["parseSearch", "parseLyric"]);

test("parseSearch maps songs to candidates", () => {
    const rows = N.parseSearch({ result: { songs: [{ id: 123, name: "Song", ar: [{ name: "Artist" }], al: { name: "Album" }, dt: 215000 }] } });
    assert.deepEqual(Array.from(rows), [{ id: "123", title: "Song", artist: "Artist", album: "Album", duration: 215 }]);
    assert.equal(Array.from(N.parseSearch(null)).length, 0);
});

test("parseLyric handles lrc and instrumental payloads", () => {
    assert.deepEqual(N.parseLyric({ lrc: { lyric: "[00:01.00]Hello" } }), { lrc: "[00:01.00]Hello", instrumental: false });
    assert.deepEqual(N.parseLyric({ nolyric: true }), { lrc: "", instrumental: true });
    assert.deepEqual(N.parseLyric({}), { lrc: "", instrumental: false });
});
```

- [ ] **Step 2: Run the tests to confirm they fail**

Run: `node --test tests/js/weather-helpers.test.mjs tests/js/lyrics-files.test.mjs tests/js/netease-lyrics.test.mjs`
Expected: FAIL (ENOENT helper modules).

- [ ] **Step 3a: Implement `WeatherHelpers.js` and the `Weather.qml` extensions**

`WeatherHelpers.js`: per tests; `resolveLocation(weatherLocation, city, lat, lon)` precedence from spec §4 (coords regex `^-?\d+(\.\d+)?\s*,\s*-?\d+(\.\d+)?$`); `applyUnit(parsed, unit)` returns a shallow copy; for `"kelvin"` add 273.15 to `current.temp`, `current.feelsLike`, and each `daily[i].{high,low}` (assumes Open-Meteo celsius input), else returns the object as-is; `parseHourly(data, offset)` builds `[{ time, temp: Number(temperature_2m[i]) + offset, code: Number(weather_code[i] ?? 0) }]`.

`Weather.qml`: per spec §4 — import WeatherHelpers; `unit` = `Units.weatherUnit`; `tempUnit` = `unit === "fahrenheit" ? "°F" : unit === "kelvin" ? "K" : "°C"`; `windUnit` = `unit === "fahrenheit" ? "mph" : "km/h"`; request URL adds `&temperature_unit=fahrenheit&wind_speed_unit=mph` only for fahrenheit and adds `&hourly=temperature_2m,weather_code`; `applyForecast` = `Codes.buildForecast(data)`, `hourlyForecast = Helpers.parseHourly(data, unit === "kelvin" ? 273.15 : 0)`, apply kelvin conversion to current/daily when kelvin; location resolution per `Helpers.resolveLocation(Config.services.weatherLocation, Config.dashboard.weather.city, Config.dashboard.weather.lat, Config.dashboard.weather.lon)`: overrides from `weatherLocation` (coords directly; city via existing geocoder storing resolved coords in transient properties, not config), config city keeps writing `dashboard.weather.lat/lon`, config coords, and `"ip"` -> ip-api lookup (`http://ip-api.com/json?fields=status,message,city,lat,lon`) with rate-limit backoff (`x-rl`, `x-ttl` headers; ignore if already have cached weather or lookup fails); add listeners on `Config.services.weatherLocation` and `Config.services.weatherUnits` to recompute and `ensureFresh(true)`; cache schema bumps to 3 and includes `hourly` (ignore schema !== 3 on load); keep every existing property used by widgets (`current`, `daily`, `cityLabel`, `hasLocation`, `enabled`, `tempUnit`, `windUnit`, `loading`, `error`, `dashboardActive`, `ensureFresh`, etc.).

- [ ] **Step 3b: Implement `LyricsFiles.js` and `NeteaseLyrics.js`**

`LyricsFiles.js`: per tests; `backendOrder(preferred)` mapping; `normalizeName(s)` lowercase, strip punctuation to spaces, collapse whitespace, trim; `findLocalFile(files, artist, title)` tries normalized `artist title` then `title` against each file's basename without `.lrc`.

`NeteaseLyrics.js`: per tests; `parseSearch(data)` reads `data?.result?.songs` mapping `{ id: String(song.id), title: song.name ?? "", artist: (song.ar?.[0]?.name) ?? "", album: (song.al?.name) ?? "", duration: Math.round(Number(song.dt || 0) / 1000) }` (empty array on bad input); `parseLyric(data)` returns `{ lrc: data?.lrc?.lyric ?? "", instrumental: !!data?.nolyric }`.

- [ ] **Step 3c: Extend `Lyrics.qml` with the backend chain**

`Lyrics.qml`: per spec §4 — add `backend: ""`, `offset: 0`, `candidates: []`, `selectCandidate(index)`; rewrite `fetch` into a backend chain driven by `LyricsFiles.backendOrder(Config.services.lyricsBackend)`:
- local: list `Config.paths.lyricsDir` (expand `~`; missing dir -> next backend) with `find <dir> -maxdepth 1 -type f -iname '*.lrc' -printf '%f\n'` via `Process`, choose with `findLocalFile`, read the file, parse with `Lrc.parse`; add local matches to `candidates` as `{ backend: "local", id: filename, title, artist, album, duration }`
- lrclib: existing get/search logic, entries include `backend: "lrclib"`; candidate `{ backend: "lrclib", id: trackId, ... }` when found
- netease: search `https://music.163.com/api/search/get/web?csrf_token=&s=<title artist>&type=1&offset=0&total=true&limit=5`, `NeteaseLyrics.parseSearch` -> candidates (tagged `backend: "netease"`), then fetch `https://music.163.com/api/song/lyric?id=<id>&lv=-1&tv=-1` for the best candidate (first) and parse `parseLyric` with `Lrc.parse`; if none, try next candidate
- fall through backends in order; final entry error messages unchanged (`"No lyrics found"`, `"Instrumental track"`, offline message); store backend on cached entries; `applyEntry` sets `root.backend = entry.backend || ""`; `resetFields` clears `backend` and `candidates`; `activeIndex` adds `root.offset / 1000` to the comparison time; `selectCandidate(index)` loads the candidate (local file / NetEase id / LRCLIB re-fetch) for the current `requestSeq`, sets `backend`, and stores it.

- [ ] **Step 4: Run tests and dashboard integration check**

Run: `node --test tests/js/weather-helpers.test.mjs tests/js/lyrics-files.test.mjs tests/js/netease-lyrics.test.mjs`
Expected: PASS.
Run:
```bash
tests/run-shell.sh <<'EOF'
ipc drawers open dashboard
ipc dashboard tab weather
sleep 0.8
ipc dashboard tab media
sleep 0.8
ipc drawers close
EOF
```
Expected: exit 0, no output.

- [ ] **Step 5: Commit**

```bash
git add quickshell/services/WeatherHelpers.js quickshell/services/Weather.qml quickshell/services/LyricsFiles.js quickshell/services/NeteaseLyrics.js quickshell/services/Lyrics.qml tests/js/weather-helpers.test.mjs tests/js/lyrics-files.test.mjs tests/js/netease-lyrics.test.mjs
git commit -m "Extend weather location/units/hourly and lyrics backends"
```

---

### Task 10: `Recorder`, dependency docs, final verification

**Files:**
- Create: `quickshell/services/Recorder.qml`
- Modify: `quickshell/shell.qml`
- Modify: `README.md`
- Modify: `install.sh`

**Interfaces:**
- Consumes: `Cli.runner`, `Time.seconds`, `PersistentProperties` (Quickshell), `isleap record` CLI semantics (`isleap record` toggles start/stop; `-p` toggles pause).
- Produces: `Recorder` singleton (`running`, `paused`, `elapsed`, `refCount`, `start(extraArgs = [])`, `stop()`, `togglePause()`).

- [ ] **Step 1a: Implement `Recorder.qml`**

Per spec §2: `PersistentProperties { id: props; property bool running: false; property bool paused: false; property real elapsed: 0; reloadableId: "recorder" }`; `running`/`paused`/`elapsed` aliases; `refCount` int; `start(extraArgs = [])` sets `needsStart`, `startArgs`, runs `checkProc`; `stop()` sets `needsStop`; `togglePause()` sets `needsPause`; `checkProc` runs `["pidof", "gpu-screen-recorder"]`; on exit reconcile state exactly like spec §2 using `commandProc` running `[Cli.runner, "record", ...startArgs]` (start), `[Cli.runner, "record"]` (stop), `[Cli.runner, "record", "-p"]` (pause), then re-run `checkProc` on `commandProc` exit; 1 s `Timer` running only when `refCount > 0` triggers `checkProc`; `Connections` on `Time.seconds` increments `props.elapsed` while `running && !paused`.

- [ ] **Step 1b: Force-load `Recorder` in `shell.qml`**

Add `Recorder` to `shell.qml`'s `Component.onCompleted` references.

- [ ] **Step 2: Update dependency docs**

`README.md` Requirements: add `cava` (audio visualiser), `glib2` (`gdbus`, logind sleep/lock watching), `networkmanager` (`nmcli`, full network/VPN management) to the shell/desktop lists; mention `asdbctl` (optional, Apple Studio Display brightness) next to `ddcutil`. `install.sh`: add `note` entries for `cava`, `glib2`, `networkmanager` in `print_dependency_list`; add `check_cmd cava cava`, `check_cmd gdbus glib2`, `check_cmd nmcli networkmanager` in the dependency checks; add `asdbctl` to the `for cmd in ddcutil kitty` optional loop. No package installation.

- [ ] **Step 3: Final verification**

Run: `node --test tests/js`
Expected: all test files pass.
Run: `bash -n tests/run-shell.sh tests/qml-smoke.sh`
Expected: exit 0.
Run: `tests/qml-smoke.sh`
Expected: exit 0.
Run: `tests/run-shell.sh <<'EOF'` ... all IPC checks from Tasks 3, 4, 7, 8 (toaster count/DND, idleInhibitor, gameMode, audio drawer no-toast, brightness get, mpris list)
Expected: exit 0.
Run: `git status --short`
Expected: only the committed repo state (plus the pre-existing `M AGENTS.md` and `M PROMPTS.md` untouched).

- [ ] **Step 4: Commit**

```bash
git add quickshell/services/Recorder.qml quickshell/shell.qml README.md install.sh
git commit -m "Add recorder service and document new dependencies"
```
