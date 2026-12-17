# Caelestia Parity Launcher Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Bring the launcher to Caelestia v2.6.0 parity: query grammar (`>`/`@`/legacy prefixes), app search rules, actions, qalc calculator, scheme/variant pickers, cliphist clipboard, unified wallpaper grid, and opening/drag/keyboard behaviour — inside isleap's existing frame-attached bottom drawer.

**Architecture:** Pure `.pragma library` JS helpers own query parsing, matching, regex rules, action tables, clipboard/scheme/qalc parsing with Node tests. QML services (`LauncherState`, `Qalculate`, `Clipboard`, `Schemes`) wrap state/CLI/tool processes. The existing 541-line `Launcher.qml` is split into `modules/drawers/launcher/LauncherResults.qml`, `LauncherRows`/row components, `LauncherChips.qml`, `LauncherSearchField.qml`, and an orchestrator; existing `Apps.qml` becomes app-focused.

**Tech Stack:** QML / Quickshell 0.3.2 / Qt 6, Node 26 (`node --test tests/js`), bash helpers (`tests/run-shell.sh`, `tests/qml-smoke.sh`, `tests/popouts-smoke.sh`, new `tests/launcher-smoke.sh`), Quickshell `DesktopEntries`/`Process`/`FileView`, `qalc`, `cliphist`, `wl-copy`, `isleap scheme`, `isleap wallpaper`.

**Spec:** `docs/superpowers/specs/2026-12-17-caelestia-parity-launcher-design.md`

## Global Constraints

- Follow `AGENTS.md`: fresh code (Caelestia GPL-3.0 is reference only), verify Quickshell 0.3.2 APIs in `.qmltypes`, one concern per file ~≤300 lines, `qs -p quickshell` starts with no new WARN/ERROR, commit each working step.
- Do not install packages. Never stage or edit `AGENTS.md` / `PROMPTS.md` (user edits). Do not edit the user's `~/.config/isleap-shell/config.json` or state files during tests.
- No new or renamed config keys: `Config.launcher.maxResults` is `maxShown`; use existing `prefixes.actions` as Caelestia's action prefix, `specialPrefix`, `prefixes.calc`, `prefixes.emoji`, `useFuzzy.*`, `actions`, `favouriteApps`, `hiddenApps`, `enableDangerousActions`, `vimKeybinds`, `enabled`, `showOnHover`, `dragThreshold`, `wallpapers.*`.
- UI text is English. Use `Colors.*`, `Appearance.*`, `MaterialIcon`, `StyledRect`, `StateLayer`/`DashState`, `Anim`/`CAnim`. Keep isleap launcher layout: bottom frame drawer, 64 px rows, 44 px icon circles, 36 px chips, 64 px search pill, 720 px (1040 px wallpaper grid) width, 4×2 grid.
- Tests: `node --test tests/js` (helpers loaded via `loadQmlLibrary(path, names)` — no `.import` in helper JS); `tests/run-shell.sh` starts a fresh shell with `qs -p quickshell`, exposes `ipc`, fails on unexpected logs; baseline tolerated lines unchanged.
- Stage only files named in each task; commit with the given message.

## Review Focus

1. **Hostile/fuzzy query input** — empty prefixes, punctuation/regex metacharacters, malformed regex rules, whitespace and multi-token queries must parse/match deterministically without throwing (Task 1 tests; Task 2 action/query tests).
2. **Missing/failing external tools** — `qalc`, `cliphist`, `wl-copy`, `isleap` CLI may be absent or return malformed JSON/output; services must degrade to fallback/empty state with no warnings or stuck popouts (Tasks 3, 6, 7, 8 tests + shell smoke).
3. **Async result ordering** — fast typing in calculator must discard stale qalc results from earlier expressions; scheme/clipboard refreshes while switching modes or closing must not reopen/leak processes (Task 3 qalc parse tests; Task 6/8/9 static guards + manual/script checks).
4. **Dangerous actions and shell quoting** — `enableDangerousActions=false` hides shutdown/reboot/logout; configured command arrays run as argv without shell interpolation; clipboard delete quotes arbitrary preview text safely (Task 1 `shellQuote` test; Task 2 dangerous gating tests; clipboard parse tests in Task 3).
5. **Launcher opening gestures vs bar/desktop** — bottom-edge hover/drag sensors disabled when bar is on bottom or `showOnHover` is active for drag, never cover search/rows; launcher still opens via bar button and IPC when `enabled` is true (Task 11 static tests + launcher smoke).

---

### Task 1: `LauncherSearch.js` — query parsing, matching, regex rules, state helpers

**Files:**
- Create: `quickshell/services/LauncherSearch.js`
- Create: `tests/js/launcher-search.test.mjs`

**Interfaces:**
- Consumes: nothing.
- Produces:
  - `LauncherSearch.actionPrefix(config) -> string` (`config.launcher.prefixes.actions ?? ">"`, `""` allowed)
  - `LauncherSearch.specialPrefix(config) -> string` (`config.launcher.specialPrefix ?? "@"`, `""` allowed)
  - `LauncherSearch.parseQuery(text, config) -> {mode, query, field, terminalOnly}` with modes `auto|apps|actions|calc|scheme|variant|wallpaper|emoji`; fields `""|"id"|"categories"|"comment"|"exec"|"startupClass"|"genericName"|"keywords"`
  - `LauncherSearch.regexify(pattern) -> string`
  - `LauncherSearch.matchesRegexList(value, patterns) -> bool`
  - `LauncherSearch.scoreText(haystack, query, fuzzy) -> real` (no match `< 0`, empty query `1`)
  - `LauncherSearch.scoreFields(fields, query, fuzzy) -> real` (fields `[{text, weight}]`)
  - `LauncherSearch.compareApps(a, b) -> int` (favourite desc, frequency desc, name localeCompare)
  - `LauncherSearch.terminalCommand(command, terminal) -> string[]` (`[...terminal, "-e", ...command]`)
  - `LauncherSearch.shellQuote(value) -> string`
  - `LauncherSearch.parseFrequencies(text) -> object`, `formatFrequencies(map) -> string`

- [ ] **Step 1: Write the failing test** `tests/js/launcher-search.test.mjs`:

```js
import test from "node:test";
import assert from "node:assert";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { loadQmlLibrary } from "../lib/qml-library.mjs";

const dir = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../../quickshell/services");
const S = loadQmlLibrary(path.join(dir, "LauncherSearch.js"), [
    "actionPrefix", "specialPrefix", "parseQuery", "regexify", "matchesRegexList",
    "scoreText", "scoreFields", "compareApps", "terminalCommand", "shellQuote",
    "parseFrequencies", "formatFrequencies"
]);

const cfg = { launcher: { prefixes: { actions: ">", calc: "=", emoji: ":" }, specialPrefix: "@" } };

test("action prefixes and subcommands", () => {
    assert.equal(S.actionPrefix(cfg), ">");
    assert.equal(S.specialPrefix(cfg), "@");
    assert.equal(S.actionPrefix({ launcher: { prefixes: { actions: "" } } }), "");
    assert.deepEqual(S.parseQuery(">", cfg), { mode: "actions", query: "", field: "", terminalOnly: false });
    assert.deepEqual(S.parseQuery(">files", cfg), { mode: "actions", query: "files", field: "", terminalOnly: false });
    assert.deepEqual(S.parseQuery(">calc 2+2", cfg), { mode: "calc", query: "2+2", field: "", terminalOnly: false });
    assert.deepEqual(S.parseQuery(">calc", cfg), { mode: "actions", query: "calc", field: "", terminalOnly: false });
    assert.deepEqual(S.parseQuery(">wallpaper ", cfg), { mode: "wallpaper", query: "", field: "", terminalOnly: false });
    assert.deepEqual(S.parseQuery(">wallpaper cat", cfg), { mode: "wallpaper", query: "cat", field: "", terminalOnly: false });
    assert.deepEqual(S.parseQuery(">scheme nord", cfg), { mode: "scheme", query: "nord", field: "", terminalOnly: false });
    assert.deepEqual(S.parseQuery(">variant dark", cfg), { mode: "variant", query: "dark", field: "", terminalOnly: false });
});

test("special app prefixes and legacy modes", () => {
    assert.deepEqual(S.parseQuery("@i fire", cfg), { mode: "apps", query: "fire", field: "id", terminalOnly: false });
    assert.deepEqual(S.parseQuery("@c network", cfg), { mode: "apps", query: "network", field: "categories", terminalOnly: false });
    assert.deepEqual(S.parseQuery("@d browser", cfg), { mode: "apps", query: "browser", field: "comment", terminalOnly: false });
    assert.deepEqual(S.parseQuery("@e foot", cfg), { mode: "apps", query: "foot", field: "exec", terminalOnly: false });
    assert.deepEqual(S.parseQuery("@w kitty", cfg), { mode: "apps", query: "kitty", field: "startupClass", terminalOnly: false });
    assert.deepEqual(S.parseQuery("@g browser", cfg), { mode: "apps", query: "browser", field: "genericName", terminalOnly: false });
    assert.deepEqual(S.parseQuery("@k term", cfg), { mode: "apps", query: "term", field: "keywords", terminalOnly: false });
    assert.deepEqual(S.parseQuery("@t term", cfg), { mode: "apps", query: "term", field: "", terminalOnly: true });
    assert.deepEqual(S.parseQuery("@x foo", cfg), { mode: "auto", query: "@x foo", field: "", terminalOnly: false });
    assert.deepEqual(S.parseQuery("=2+2", cfg), { mode: "calc", query: "2+2", field: "", terminalOnly: false });
    assert.deepEqual(S.parseQuery(":smile", cfg), { mode: "emoji", query: "smile", field: "", terminalOnly: false });
    assert.deepEqual(S.parseQuery(":w cat", cfg), { mode: "wallpaper", query: "cat", field: "", terminalOnly: false });
    assert.deepEqual(S.parseQuery(":w", cfg), { mode: "wallpaper", query: "", field: "", terminalOnly: false });
    assert.deepEqual(S.parseQuery("wall cat", cfg), { mode: "wallpaper", query: "cat", field: "", terminalOnly: false });
    assert.deepEqual(S.parseQuery("wall", cfg), { mode: "wallpaper", query: "", field: "", terminalOnly: false });
    assert.deepEqual(S.parseQuery("wallpaper", cfg), { mode: "auto", query: "wallpaper", field: "", terminalOnly: false });
    const off = { launcher: { prefixes: { actions: "", calc: "", emoji: "" }, specialPrefix: "" } };
    assert.deepEqual(S.parseQuery(">calc 2", off), { mode: "auto", query: ">calc 2", field: "", terminalOnly: false });
    assert.deepEqual(S.parseQuery("=2", off), { mode: "auto", query: "=2", field: "", terminalOnly: false });
    assert.deepEqual(S.parseQuery("@i foo", off), { mode: "auto", query: "@i foo", field: "", terminalOnly: false });
});

test("regex anchoring rules and malformed patterns", () => {
    assert.equal(S.regexify("firefox"), "^firefox$");
    assert.equal(S.regexify("^org\\.mozilla\\..*$"), "^org\\.mozilla\\..*$");
    assert.equal(S.regexify("a.b"), "^a\\.b$");
    assert.equal(S.matchesRegexList("firefox", ["firefox"]), true);
    assert.equal(S.matchesRegexList("firefox-esr", ["firefox"]), false);
    assert.equal(S.matchesRegexList("org.mozilla.firefox", ["^org\\.mozilla\\..*$"]), true);
    assert.equal(S.matchesRegexList("kitty", ["["]), false);
    assert.equal(S.matchesRegexList("kitty", []), false);
});

test("substring vs fuzzy scoring and field weights", () => {
    assert.equal(S.scoreText("Firefox", "", false), 1);
    assert.ok(S.scoreText("Mozilla Firefox", "firefox", false) > 0);
    assert.ok(S.scoreText("Mozilla Firefox", "fire fox", false) > 0);
    assert.equal(S.scoreText("Firefox", "ffx", false), -1);
    assert.ok(S.scoreText("Firefox", "ffx", true) > 0);
    assert.ok(S.scoreText("Firefox", "fire", true) > S.scoreText("Firefox", "fox", true));
    assert.ok(S.scoreText("Firefox", "fire", true) > S.scoreText("Mozilla Firefox", "fire", true) - 1000);
    assert.equal(S.scoreText("Firefox", "zzz", true), -1);
    assert.ok(S.scoreFields([{ text: "Firefox", weight: 0.9 }, { text: "firefox", weight: 0.1 }], "fire", false) > 0);
    assert.equal(S.scoreFields([{ text: "Firefox", weight: 1 }], "zzz", true), -1);
});

test("app ordering, terminal commands, quoting and frequency state", () => {
    const apps = [
        { name: "Zed", favourite: false, frequency: 5 },
        { name: "Alpha", favourite: true, frequency: 0 },
        { name: "Beta", favourite: false, frequency: 5 },
        { name: "Apple", favourite: false, frequency: 1 }
    ];
    assert.deepEqual(apps.slice().sort(S.compareApps).map(a => a.name), ["Alpha", "Beta", "Zed", "Apple"]);
    assert.deepEqual(S.terminalCommand(["htop", "-d", "1"], ["foot"]), ["foot", "-e", "htop", "-d", "1"]);
    assert.deepEqual(S.terminalCommand(["htop"], []), ["-e", "htop"]);
    assert.equal(S.shellQuote("it's $HOME"), "'it'\\''s $HOME'");
    assert.deepEqual(S.parseFrequencies('{"frequencies":{"a":3,"b":"2","c":-1,"d":0}}'), { a: 3, b: 2, d: 0 });
    assert.deepEqual(S.parseFrequencies("not json"), {});
    assert.deepEqual(S.parseFrequencies(""), {});
    assert.deepEqual(JSON.parse(S.formatFrequencies({ a: 3, b: 2 })), { frequencies: { a: 3, b: 2 } });
});
```

- [ ] **Step 2: Run failing test**

Run: `node --test tests/js/launcher-search.test.mjs`
Expected: FAIL (missing module).

- [ ] **Step 3: Implement `LauncherSearch.js`**

Implement with `.pragma library`, no imports. Details:
- `parseQuery` trims only for prefix matching? Keep leading text as typed except mode query rest; if `text` isn't string treat `""`. Prefix matching uses `String(text??"")`; should not trim leading spaces (search field may contain). For subcommands require single space after `>calc` etc (`rest.startsWith(name + " ")`, or `rest === name`? tests expect `>calc` actions query "calc"; `>calc 2` calc "2"). For `>wallpaper ` rest exact "wallpaper " → query ""; `>wallpaper cat` query "cat". `wall` exact or starts `"wall "`; existing `:w` exact or `:w ` or `:w` followed whitespace. `@` prefixes require exact `@x ` (single space char) as tests. Unknown `@x` → auto full text. Empty prefix strings disabled.
- `shellQuote`: wrap in single quotes, replace `'` with `'\\''`.
- `scoreText`: implement deterministic; `scoreFields`: non-fuzzy joins field texts with space and calls scoreText(join, query, false); fuzzy computes sum of max(0, scoreText(field.text, query, true)) * weight, returns -1 if <=0; empty query 1.
- `parseFrequencies`: parse JSON; if root has `frequencies` object use; accept numeric values finite >=0 (numeric strings convert if finite >=0); ignore invalid; return new object.
- `formatFrequencies`: `JSON.stringify({frequencies: map})`.

- [ ] **Step 4: Run tests to verify pass**

Run: `node --test tests/js/launcher-search.test.mjs`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add quickshell/services/LauncherSearch.js tests/js/launcher-search.test.mjs
git commit -m "Add launcher search helper"
```

---

### Task 2: `LauncherActions.js` — defaults, config normalization and command kinds

**Files:**
- Create: `quickshell/services/LauncherActions.js`
- Create: `tests/js/launcher-actions.test.mjs`

**Interfaces:**
- Consumes: nothing (no imports).
- Produces:
  - `LauncherActions.defaultActions(runner) -> array` (16 built-ins per spec, commands containing `runner` for `isleap` ones)
  - `LauncherActions.normalizeActions(configActions, enableDangerous, runner) -> array` (config non-empty uses custom entries id `custom:<index>`; empty uses defaults; filters `enabled !== false`; filters dangerous unless enabled)
  - `LauncherActions.actionQueryText(action) -> string` (`name description command joined`)
  - `LauncherActions.actionMode(command) -> {type:"autocomplete", sub} | {type:"setMode", mode} | {type:"exec"} | {type:"none"}`
  - `LauncherActions.autocompleteText(actionPrefix, sub) -> string` (`${prefix}${sub} ` for valid sub `calc|scheme|variant|wallpaper`, else `""`)

- [ ] **Step 1: Write failing test** `tests/js/launcher-actions.test.mjs`:

```js
import test from "node:test";
import assert from "node:assert";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { loadQmlLibrary } from "../lib/qml-library.mjs";

const dir = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../../quickshell/services");
const A = loadQmlLibrary(path.join(dir, "LauncherActions.js"), [
    "defaultActions", "normalizeActions", "actionQueryText", "actionMode", "autocompleteText"
]);

test("default actions match the contract table and dangerous gating", () => {
    const list = A.defaultActions("/repo/isleap");
    assert.deepEqual(Array.from(list).map(a => a.id), [
        "default:calc", "default:scheme", "default:wallpaper", "default:variant",
        "default:random", "default:light", "default:dark", "default:shutdown",
        "default:reboot", "default:logout", "default:lock", "default:sleep",
        "default:settings", "isleap:controlcenter", "isleap:files", "isleap:reload-hyprland"
    ]);
    const byId = Object.fromEntries(list.map(a => [a.id, a]));
    assert.deepEqual(Array.from(byId["default:random"].command), ["/repo/isleap", "wallpaper", "-r"]);
    assert.deepEqual(Array.from(byId["default:lock"].command), ["/repo/isleap", "lock"]);
    assert.deepEqual(Array.from(byId["default:settings"].command), ["/repo/isleap", "shell", "settings", "open"]);
    assert.equal(byId["default:shutdown"].dangerous, true);
    assert.equal(byId["default:lock"].dangerous, false);
    assert.equal(A.normalizeActions([], false, "/repo/isleap").some(a => a.dangerous), false);
    assert.equal(A.normalizeActions([], true, "/repo/isleap").some(a => a.id === "default:shutdown"), true);
});

test("config actions replace defaults, normalize fields and gate danger", () => {
    const cfg = [
        { name: "Safe", command: ["echo", "hi"], icon: "terminal", description: "Says hi" },
        { name: "Bad", command: ["rm", "-rf"], dangerous: true },
        { name: "Disabled", enabled: false, command: ["true"] },
        { command: [] }
    ];
    const enabled = A.normalizeActions(cfg, false, "");
    assert.deepEqual(Array.from(enabled).map(a => [a.id, a.name, a.icon]), [
        ["custom:0", "Safe", "terminal"],
        ["custom:3", "Unnamed", "help_outline"]
    ]);
    assert.deepEqual(Array.from(enabled[0].command), ["echo", "hi"]);
    assert.equal(enabled[0].dangerous, false);
    assert.equal(A.normalizeActions(cfg, true, "").length, 3);
});

test("action query text and command modes", () => {
    assert.equal(A.actionQueryText({ name: "Lock", description: "Lock session", command: ["isleap", "lock"] }), "Lock Lock session isleap lock");
    assert.deepEqual(A.actionMode(["autocomplete", "calc"]), { type: "autocomplete", sub: "calc" });
    assert.deepEqual(A.actionMode(["autocomplete", "bogus"]), { type: "none" });
    assert.deepEqual(A.actionMode(["setMode", "dark"]), { type: "setMode", mode: "dark" });
    assert.deepEqual(A.actionMode(["setMode", "purple"]), { type: "none" });
    assert.deepEqual(A.actionMode(["poweroff"]), { type: "exec" });
    assert.deepEqual(A.actionMode([]), { type: "none" });
    assert.equal(A.autocompleteText(">", "calc"), ">calc ");
    assert.equal(A.autocompleteText("!", "wallpaper"), "!wallpaper ");
    assert.equal(A.autocompleteText(">", "bogus"), "");
});
```

- [ ] **Step 2: Run failing test**

Run: `node --test tests/js/launcher-actions.test.mjs`
Expected: FAIL (missing module).

- [ ] **Step 3: Implement `LauncherActions.js`**

Build the 16-entry default table exactly as the spec (ids, names, icons, descriptions, commands, dangerous only on shutdown/reboot/logout). `normalizeActions`: if `Array.isArray(configActions) && configActions.length > 0` map custom entries keeping original index in id, default fields (`enabled` true, `dangerous` false, `name` "Unnamed", `icon` "help_outline", `description` "", `command` array), filter enabled and dangerous; else use `defaultActions(runner)` and filter dangerous. `actionQueryText` joins non-empty name/description/command args with spaces. `actionMode` validates autocomplete subs `calc/scheme/variant/wallpaper`, setMode `light/dark`.

- [ ] **Step 4: Verify and commit**

Run: `node --test tests/js/launcher-actions.test.mjs`
Expected: PASS.

```bash
git add quickshell/services/LauncherActions.js tests/js/launcher-actions.test.mjs
git commit -m "Add launcher actions table helper"
```

---

### Task 3: Clipboard, scheme and qalc parse helpers

**Files:**
- Create: `quickshell/services/ClipboardParse.js`
- Create: `quickshell/services/SchemeParse.js`
- Create: `quickshell/services/QalcParse.js`
- Create: `tests/js/launcher-parse.test.mjs`

**Interfaces:**
- Produces:
  - `ClipboardParse.parseList(text) -> [{id, preview, line}]`
  - `ClipboardParse.copyCommand(entry) -> string[]`
  - `ClipboardParse.deleteCommand(entry) -> string[]`
  - `ClipboardParse.filterEntries(entries, query) -> array`
  - `SchemeParse.parseList(text) -> [{name, flavour, colours}]`
  - `SchemeParse.parseCurrent(text) -> {name, flavour, variant}`
  - `SchemeParse.variantsList() -> [{variant, icon, name, description}]`
  - `QalcParse.qalcCommand(expression) -> string[]`
  - `QalcParse.parseOutput(stdout, stderr, exitCode) -> {result, raw, error}`

- [ ] **Step 1: Write failing test** `tests/js/launcher-parse.test.mjs`:

```js
import test from "node:test";
import assert from "node:assert";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { loadQmlLibrary } from "../lib/qml-library.mjs";

const dir = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../../quickshell/services");
const C = loadQmlLibrary(path.join(dir, "ClipboardParse.js"), ["parseList", "copyCommand", "deleteCommand", "filterEntries"]);
const S = loadQmlLibrary(path.join(dir, "SchemeParse.js"), ["parseList", "parseCurrent", "variantsList"]);
const Q = loadQmlLibrary(path.join(dir, "QalcParse.js"), ["qalcCommand", "parseOutput"]);

test("clipboard list parsing, commands and filtering", () => {
    const entries = C.parseList("12\tfirst line\n34\tsecond\\twith tab\nbad\n  \n56\t quoted 'text' \n");
    assert.deepEqual(Array.from(entries), [
        { id: "12", preview: "first line", line: "12\tfirst line" },
        { id: "34", preview: "second\\twith tab", line: "34\tsecond\\twith tab" },
        { id: "56", preview: " quoted 'text' ", line: "56\t quoted 'text' " }
    ]);
    assert.deepEqual(C.copyCommand(entries[0]), ["sh", "-c", "cliphist decode 12 | wl-copy"]);
    assert.deepEqual(C.copyCommand({ id: "1; rm -rf /" }), ["sh", "-c", ""]);
    const del = C.deleteCommand(entries[2]);
    assert.equal(del[0], "sh");
    assert.ok(del[2].includes("| cliphist delete"));
    assert.ok(del[2].includes("quoted"));
    assert.deepEqual(C.filterEntries(entries, "FIRST").map(e => e.id), ["12"]);
    assert.equal(C.filterEntries(entries, "").length, 3);
});

test("scheme list/current parsing and variants list", () => {
    const json = JSON.stringify({
        nord: { default: { surface: "123456", primary: "abcdef" } },
        catppuccin: { mocha: { surface: "111111", primary: "222222" }, latte: { surface: "eeeeee", primary: "333333" } }
    });
    const list = S.parseList(json);
    assert.deepEqual(Array.from(list).map(e => `${e.name}:${e.flavour}`), ["catppuccin:latte", "catppuccin:mocha", "nord:default"]);
    assert.equal(list[0].colours.surface, "eeeeee");
    assert.deepEqual(S.parseList("not json"), []);
    assert.deepEqual(S.parseCurrent("catppuccin\nmocha\nvibrant\n"), { name: "catppuccin", flavour: "mocha", variant: "vibrant" });
    assert.deepEqual(S.parseCurrent("), { name: "", flavour: "", variant: "" });
    const variants = S.variantsList();
    assert.equal(variants.length, 9);
    assert.deepEqual(Array.from(variants).map(v => v.variant), [
        "vibrant", "tonalspot", "expressive", "fidelity", "content",
        "fruitsalad", "rainbow", "neutral", "monochrome"
    ]);
    assert.ok(variants[0].name.length > 0 && variants[0].icon.length > 0 && variants[0].description.length > 0);
});

test("qalc command and output parsing", () => {
    assert.deepEqual(Q.qalcCommand("2 + 2"), ["qalc", "-t", "-set", "unicode off", "2 + 2"]);
    assert.deepEqual(Q.parseOutput("4\n", "", 0), { result: "4", raw: "4", error: false });
    assert.deepEqual(Q.parseOutput("\u001b[32m4\u001b[0m\n", "", 0), { result: "4", raw: "4", error: false });
    assert.equal(Q.parseOutput("1 / 0\n", "", 0).result, "1 / 0");
    assert.equal(Q.parseOutput("", "error: unknown expression\n", 1).error, true);
    assert.equal(Q.parseOutput("warning: something odd\n7\n", "", 0).error, true);
    assert.equal(Q.parseOutput("", "", 1).error, true);
});
```

- [ ] **Step 2: Run failing test**

Run: `node --test tests/js/launcher-parse.test.mjs`
Expected: FAIL (missing modules).

- [ ] **Step 3: Implement the three helpers**

- `ClipboardParse`: split lines on `\r?\n`; require `/^\d+\t/` for valid ids; preview after first tab; `line` trimmed of trailing `\r`; `shellQuote` local single-quote escaping; `copyCommand` validates `entry.id` `/^\d+$/` else returns `["sh","-c",""]`; `deleteCommand` uses `printf '%s' <quoted line> | cliphist delete` in `["sh","-c", ...]`; `filterEntries` case-insensitive substring on preview (empty query returns copy of all).
- `SchemeParse.parseList`: parse JSON, if not object or Array → []; iterate `data[name][flavour]` objects; entries sorted by `(name + flavour).localeCompare`; preserve colours object; ignore non-object flavours. `parseCurrent`: lines trimmed filtered? Use `String(text??"").split(/\r?\n/).map(l=>l.trim())`; first 3 entries or empty strings (keep empty lines? tests only valid and "" -> lines [""] → empty). Better take first three lines including empty; for `""` split gives [""] -> {name:"", flavour:"", variant:""}. `variantsList` returns 9 entries with icons/names/descriptions matching Caelestia (from spec/design).
- `QalcParse`: `qalcCommand` array; `parseOutput`: strip ANSI `/\u001b\[[0-9;]*m/g` from stdout/stderr; raw = cleaned stdout trim; result = raw (take? keep full trimmed); error if exitCode !==0 or `/^\s*(error|warning)\b/i` or `\b(error|warning):/i` on combined text; exact tests.

- [ ] **Step 4: Verify and commit**

Run: `node --test tests/js/launcher-parse.test.mjs`
Expected: PASS.

```bash
git add quickshell/services/ClipboardParse.js quickshell/services/SchemeParse.js quickshell/services/QalcParse.js tests/js/launcher-parse.test.mjs
git commit -m "Add clipboard, scheme and qalc parse helpers"
```

---

### Task 4: Split current launcher into focused components (no behaviour change)

**Files:**
- Create: `quickshell/modules/drawers/launcher/LauncherResults.qml`
- Create: `quickshell/modules/drawers/launcher/LauncherChips.qml`
- Create: `quickshell/modules/drawers/launcher/LauncherSearchField.qml`
- Create: `tests/js/launcher-components.test.mjs`
- Modify: `quickshell/modules/drawers/Launcher.qml`

**Interfaces:**
- Produces:
  - `LauncherResults` props: `var results`, `int selectedIndex`, `int maxVisibleRows`, `real rowHeight`, `bool active`; signals `indexHovered(int index)`, `activated(int index)`; methods `ensureSelected()`; renders current generic result row kinds `app|action|calc|emoji`.
  - `LauncherChips` props: `var categories`, `string selected`, `bool wallpaperMode`; signal `selected(string name)`.
  - `LauncherSearchField` props: `alias text`, `string placeholder`, `bool wallpaperMode`; signals `accepted`, `escapePressed`, `move(int dx, int dy)`, `tabPressed(bool shift)`; method `focusInput()`; renders existing search pill.
  - `Launcher.qml` keeps existing props/behaviour and `implicitWidth/implicitHeight`, `wallpaperGrid`, `search`, `reset`, `activateCurrent`, etc., now composing the components.

- [ ] **Step 1: Write failing static test** `tests/js/launcher-components.test.mjs`:

```js
import test from "node:test";
import assert from "node:assert";
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../..");
const read = rel => fs.readFileSync(path.join(root, rel), "utf8");

test("launcher is split into focused components", () => {
    const main = read("quickshell/modules/drawers/Launcher.qml");
    const results = read("quickshell/modules/drawers/launcher/LauncherResults.qml");
    const chips = read("quickshell/modules/drawers/launcher/LauncherChips.qml");
    const search = read("quickshell/modules/drawers/launcher/LauncherSearchField.qml");
    assert.match(main, /LauncherResults\s*\{/);
    assert.match(main, /LauncherChips\s*\{/);
    assert.match(main, /LauncherSearchField\s*\{/);
    assert.match(results, /ListView\s*\{/);
    assert.match(results, /signal indexHovered/);
    assert.match(results, /signal activated/);
    assert.match(chips, /signal selected/);
    assert.match(search, /TextInput\s*\{/);
    assert.match(search, /function focusInput/);
    for (const file of ["quickshell/modules/drawers/Launcher.qml", "quickshell/modules/drawers/launcher/LauncherResults.qml", "quickshell/modules/drawers/launcher/LauncherChips.qml", "quickshell/modules/drawers/launcher/LauncherSearchField.qml"]) {
        const lines = read(file).trimEnd().split("\n").length;
        assert.ok(lines <= 300, `${file}: ${lines} lines`);
    }
});
```

- [ ] **Step 2: Run failing test**

Run: `node --test tests/js/launcher-components.test.mjs`
Expected: FAIL (missing component files).

- [ ] **Step 3: Split `Launcher.qml`**

Move the existing result ListView + generic delegate + ScrollBar/empty text into `LauncherResults.qml` (keep exact row visuals, hover/click signals `indexHovered`/`activated`, selection position via `ensureSelected()`, ListView animations). Move chips Row/Repeater into `LauncherChips.qml`. Move search `StyledRect` + `TextInput` + key handlers/placeholder into `LauncherSearchField.qml` with the signal interface above (`Keys.onUpPressed` etc call parent `move` signals; parent maps `move(0,-1)` etc). Keep `Launcher.qml` orchestrator: `root.searchText` property bound/aliased to searchField text (use `Connections` on `textChanged` or `property string searchText` updated from signal `textEdited`? Define `LauncherSearchField` signal `textEdited`? Alias with `property alias text`; parent can read `searchField.text` for bindings? For reactive `root.results` binding, add `property string searchText: ""` in Launcher updated via `Connections { target: searchField; function onTextChanged() { root.searchText = searchField.text; } }` or simply bind `searchText: searchField.text`; use binding; setters use `searchField.setText(...)` method or `searchField.clear()`/`setText(value)` functions. Add methods `setText(string)`, `clear()` to SearchField; `focusInput()`). Ensure shell smoke and launcher IPC work unchanged. Keep `WallpaperGrid` import path relative (`"WallpaperGrid"` or `import "."`).

- [ ] **Step 4: Verify**

Run: `node --test tests/js/launcher-components.test.mjs tests/js/file-size.test.mjs && tests/qml-smoke.sh`
Expected: PASS, smoke clean.

- [ ] **Step 5: Commit**

```bash
git add quickshell/modules/drawers/Launcher.qml quickshell/modules/drawers/launcher tests/js/launcher-components.test.mjs
git commit -m "Split launcher into focused components"
```

---

### Task 5: `LauncherState`, app search/launch parity and query grammar wiring

**Files:**
- Create: `quickshell/services/LauncherState.qml`
- Modify: `quickshell/services/Apps.qml`
- Modify: `quickshell/modules/drawers/Launcher.qml`
- Modify: `quickshell/modules/drawers/launcher/LauncherResults.qml` (favourite star in app rows)
- Modify: `tests/js/file-size.test.mjs` (add `LauncherState.qml`, `LauncherSearch.js`, etc.)

**Interfaces:**
- Consumes: `LauncherSearch.js` (Task 1), existing `DesktopEntries`, `Config`.
- Produces:
  - `LauncherState.frequencies: var`, `frequencyOf(appId) -> int`, `increment(appId: string)`, path `~/.local/state/isleap-shell/launcher.json`.
  - `Apps.search(query, field, terminalOnly, limit) -> array` (result rows include `kind:"app"`, app fields, `favourite: bool`, `iconImage`, etc., using hidden/favourite/regex/frequency/fuzzy rules).
  - `Apps.activate(result) -> bool` (frequency increment, runInTerminal using `Config.general.apps.terminal`, workingDirectory; close handled by Launcher).
  - Keep `Apps.activate`, `Apps.resultsFor`, `Apps.prefixInfo` working for legacy/other modes until replaced in later tasks (delegate to helpers; keep `applications` property).
  - `Launcher.qml` uses `LauncherSearch.parseQuery(searchField.text, Config)` for modes `auto/apps/actions/calc/emoji/wallpaper`; in Task 5 app mode uses `Apps.search`, legacy calc/emoji continue via existing facade functions; actions continue existing until Task 6; wallpaper routes as before.

- [ ] **Step 1: Extend test / add static test** in `tests/js/launcher-components.test.mjs` or new `tests/js/launcher-apps.test.mjs`:

```js
test("launcher state persists frequencies and apps use search rules", () => {
    const state = read("quickshell/services/LauncherState.qml");
    const apps = read("quickshell/services/Apps.qml");
    const launcher = read("quickshell/modules/drawers/Launcher.qml");
    assert.match(state, /launcher\.json/);
    assert.match(state, /parseFrequencies/);
    assert.match(state, /formatFrequencies/);
    assert.match(state, /increment\(/);
    assert.match(apps, /hiddenApps/);
    assert.match(apps, /favouriteApps/);
    assert.match(apps, /matchesRegexList/);
    assert.match(apps, /scoreFields/);
    assert.match(apps, /LauncherState/);
    assert.match(apps, /runInTerminal/);
    assert.match(apps, /terminalCommand/);
    assert.match(launcher, /parseQuery/);
    assert.match(launcher, /Apps\.search/);
});
```

Run expected FAIL.

- [ ] **Step 2: Implement `LauncherState.qml`**

Singleton `pragma Singleton`; `FileView` path `Quickshell.env("HOME") + "/.local/state/isleap-shell/launcher.json"` watchChanges true, blockLoading false; `property var frequencies: ({})`; onLoaded parse via `LauncherSearch.parseFrequencies(text())`; onLoadFailed FileNotFound → empty; `function frequencyOf(id)` returns Number(frequencies[id])||0; `function increment(id)` create copy with +1, assign frequencies, `writeAdapter`/`fileView.setText(formatFrequencies(next))` (use FileView setText or adapter; follow existing FileView write patterns; ensure parent dir exists? FileView creates? If path dir missing use Process `mkdir -p` once or `FileView` likely creates file; verify; can add `Process` or use `Quickshell.execDetached(["mkdir","-p", dir])` guarded. Simpler create `Process` `mkdir -p` once on Completed; then FileView write. Design tests don't run shell with state dir existing; ensure clean startup no warnings: check path dir exists? `FileView` on load missing silently (printErrors false); writing may fail if dir missing; create dir with `Process ["mkdir","-p", dir]` and write on completed if dirty; or use `FileView` with `onFileChanged` and `writeAdapter`. Need robust; plan can leave exact FileView/writer approach to implementer following `Config.qml`.)

- [ ] **Step 3: Refactor `Apps.qml`**

Preserve file ≤300 lines: extract emoji list/calc wrapper/legacy actions? Task 6/7 will remove legacy parts; for Task 5, either move legacy actions/emoji/calc to temporary helpers or keep Apps under 300 by moving `emojis` array to separate `EmojiData.js`? Better: create `quickshell/services/LauncherEmoji.js` with `emojis` and `searchEmojis(query, fuzzy)` using LauncherSearch? But Task 5 scope only apps; old Launcher still calls `Apps.resultsFor` for actions/calc/emoji/wallpaper; preserving them inside Apps may exceed 300; current Apps 364 lines already not file-size tested. `AGENTS` ~300; plan should split now: move legacy action/emoji/calc/wallpaper helpers into separate `LegacyLauncher.js`? Complexity. Alternative split Apps into `Apps.qml` (apps only ≤180) and `LauncherLegacy.qml` service containing old emoji/actions/calc/wallpaper results used until tasks 6-10 remove; Launcher orchestrator calls new providers as they land. But spec layout doesn't mention; acceptable implementation detail. Plan: create `quickshell/services/LegacyLauncher.qml` holding old `actions`/`emojis`/`actionResults`/`calcResults`/`emojiResults`/`wallpaperResults` from Apps; Apps keeps app search only + methods; Launcher uses `LegacyLauncher` for still-legacy modes (actions/calc/emoji/wallpaper via chip). Remove LegacyLauncher at Task 10 final. Update test file-size maybe later. Or plan simpler: allow Apps to remain slightly over 300? AGENTS says ~≤300; current 364 already ignored; user rule "files under about 300". We should split; plan includes `LegacyLauncher.qml` temporary? Might add unnecessary tasks. Could defer cleanup to Task 6/7/10 which remove old parts; during Task 5 Apps can keep old functions but we'll split emoji array into `LauncherEmoji.js` to trim. Let's specify: move `emojis` data + emojiResults into new `quickshell/services/LauncherEmoji.js` (pure-ish helper with fuzzy using LauncherSearch? no `.import`; function `searchEmojis(emojis, query, limit, scorer)`? simpler `EmojiData.js` exports `emojis`; Apps keeps emojiResults using scoreText (QML import LauncherSearch as Search works at runtime; `.pragma library` JS cannot import another JS? QML JS files can `.import` but pure JS helper no need; keep `EmojiData.js` with `emojis()` function returning array? Tests none). Trim comments etc. Task 6 removes actionResults from Apps to LegacyLauncher (actions service); Task 7 removes calcResults; Task 9? emoji stays extension; Task 10 removes wallpaperResults. By end Apps ≤300. For intermediate, keep functions; plan says move data to `quickshell/services/LauncherEmoji.js` in Task 5 if needed.

Implement app search:
```
function allEntries(): var {
 const raw = DesktopEntries.applications.values;
 const hidden = Config.launcher.hiddenApps ?? [];
 const fav = Config.launcher.favouriteApps ?? [];
 const result = [];
 for (const entry of raw) {
  if (Search.matchesRegexList(entry.id, hidden)) continue;
  result.push({ entry: entry, id: entry.id, name: entry.name || entry.id, favourite: Search.matchesRegexList(entry.id, fav), frequency: LauncherState.frequencyOf(entry.id) });
 }
 result.sort(Search.compareApps);
 return result;
}
function search(query, field, terminalOnly, limit): var {
 // selector/weights based on field; terminalOnly filter entry.runInTerminal
 // scoreFields; sort score desc then compareApps; map to result objects
}
```
Result object shape:
`kind:"app", id:"app:"+entry.id, appId:entry.id, name, description: entry.comment || entry.genericName || entry.id, icon:"apps", iconImage: Quickshell.iconPath(entry.icon, true), emoji:"", copyText:"", payload:null, favourite: bool`.
`activate` app:
```
const entry = DesktopEntries.byId(result.appId); if (!entry) return false;
LauncherState.increment(entry.id);
const command = Array.from(entry.command ?? []); // entry.command is list? DesktopEntry command property QStringList likely; check `Array.from(entry.command ?? [])`
if (entry.runInTerminal && command.length > 0) {
 const terminal = Config.general.apps.terminal ?? ["foot"];
 const cmd = Search.terminalCommand(command, terminal);
 const wd = entry.workingDirectory || "";
 if (wd) Quickshell.execDetached({ command: cmd, workingDirectory: wd });
 else Quickshell.execDetached(cmd);
} else entry.execute();
return true;
```
Need verify `entry.command` is list of strings incl `%u` args? Caelestia AppDb passes `entry.command`; maybe Quickshell resolves field codes in `execute()` but raw `command` may contain `%U`; Caelestia uses `entry.command` with wrapper; match that. `sandbox` properties? no.
Launcher wiring Task 5:
- `Launcher.qml` compute `parsedQuery: Search.parseQuery(searchField.text, Config)`; expose `contentQuery` etc.
- Mode resolution function: explicit parse mode else chip category; results for apps uses `Apps.search(parsedQuery.query, parsedQuery.field, parsedQuery.terminalOnly, 1000)`; legacy calc/emoji use old facade `LegacyLauncher`/Apps old functions with `parsedQuery.query`; actions old until Task 6.
- `wallpaperMode` true for `parsedQuery.mode === "wallpaper"` or category Wallpapers with mode auto; `wallpaperQuery` parsedQuery.query or search text.
- Search text updates reset selection; chip selection clears prefixes per design when in mode? Implement `setCategory`: if current query has explicit mode/prefix conflicting → clear search text; category set; selection 0; focus.
- Row app favourite star: add a `MaterialIcon { visible: !!row.modelData.favourite; icon:"favorite"; color: Colors.primary; anchors.right... }` to delegate; show it even for app rows; make sure Enter hint doesn't overlap (shift hint? place star before Enter pill, e.g. right margin 84 or handle later Task 11 UI polish).
- Check old `Apps.resultsFor` still used by Launcher? Replace with new; keep method for compatibility tests? okay.

- [ ] **Step 4: Verify**

Run: `node --test tests/js && tests/qml-smoke.sh`
Expected: PASS clean. Check launcher opens via IPC (`tests/run-shell` quickly) and types not testable; smoke.

- [ ] **Step 5: Commit**

```bash
git add quickshell/services/LauncherState.qml quickshell/services/Apps.qml quickshell/services/LauncherEmoji.js quickshell/modules/drawers/Launcher.qml quickshell/modules/drawers/launcher/LauncherResults.qml tests/js/launcher-components.test.mjs tests/js/file-size.test.mjs
git commit -m "Add launcher state and parity app search"
```

---

### Task 6: Actions service and action UX

**Files:**
- Create: `quickshell/services/LauncherActions.qml`
- Modify: `quickshell/services/Apps.qml` (remove old action list if still there)
- Modify: `quickshell/modules/drawers/Launcher.qml`
- Modify: `quickshell/modules/drawers/launcher/LauncherResults.qml` (richer action row: description/icon circle)
- Create/extend `tests/js/launcher-components.test.mjs` static assertions

**Interfaces:**
- Consumes: `LauncherActions.js`, `LauncherSearch.js`, `Cli.runner`, `SessionManager`, `DarkMode`, `Quickshell`, `Config`.
- Produces:
  - `LauncherActions.actions: array` normalized active list (id/name/icon/description/command/dangerous/enabled), recomputes when Config actions/dangerous changes.
  - `LauncherActions.search(query, fuzzy, limit) -> array` action result rows `{kind:"action", id, name, description, icon, payload: action, ...}`.
  - `LauncherActions.execute(action) -> bool` (autocomplete updates search via Launcher or emits signal `autocompleteRequested(string text)`; setMode closes & DarkMode; exec closes & SessionManager.exec fallback; returns/handles closing through Launcher).
  - Launcher orchestrator wires `>actions` mode to `LauncherActions.search` and row activation to execute with access to search field (`autocompleteRequested` sets search text + focus; `actionExecuted` closes launcher after exec/setMode).

- [ ] **Step 1: Write failing static test additions** (in `tests/js/launcher-components.test.mjs`):

```js
test("launcher actions service and wiring", () => {
    const actions = read("quickshell/services/LauncherActions.qml");
    const launcher = read("quickshell/modules/drawers/Launcher.qml");
    assert.match(actions, /LauncherActions\.js|LauncherActions.js/);
    assert.match(actions, /SessionManager\.exec/);
    assert.match(actions, /DarkMode\.setDark/);
    assert.match(actions, /autocompleteRequested/);
    assert.match(actions, /enableDangerousActions/);
    assert.match(launcher, /LauncherActions/);
    assert.match(launcher, /autocompleteRequested/);
});
```
Run expected FAIL.

- [ ] **Step 2: Implement `LauncherActions.qml`**

Singleton wrapping pure helper: `readonly property var actions: Actions.normalizeActions(Config.launcher.actions ?? [], Config.launcher.enableDangerousActions, Cli.runner)` (binding reacts to Config list/dangerous changes via aliases); `search(query)` uses `Search.scoreFields([{text: Actions.actionQueryText(action), weight: 1}], query, Config.launcher.useFuzzy.actions)`; filter score >=0; sort score desc/name; return result rows with `kind:"action"`, `id: action.id`, `name`, `description`, `icon: action.icon`, `payload: action`. Signals `autocompleteRequested(string text)`, `closeRequested()`. `execute(action)`:
```
const mode = Actions.actionMode(action.command);
if (mode.type === "autocomplete") { const text = Actions.autocompleteText(Search.actionPrefix(Config), mode.sub); if (text) root.autocompleteRequested(text); return true; }
if (mode.type === "setMode") { root.closeRequested(); DarkMode.setDark(mode.mode === "dark"); return true; }
if (mode.type === "exec") { root.closeRequested(); if (!SessionManager.exec(action.command)) Quickshell.execDetached(Array.from(action.command)); return true; }
return false;
```
Keep action result row icon circle + name/description; Launcher handles entering autocomplete (sets search text, focus, selection 0).

- [ ] **Step 3: Wire in Launcher**

Mode resolution: `parsedQuery.mode === "actions"` or chip "Actions" (no prefix) → action results (`LauncherActions.search(parsedQuery.mode==="actions" ? parsedQuery.query : searchField.text, Config.launcher.useFuzzy.actions, 1000)`), row activation calls `LauncherActions.execute(result.payload)`; connect `autocompleteRequested` → `searchField.setText(text); searchField.focusInput(); selectedIndex=0;` and `closeRequested` → `Drawers.close()`.
Actions chip mode uses plain text query; prefix `>` query parse handles rest.
Ensure legacy `Apps.resultsFor` actions no longer used; remove old action arrays from Apps if present.

- [ ] **Step 4: Verify**

Run: `node --test tests/js && tests/qml-smoke.sh`
Expected PASS clean.

- [ ] **Step 5: Commit**

```bash
git add quickshell/services/LauncherActions.qml quickshell/services/Apps.qml quickshell/modules/drawers/Launcher.qml quickshell/modules/drawers/launcher/LauncherResults.qml tests/js/launcher-components.test.mjs
git commit -m "Add launcher actions service and wiring"
```

---

### Task 7: Qalculate service and calculator UI

**Files:**
- Create: `quickshell/services/Qalculate.qml`
- Create: `quickshell/modules/drawers/launcher/LauncherCalcRow.qml` (or in LauncherRows)
- Modify: `quickshell/modules/drawers/Launcher.qml`, `LauncherResults.qml`
- Modify: `quickshell/services/Apps.qml` (remove legacy calcResults when replaced; keep `Calc.qml` fallback)
- Modify `tests/js/launcher-components.test.mjs`

**Interfaces:**
- Consumes: `QalcParse.js`, `Calc` fallback, `ClipboardParse`/`LauncherSearch.shellQuote`, `Cli.runner`, `Config.general.apps.terminal`.
- Produces:
  - `Qalculate.available: bool` (probe qalc), `Qalculate.expression: string`, `Qalculate.result: string`, `Qalculate.rawResult: string`, `Qalculate.error: bool`, `Qalculate.pending: bool`; `evaluate(expression: string)`; signals maybe `updated`.
  - Launcher calc row shows result/error/placeholder/open-in-calc button; row click copies raw result to clipboard (`Quickshell.clipboardText`) and closes; open-in-calc launches terminal qalc and closes.
  - `LAUNCHER` calc mode triggered by `>calc ` (`parsedQuery.mode === "calc"`) or legacy `=` prefix; also actions autocomplete target `>calc `.

- [ ] **Step 1: Write failing static test additions**:

```js
test("calculator service and row behaviour", () => {
    const calc = read("quickshell/services/Qalculate.qml");
    const launcher = read("quickshell/modules/drawers/Launcher.qml");
    const results = read("quickshell/modules/drawers/launcher/LauncherResults.qml");
    assert.match(calc, /QalcParse\.qalcCommand|qalcCommand/);
    assert.match(calc, /requestId|_requestId/);
    assert.match(calc, /Calc\.evaluate/);
    assert.match(calc, /pending/);
    assert.match(launcher, /Qalculate\.evaluate/);
    assert.match(results, /Open in calculator/);
    assert.match(results, /clipboardText/);
});
```
Run expected FAIL.

- [ ] **Step 2: Implement `Qalculate.qml`**

Probe via `CommandProcess`/Process `sh -c "command -v qalc >/dev/null 2>&1 && printf 'qalc\\n'"` (no warnings if missing). `evaluate(expression)`: trim; increment `_requestId`; if empty set result/raw/error/pending fresh and return; if `!available` use `Calc.evaluate/format` synchronously (error when null/empty expression); else debounce Timer 150 ms then start Process with `QalcParse.qalcCommand(trimmed)`, kill previous if running, tag request id; `onExited`/stdout finish parse via `QalcParse.parseOutput(stdout, stderr, exitCode)`, only apply if request id matches latest expression/request; set `rawResult`, `result`, `error`, `pending=false`. Use `CommandProcess`? It collects stdout/stderr and has `completed`; cancel previous via `running=false`/kill? Process has `kill()` method? Check qmltypes Process methods include kill? earlier method `signal`; maybe `Process.running=false` terminates; check Process qmltypes for `kill`; use `Process` standard Quickshell has `.running=false` stops? Existing services just toggle running; use two processes? Simpler use `Process` with stdout/stderr collectors and ignore stale via request key; if expression changes while running, set pending true and when finishes compare `root._pendingExpression === trimmed` else trigger evaluate latest; don't need kill. Design: keep `_queued` latest; on completed if queued differs, start next; ignore stale output. Ensure no log spam. `available` initial false until probe; fallback Calc parser while false; after probe true reevaluate current expression if nonempty.

- [ ] **Step 3: Calc row UI and wiring**

`LauncherResults` supports `kind:"calc"` row with function icon, text:
- empty query: `"Type an expression to calculate"` (on_surface_variant)
- pending with no prior result: `"Calculating..."`
- error: error text from `Qalculate.result`/stderr, color `Colors.error`
- result: `Qalculate.result`; color on_surface; elide left.
Trailing tertiary pill "Open in calculator" with icon `open_in_new` (expands label on hover via width/opacity or always show compact? design says hover expands; implement simple always visible pill or hover expand using DashState hovered; test static only checks text). Clicking row copies raw result via `Quickshell.clipboardText = rawResult` and closes launcher; open-in-calc runs `Quickshell.execDetached([...terminal, "-e", "fish", "-C", "exec qalc -i " + quote(expression)])` (quote via local function single-quote escape), closes launcher.
Launcher mode: when parsed mode calc (from `>calc ` or `=` prefix): result row built from Qalculate state; call `Qalculate.evaluate(parsedQuery.query)` when query changes (Timer/Connections); ensure not calling evaluate before query stable? Qalculate debounces. `results` array contains one calc row when mode calc (even empty expression to show prompt). Activation of calc row copies raw and closes. Update `Apps.resultsFor` legacy calc path or Launcher uses Qalculate only; remove old calcResults from Apps if no refs (keep `Calc.qml`).

- [ ] **Step 4: Verify**

Run: `node --test tests/js && tests/qml-smoke.sh`
Expected PASS clean.

- [ ] **Step 5: Commit**

```bash
git add quickshell/services/Qalculate.qml quickshell/services/Apps.qml quickshell/modules/drawers/Launcher.qml quickshell/modules/drawers/launcher tests/js/launcher-components.test.mjs
git commit -m "Add qalc calculator service and launcher calc row"
```

---

### Task 8: `Schemes.qml` and scheme/variant picker rows

**Files:**
- Create: `quickshell/services/Schemes.qml`
- Create: `quickshell/modules/drawers/launcher/LauncherSchemeRow.qml`? (or row rendering in results)
- Modify: `quickshell/modules/drawers/Launcher.qml`, `LauncherResults.qml`
- Modify `tests/js/launcher-components.test.mjs`

**Interfaces:**
- Consumes: `SchemeParse.js`, `LauncherSearch.js`, `Cli.runner`, `Config.launcher.useFuzzy.schemes/variants`, `Config.appearance` maybe.
- Produces:
  - `Schemes.schemes: array` (`{name, flavour, colours}`), `Schemes.currentName/currentFlavour/currentVariant`, `Schemes.error: string`, `Schemes.loading: bool`; `refresh()` runs list/current via `CommandProcess`/Process; `searchSchemes(query, fuzzy, limit) -> rows` (`kind:"scheme"`, id `scheme:<name>:<flavour>`, name/flavour/colours, description=name, `icon` swatch handled by row kind); `searchVariants(query, fuzzy, limit) -> rows` (`kind:"variant"`, id `variant:<variant>`, name, description, icon, variant); `applyScheme(row)` and `applyVariant(row)` close request + exec `[Cli.runner,"scheme","set","-n",name,"-f",flavour]` / `["-v",variant]`; signals `closeRequested`.
  - Launcher wires `>scheme ` / `>variant ` modes + chips? no chips for schemes; refresh on entering mode; rows show swatches/check; empty states; activation applies.

- [ ] **Step 1: Write failing static test additions**:

```js
test("scheme and variant pickers are wired", () => {
    const schemes = read("quickshell/services/Schemes.qml");
    const launcher = read("quickshell/modules/drawers/Launcher.qml");
    const results = read("quickshell/modules/drawers/launcher/LauncherResults.qml");
    assert.match(schemes, /SchemeParse\.parseList/);
    assert.match(schemes, /SchemeParse\.parseCurrent/);
    assert.match(schemes, /SchemeParse\.variantsList/);
    assert.match(schemes, /"scheme", "set"/);
    assert.match(schemes, /"variant"/);
    assert.match(launcher, /Schemes\.refresh/);
    assert.match(launcher, /Schemes\.searchSchemes/);
    assert.match(launcher, /Schemes\.searchVariants/);
    assert.match(results, /kind === "scheme"|case "scheme"/);
    assert.match(results, /currentCheck|check/);
});
```
Run expected FAIL.

- [ ] **Step 2: Implement `Schemes.qml`**

`QtObject`/Singleton (Singleton with Process/CommandProcess children). `refresh()` runs `[Cli.runner,"scheme","list"]` and `[Cli.runner,"scheme","get","-n","-f","-v"]` concurrently or sequentially; on completion set `loading=false`, parse with helpers (invalid/missing CLI → `error` set, preserve previous list empty, no warnings); refresh on config appearance changes (`Connections target: Config.appearance`? Config changes trigger FileView reload; connect to `Config.appearance`? JsonObject signals; simpler refresh when entering mode and on `Config.appearance.schemeName`/`schemeFlavour`/`schemeType` changes using `Connections { target: Config.appearance; ... }`? Connections to JsonObject works; use property change handlers or just refresh on entering mode + after apply). Search schemes using `Search.scoreFields([{text: name, weight:0.9},{text:flavour,weight:0.1}], query, fuzzy)`; variants use `Search.scoreText(variant.name, query, fuzzy)` (name only per Caelestia). Result rows include `current: bool`. `applyScheme`/`applyVariant` emit closeRequested (or Launcher closes) then `Quickshell.execDetached([Cli.runner,"scheme","set", ...])`. CLI failures only affect toast none; launcher already closes; okay.

- [ ] **Step 3: Scheme/variant rows and Launcher wiring**

Launcher parsed modes `scheme`/`variant`: call `Schemes.refresh()` when mode changes into them (only on entry, not every keystroke); results from `Schemes.searchSchemes(query, Config.launcher.useFuzzy.schemes, 1000)` / variants; activation calls apply. Row rendering in `LauncherResults`:
- scheme row: 44px circular/rounded swatch `Colors` from hex `#${row.modelData.colours.surface}` background with right half `#${primary}`; border 1px alpha outline; title `flavour`, subtitle `name`; trailing check icon if current (`colors.on_surface_variant`).
- variant row: Material icon (row.modelData.icon) in 44px circle, name title, description subtitle, check if current.
- Generic row delegate can switch on kind; ensure existing app/action/emoji rows unaffected. Row height 64.

- [ ] **Step 4: Verify & commit**

Run: `node --test tests/js && tests/qml-smoke.sh`
Expected PASS clean.

```bash
git add quickshell/services/Schemes.qml quickshell/modules/drawers/Launcher.qml quickshell/modules/drawers/launcher tests/js/launcher-components.test.mjs
git commit -m "Add scheme and variant pickers to launcher"
```

---

### Task 9: `Clipboard.qml` and clipboard chip results

**Files:**
- Create: `quickshell/services/Clipboard.qml`
- Modify: `quickshell/modules/drawers/Launcher.qml`, `LauncherResults.qml`
- Modify `tests/js/launcher-components.test.mjs`, `tests/js/file-size.test.mjs`

**Interfaces:**
- Consumes: `ClipboardParse.js`, `LauncherSearch.js`, `cliphist`, `wl-copy`, `Quickshell.clipboardText`.
- Produces:
  - `Clipboard.available: bool`, `Clipboard.entries: array` (`{id, preview, line}`), `Clipboard.loading: bool`, `Clipboard.error: string`; `refresh()` runs `cliphist list`; `search(query, limit) -> rows` (`kind:"clipboard"`, id `clipboard:<id>`, name preview normalized single line, description "Clipboard", entry payload); `copy(entry)` executes `ClipboardParse.copyCommand` via `Quickshell.execDetached` then emits `closeRequested`; `remove(entry)` executes `ClipboardParse.deleteCommand`, then refresh; signal `closeRequested`.
  - Launcher Clipboard chip mode: on entering chip or launcher open, `Clipboard.refresh()`; results from `Clipboard.search(searchField.text)`; row click copies/closes; trailing delete button triggers `Clipboard.remove` without closing; unavailable message "Clipboard history unavailable"; no cliphist probe logs.

- [ ] **Step 1: Write failing static test additions**:

```js
test("clipboard service and chip wiring", () => {
    const clip = read("quickshell/services/Clipboard.qml");
    const launcher = read("quickshell/modules/drawers/Launcher.qml");
    const results = read("quickshell/modules/drawers/launcher/LauncherResults.qml");
    assert.match(clip, /ClipboardParse\.parseList/);
    assert.match(clip, /ClipboardParse\.copyCommand/);
    assert.match(clip, /ClipboardParse\.deleteCommand/);
    assert.match(clip, /cliphist/);
    assert.match(launcher, /Clipboard\.refresh/);
    assert.match(launcher, /Clipboard\.search/);
    assert.match(results, /kind === "clipboard"|case "clipboard"/);
    assert.match(results, /Clipboard\.remove/);
});
```
Run expected FAIL.

- [ ] **Step 2: Implement `Clipboard.qml`**

Probe `sh -c "command -v cliphist >/dev/null 2>&1 && command -v wl-copy >/dev/null 2>&1 && printf 'clipboard\\n'"`; if available, `refresh()` runs `["cliphist","list"]` collecting stdout via `CommandProcess`; parse with helper; `error` set when exit !=0; `search` uses `ClipboardParse.filterEntries` or `LauncherSearch.scoreText` (substring; use `Search.scoreText(normalizedPreview, query, false)` for consistency) and maps rows. `copy(entry)` emits closeRequested and `Quickshell.execDetached(ClipboardParse.copyCommand(entry))`; `remove(entry)` runs delete command via `CommandProcess`/Process `onCompleted` then refresh; if unavailable methods no-op. Preview normalization: replace tabs/newlines with spaces, trim; keep full preview for title elided.
Launcher wiring: chip "Clipboard" mode: when selected (or launcher active && category Clipboard && parsed mode auto) call `Clipboard.refresh()` (also on active change/open). In Launcher results, when category Clipboard and parse mode auto → `Clipboard.search(searchField.text, 1000)`; explicit prefixes still override; chip click clearing prefix rules active. On row activation copy & close; delete button in row calls Clipboard.remove(index) and Launcher updates selection. Also existing `:w` etc unaffected.
Add `Clipboard.qml` and `LauncherSearch.js` etc to file-size test list (if not already).

- [ ] **Step 3: Verify**

Run: `node --test tests/js && tests/qml-smoke.sh`
Expected PASS clean.

- [ ] **Step 4: Commit**

```bash
git add quickshell/services/Clipboard.qml quickshell/modules/drawers/Launcher.qml quickshell/modules/drawers/launcher tests/js/launcher-components.test.mjs tests/js/file-size.test.mjs
git commit -m "Add cliphist clipboard history to launcher"
```

---

### Task 10: Unified wallpaper mode and grid refinement

**Files:**
- Modify: `quickshell/modules/drawers/WallpaperGrid.qml`
- Modify: `quickshell/modules/drawers/Launcher.qml`
- Modify: `quickshell/modules/drawers/launcher/LauncherResults.qml` / `LauncherSearchField.qml` placeholders
- Modify `tests/js/launcher-components.test.mjs`

**Interfaces:**
- Consumes: `Wallpapers.images`, `Wallpapers.refresh`, `Wallpapers.apply`, `Wallpapers.applyRandom`, `Config.launcher.wallpapers.*`, `Config.launcher.useFuzzy.wallpapers`, `LauncherSearch.scoreText`.
- Produces:
  - `WallpaperGrid` `query` filtering uses `useFuzzy.wallpapers` toggle (substring vs fuzzy) via `LauncherSearch`-equivalent matching; `selectedIndex` initial when activated with empty query selects current wallpaper entry if present (else 0); method `selectPath(path)` or property; existing `move`, `activateSelected`, `reset`, palette preview unchanged.
  - Launcher wallpaper mode unified: `parseQuery` mode `wallpaper` (from `>wallpaper `, `:w`, `wall`) OR chip Wallpapers with `parsed.mode === "auto"`; passes `wallpaperQuery` to grid; `>wallpaper` requires trailing space (parseQuery handles); autocomplete Wallpaper action sets `>wallpaper ` and then mode switches to wallpaper grid with empty query; search field placeholder "Search wallpapers…"; chips still visible; width expands 1040; empty folder state shows folder path; applying closes launcher; selection remains.

- [ ] **Step 1: Write failing static test additions**:

```js
test("wallpaper modes converge on the grid", () => {
    const launcher = read("quickshell/modules/drawers/Launcher.qml");
    const grid = read("quickshell/modules/drawers/WallpaperGrid.qml");
    assert.match(launcher, /useFuzzy\.wallpapers/);
    assert.match(launcher, /"\>wallpaper "|wallpaper/);
    assert.match(launcher, /searchField\.text/);
    assert.match(grid, /useFuzzy|scoreText|fuzzy/);
    assert.match(grid, /currentWallpaper|currentPath|Wallpaper\.wallpaper|selectedIndex/);
});
```
Run expected FAIL.

- [ ] **Step 2: Update `WallpaperGrid.qml`**

`buildItems(source, query)`: use Config.launcher.useFuzzy.wallpapers; if fuzzy score names via a local matching helper or import `LauncherSearch.js`? WallpaperGrid is QML file in modules/drawers; can `import "../../services/LauncherSearch.js" as Search`? Path from modules/drawers to services: `../../services/LauncherSearch.js`; use `Search.scoreText(name, query, Config.launcher.useFuzzy.wallpapers)` filtered >=0 sorted score desc/name. Keep Random card first regardless query? Caelestia query wallpapers filters list and current index; keep Random card always first when query empty? Existing includes Random first even with query; keep existing behavior maybe; test static only. Initial selection: when `active` becomes true or items settle, if query empty select current wallpaper path from `Wallpapers.current`/Config.appearance.wallpaper? Check Wallpapers service property current? `Wallpapers.qml` push? Inspect `Wallpapers.qml` earlier has no current path property? It has `images`, `folder`, `apply`, etc; Config.appearance.wallpaper holds current path; use `Config.appearance.wallpaper`; find index matching path, select that (else 0), positionView/scroll to it. Need not reset to 0 when opening if query empty. Ensure `onItemsChanged` only reset selection if out of range; on active true if query empty set to current index else 0. `reset()` behavior called by Launcher reset; keep reset to 0? Launcher reset on open then grid active sets current index; okay. Palette update preview for selected.

- [ ] **Step 3: Unify Launcher wallpaper detection**

Use `parsedQuery.mode === "wallpaper"` or (`category === "Wallpapers" && parsedQuery.mode === "auto"`) for `wallpaperMode`; `wallpaperQuery = parsedQuery.mode === "wallpaper" ? parsedQuery.query : (category==="Wallpapers" && parsedQuery.mode==="auto" ? searchField.text : "")`; when parsed mode "wallpaper" no need chip selected? Chips `selected: root.wallpaperMode ? modelData === "Wallpapers" : root.category === modelData` already; keep category maybe All; if mode wallpaper from prefix, `<action>wallpaper` action autocomplete sets text `>wallpaper `; Results hidden (results empty); grid visible active when launcher active && wallpaperMode; refresh Wallpapers when entering wallpaperMode; support `>wallpaper` via parseQuery; legacy `:w`/`wall` already parse; action autocomplete wiring ensures text set; chip click clears prefix as Task 11 if not yet implemented? Implement chip clearing in Task 11; in Task 10 if chip Wallpapers clicked while prefix `>calc` active, need clear prefix now; include chip clearing helper logic in `setCategory` per design (can implement earlier in Task 5/10; plan says Task 11; ensure Task 10 works: add clear conflicting prefix in setCategory now, test in Task 11? We'll include in Task 11 stable).
Remove old `Apps.wallpaperResults` if unused? Old Launcher wallpaper mode used grid already; `Apps.wallpaperResults` only used old resultsFor for chip Wallpapers; remove from Apps if present to reduce lines. Keep `Apps.prefixInfo` maybe old tests? no tests; Launcher no longer uses; remove.
Placeholder: `LauncherSearchField` placeholder logic moved/controlled by Launcher (Task 11 polish); in Task 10 pass `wallpaperMode` and show "Search wallpapers…".

- [ ] **Step 4: Verify & commit**

Run: `node --test tests/js && tests/qml-smoke.sh`
Expected PASS clean.

```bash
git add quickshell/modules/drawers/WallpaperGrid.qml quickshell/modules/drawers/Launcher.qml quickshell/modules/drawers/launcher tests/js/launcher-components.test.mjs
git commit -m "Unify launcher wallpaper grid modes"
```

---

### Task 11: Launcher opening (enabled/hover/drag), vim keys, chips/prefix polish and empty states

**Files:**
- Modify: `quickshell/services/Drawers.qml`
- Modify: `quickshell/modules/frame/Frame.qml` and/or `quickshell/modules/drawers/DrawerHost.qml`
- Modify: `quickshell/modules/drawers/Launcher.qml`, `launcher/LauncherSearchField.qml`, `launcher/LauncherChips.qml`, `launcher/LauncherResults.qml`
- Create: `tests/launcher-smoke.sh`
- Modify `tests/js/launcher-components.test.mjs`

**Interfaces:**
- Consumes: `Config.launcher.enabled/showOnHover/dragThreshold/vimKeybinds`, `Config.bar.edge`, `Config.drawers.openOnHover/hoverDelayMs`, `Drawers`.
- Produces:
  - `Drawers.openOn`/`toggle` refuse `launcher` when `!Config.launcher.enabled`; if launcher disabled while open it closes.
  - Bottom-edge launcher sensor in Frame/DrawerHost: hover opens when `Config.launcher.enabled && Config.launcher.showOnHover && Config.bar.edge !== "bottom" && !Config.drawers?` after `Config.drawers.hoverDelayMs` if no drawer open; drag handler on bottom frame strip (`edgeBottom`, 12px when bar not bottom) enabled when `enabled && !showOnHover && bar.edge !== "bottom"`: press+drag up > `dragThreshold` opens launcher on this screen; press+drag down > threshold while launcher open closes; does not intercept clicks/bar; disabled when bar edge bottom.
  - Launcher vim keys: when `Config.launcher.vimKeybinds` true: Ctrl+J/N down, Ctrl+K/P up, Tab down, Shift+Tab (Backtab) up in results (2D arrows remain in wallpaper grid; keep arrows working); when false Tab/Shift+Tab cycle chips as today. Escape closes; search field clear button visible when text non-empty and clickable; placeholder adapts per mode (`Type ">" for commands` when parse mode actions or plain? design: actions placeholder `Type ">" for commands`; modes calc/scheme/variant/wallpaper/emoji specific).
  - Chip click clears conflicting explicit prefix/subcommand/field prefix (`parseQuery` mode != auto → clear text before selecting chip; click All clears prefix; plain text preserved). Chip selection correct visual when prefix active (wallpaper prefix highlights Wallpapers etc as today).
  - Result list mode transitions: fade/scale animation when resolved mode changes (reuse Anim DefaultEffects/Spatial; ensure height animation remains via drawer behaviors); empty states per mode with icons/text; clipboard unavailable text; app favorite star placement no overlap with Enter hint.
  - `tests/launcher-smoke.sh` uses `tests/run-shell.sh`: `ipc drawers open launcher`, sleep, `drawers isOpen launcher` returns true, `ipc drawers close` returns false; run through all modes via IPC? IPC cannot type; at least open/close and `drawers list` contains launcher; clean logs.

- [ ] **Step 1: Write failing tests**

Static test additions in `tests/js/launcher-components.test.mjs`:
```js
test("launcher opening guards, sensors, vim keys and chips", () => {
    const drawers = read("quickshell/services/Drawers.qml");
    const frame = read("quickshell/modules/frame/Frame.qml");
    const host = read("quickshell/modules/drawers/DrawerHost.qml");
    const launcher = read("quickshell/modules/drawers/Launcher.qml");
    const field = read("quickshell/modules/drawers/launcher/LauncherSearchField.qml");
    assert.match(drawers, /Config\.launcher\.enabled/);
    assert.ok(frame.includes("launcherHoverSensor") || host.includes("launcherHoverSensor"));
    assert.match(frame + host, /dragThreshold/);
    assert.match(frame + host, /showOnHover/);
    assert.match(launcher + field, /vimKeybinds/);
    assert.match(field, /Key_J|Key_N|ControlModifier/);
    assert.match(launcher, /parseQuery/);
    assert.match(field, /clear/);
});
```
Also create `tests/launcher-smoke.sh`:
```bash
#!/usr/bin/env bash
set -euo pipefail
exec "$(dirname "$0")/run-shell.sh" <<'EOF'
ipc drawers open launcher
sleep 0.5
[ "$(ipc drawers isOpen launcher)" = "true" ] || { echo "launcher did not open" >&2; exit 1; }
ipc drawers close
sleep 0.3
[ "$(ipc drawers isOpen launcher)" = "false" ] || { echo "launcher did not close" >&2; exit 1; }
EOF
```
Run expected FAIL (static assertions + script may fail).

- [ ] **Step 2: Implement opening guards and sensors**

- `Drawers.qml`: `openOn` if `name==="launcher" && !Config.launcher.enabled` return; `Connections`/handler on Config.launcher.enabled change: if disabled and current==="launcher" close (add `Connections { target: Config.launcher; function onEnabledChanged() { if (!Config.launcher.enabled && root.current === "launcher") root.close(); } }` — verify JsonObject signals work; alternatively check in Frame on config change; use property binding/Connections).
- Frame / DrawerHost: add bottom-edge sensor area(s) like dashboard hover sensor: `Item { id: launcherSensor; visible: enabled; x: root.cutoutX; y: root.height - bottomEdge; width: root.cutoutWidth; height: bottomEdge; enabled: Config.launcher.enabled && Config.bar.edge !== "bottom" }` inside Frame? Frame is PanelWindow with mask covering frame strip including bottom edge; DrawerHost also fills; put sensor in Frame after Bar? Need not block bar because bar edge != bottom; sensor covers frame thickness 12px bottom. HoverHandler for showOnHover (enabled `Config.launcher.showOnHover`); Timer delay hoverDelayMs opens `Drawers.openOn("launcher", root.modelData.name)` if `Drawers.current === ""`. Drag `MouseArea` (enabled `Config.launcher.enabled && !Config.launcher.showOnHover && Config.bar.edge !== "bottom"`, acceptedButtons LeftButton, propagateComposedEvents false) tracks press y, onPositionChanged if vertical delta (pressY - mouseY > threshold) open launcher; if launcher already open and mouseY - pressY > threshold close. Must not swallow clicks: MouseArea receives press on frame strip; if no drag onReleased do nothing; fine. Or DragHandler; plan specify MouseArea with pressed/drag state; when launcher open, launcher background extends into bottom frame strip? DrawerHost background bottom reaches root.height; sensor in Frame z? Ensure sensor has z above drawer? Frame children order: Bar, timers, DrawerHost, PopoutHost, focusGrab... Add launcher sensor after Bar before DrawerHost? If DrawerHost launcher content extends to root.height, it may cover bottom strip and receive clicks; sensor should be z above DrawerHost background but below content? Launcher content clip area ends at cutoutBottom? launcherClip y=launcherTop height=launcherAreaHeight ending at cutoutBottom? launcherAreaHeight is fullHeight*progress where launcherTop=cutoutBottom-areaHeight → clip bottom = cutoutBottom, not root.height; the bottom frame strip below cutoutBottom is background shape only, no content; so sensor placed after DrawerHost at z 15 can receive drags on the 12px bottom strip without touching launcher content (which is above cutoutBottom). Good: put sensor in Frame with z maybe 20; mask already includes it because frame ring mask includes bottom frame strip; sensor x cutoutX..cutoutRight, y cutoutBottom..height (12px). When launcher open, background DrawerHost shape covers bottom strip same surface; sensor transparent MouseArea over 12px strip catches drag down. Good.
  - When bar edge bottom, sensor disabled; hover bars works via existing launcherHovered/Config.drawers.openOnHover.

- [ ] **Step 3: Vim keys, chips clearing, clear button, placeholders, empty states**

- SearchField key handling: add `Keys.onPressed` in TextInput for vim: if `Config.launcher.vimKeybinds`: Control+J/N → emit move(0,1) accepted; Control+K/P → move(0,-1); Tab/Backtab handled in existing Keys.onTabPressed/BacktabPressed: if vimKeybinds emit move or grid arrows? For wallpaper grid Tab move right? Keep arrows; if vimKeybinds and not wallpaperMode emit move(0, ±1) else cycle chip? Detail: implement Tab/Backtab in parent via `tabPressed(shift)`; parent: if `Config.launcher.vimKeybinds && !wallpaperMode` moveSelection(shift?-1:1) else cycleCategory(shift?-1:1). Ctrl+J/N/K/P in SearchField call parent `move` signal; parent: if wallpaperMode moveGrid(0, delta) else moveSelection(delta).
  - Clear button inside search field: MaterialIcon "clear" right side; MouseArea onClicked `{ input.text = ""; input.forceActiveFocus(); }`; visible when text non-empty with opacity behavior; width reserved.
  - Placeholder computed in Launcher: if wallpaperMode "Search wallpapers…"; else if parsed.mode==="calc" "Type an expression, e.g. 12 * (3 + 4)"; scheme "Search colour schemes…"; variant "Search Material 3 variants…"; actions `Type ">" for commands`; else existing hint.
  - Chips: `setCategory(name)`: const parsed=Search.parseQuery(searchField.text, Config); if (parsed.mode !== "auto" && (parsed.mode !== "wallpaper" || name !== "Wallpapers" || searchField.text.startsWith(":w") || searchField.text.startsWith("wall"))) { searchField.clear(); }? Design: clicking chip authoritative; if explicit prefix conflicts with chip or any prefix when switching chips → clear text; preserve plain text. Simpler: if parsed.mode !== "auto" && parsed.mode !== "apps"? Hmm chip Wallpapers with `:w cat` existing kept query? User design says clicking chip clears conflicting explicit prefixes; Wallpapers chip with existing `:w cat` maybe preserve query "cat"? Our parseQuery query for :w is "cat"; could set text to parsed.query for Wallpapers? Simplest: if parsed.mode !== "auto": if name === "Wallpapers" && parsed.mode === "wallpaper" keep? else clear; for chip Wallpapers with plain text keep plain text; for Any chip with parsed prefix clear. Also clicking All clear prefix if mode != auto. Implement helper `chipClearsPrefix(name, parsed)` pure in LauncherSearch? Could add and test; plan can leave in Launcher but tests static? Add pure helper `shouldClearQueryForChip(parsedMode, chip)` returns bool; test in Task 1? Task 11 can extend launcher-search test? Plan says modify launcher-components only; maybe add to launcher-search test? Keep simple implement and static test asserts clear() in setCategory. Better add helper `chipQueryAction(parsed, chip)` in LauncherSearch? Extra; plan can specify `setCategory` logic directly and test via static. Fine.
  - Empty states in LauncherResults: icon + title/subtitle per mode (pass `emptyIcon`, `emptyTitle`, `emptySubtitle` props from Launcher: no results / no wallpapers / clipboard unavailable / etc); current generic "No results"/calc hint replaced; animated opacity/scale already. For no wallpapers, WallpaperGrid own message.
  - Mode switch animation: Results View transitions; when resolved mode changes, restart a SequentialAnimation fade/scale (opacity 1→0/scale 1→0.9 then 0→1) or rely on opacity behavior; implement simple opacity/scale around mode changes to match design; ensure selection reset.
  - App row favourite star: add star icon at right before Enter hint margin; make row description width account; use `row.modelData.favourite`; visible; color primary.
  - Add `Tests/js/launcher-components.test.mjs` assertions for favourite/clear/empty states maybe.

- [ ] **Step 4: Verify**

Run: `node --test tests/js && tests/qml-smoke.sh && tests/launcher-smoke.sh && tests/popouts-smoke.sh`
Expected PASS clean.

- [ ] **Step 5: Commit**

```bash
git add quickshell/services/Drawers.qml quickshell/modules/frame/Frame.qml quickshell/modules/drawers/DrawerHost.qml quickshell/modules/drawers/Launcher.qml quickshell/modules/drawers/launcher tests/launcher-smoke.sh tests/js/launcher-components.test.mjs
git commit -m "Finish launcher opening, keyboard and UI polish"
```

---

### Task 12: Cleanup, docs, file-size test and final verification

**Files:**
- Modify: `quickshell/services/Apps.qml` (remove any dead legacy APIs if unused; keep ≤300 lines)
- Modify: `tests/js/file-size.test.mjs` (include all new service/helper/launcher files)
- Modify: `README.md` (launcher prefixes, actions, clipboard, calculator, schemes/variants, wallpaper entry points, drag/hover, vim keys; raw IPC launcher notes if needed)
- Create/edit `tests/launcher-smoke.sh` final; ensure `tests/popouts-smoke.sh` unaffected.

**Interfaces:**
- Consumes all prior tasks.
- Produces clean final branch.

- [ ] **Step 1: Audit dead code and file sizes**

Grep for unused old launcher functions/imports (`LegacyLauncher`, old `Apps.prefixInfo/resultsFor/wallpaperResults/actionResults/calcResults`, `Launcher.qml` old search property, unused `Calc` references if fallback still used by Qalculate keep). Remove unused; ensure `Apps.qml`, `Launcher.qml`, launcher components, services, helpers ≤300 lines. Add all new QML files to `tests/js/file-size.test.mjs` (including recursive launcher directory scan like popouts). Run file-size test fails if any file >300; split/compact.

- [ ] **Step 2: Update README**

Add launcher section describing:
- prefixes `>` actions/subcommands (`>calc`, `>wallpaper`, `>scheme`, `>variant`), `@` fields (`@i`…`@t`), legacy `=`/`:`/`:w`/`wall`;
- actions defaults/dangerous gating/custom actions;
- calculator qalc + open-in-calculator/copy; scheme/variant via isleap CLI; clipboard via cliphist;
- unified wallpaper grid entry points; favourites/hidden regex; fuzzy toggles; vim keys; drag/hover behaviour; config keys remain same.
Mention IPC `drawers open launcher` etc; keep current README style.

- [ ] **Step 3: Final verification**

Run:
```bash
node --test tests/js
tests/qml-smoke.sh
tests/launcher-smoke.sh
tests/popouts-smoke.sh
git diff --check
git status --short
```
Expected: all Node tests pass; all shell scripts exit 0 with clean logs; `git status --short` shows only uncommitted `M AGENTS.md` and `M PROMPTS.md`.

- [ ] **Step 4: Commit**

```bash
git add quickshell/services/Apps.qml tests/js/file-size.test.mjs README.md tests/launcher-smoke.sh
git commit -m "Finish launcher parity: docs and verification"
```
