# Caelestia Parity — Settings / Nexus Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Extend isleap's existing settings window with a Global/per-screen scope selector, per-monitor config/token editing, a Tokens page, and full settings coverage for every live slice 1–6 config key while keeping existing pages/IPC and the concurrent wallpaper-engine work intact.

**Architecture:** Add small scope/introspection APIs to `Config`/`Appearance`/`Tokens`/`ScreenConfig`, a `SettingsScope` singleton holding the selected Global/screen scope and reactive proxies, and scope-aware settings components (`ScopeSelector`, `ScopeErrorBanner`, `ScopeOverrideBadge`, extended `SettingRow`). Existing pages bind scoped controls through `SettingsScope.config`/token helpers with `scopePath` metadata; new/expanded pages are split into `pages/<section>/*` cards with focused reusable editors under `modules/settings/editors/`.

**Tech Stack:** QML / Quickshell 0.3.2 / Qt 6, Node 26 (`node --test tests/js`), bash smoke scripts via `tests/run-shell.sh`, existing components (`Card`, `SettingRow`, `SettingsSlider`, `SettingStepper`, `SettingDropdown`, `SettingTextField`, `M3Switch`, `Chip`, `PillButton`, `FilePicker`), `Config.forScreen`/`Appearance.forScreen`/`SparseJsonLayer` from slice 6.

**Spec:** `docs/superpowers/specs/2026-12-17-caelestia-parity-settings-nexus-design.md`

## Global Constraints

- Follow `AGENTS.md`: fresh code (Caelestia GPL-3.0 reference only), verify Quickshell 0.3.2/Qt APIs against installed types, one concern per file ~≤300 lines (new files enforced in `tests/js/file-size.test.mjs`), English UI text, use `Colors.*`/`Appearance.*` tokens (`screenTokens = Appearance.forScreen(window screen)` for rendering), `MaterialIcon`, `StyledRect`, `StateLayer`, `Anim`/`CAnim`, existing components.
- Work in this branch/worktree (`caelestia-parity-settings-nexus`, based on `main` at `9d7dac5`). Do not implement shell feature behavior outside scope APIs/token write handling. Never edit/stage `AGENTS.md` or `PROMPTS.md`; never edit the user's real `~/.config/isleap-shell` or state files during tests; no new `config.json` keys, packages, C++ plugin or i18n work.
- Preserve existing page ids (`appearance`, `wallpaper`, `animations`, `bar`, `monitors`, `drawers`, `notifications`, `launcher`, `dashboard`, `files`, `keybinds`, `cli`, `services`, `about`) and IPC/CLI contracts (`Settings.showPage`, `settings` IPC). New page ids: `background`, `tokens`, `sidebar`, `utilities`, `osd`, `session`, `apps`, `power`, `language`.
- Global scope must keep writing global `Config.*`/tokens as before; developer-only keys are locked/documented, not active controls. Slice 6 contracts: `Config.forScreen(screen)`, `screenError`, `resetScreenOption`, `resetScreen`, `isGlobalOnly`; `Appearance.forScreen`, `screenError`, `resetOption`, `resetScreen`, `isGlobalOnly`; only `""` is writable global root.
- **Concurrent wallpaper-engine slice:** its design is already on `main` (`docs/superpowers/specs/2026-12-17-caelestia-parity-wallpaper-engine-design.md`). Do not touch its engine files or its `WallpaperPage` global "In-shell wallpaper"/"Transition" controls. In Task 8 (BackgroundPage), if `background.wallpaperEnabled`/`background.wallpaperTransition` and a `WallpaperTransition.options` helper exist in the tree by then, add scoped per-monitor rows for them in BackgroundPage; if not, leave them for that slice and ledger a ruling. Always re-read shared files (`WallpaperPage.qml`, `README.md`, tests) before editing; integrate additively and never revert other sessions' edits.
- Shell tests launch via `qs -p "$REPO/quickshell"` helpers (`tests/run-shell.sh`); baseline tolerated log lines only; smoke scripts run sequentially (never parallel). Node tests: `node --test tests/js`.
- Commit after every task with the exact message in the task, staging only that task's files; run `git diff --check` before committing.

## Review Focus

1. **Malformed/missing overlay files and disappearing screens** — corrupted `monitors/<screen>/config.json`/`tokens.json` or global `tokens.json`: `SettingsScope.error` surfaces the file/error, editing is disabled (`readOnly`) without clobbering files, Invalid screen names/screens removed from `Quickshell.screens` fall back to Global, global pages still work, and controls never throw/emit NaN.
2. **Invalid complex-editor input** — curve text with non-numbers/wrong length, negative/NaN radii/spacing/font sizes, invalid provider/action/idle/battery/icon-rule rows: editors clamp/validate and never write malformed config or tokens; removing/reordering preserves other entries/unknown keys.
3. **Global-only and reset boundaries** — in monitor scope, global-only rows are disabled and cannot write; setting a scoped control writes only that screen's sparse overlay; per-row reset removes only that path; Reset monitor clears both config+tokens for the selected screen only; page Reset runs only in Global scope and restores `SettingsDefaults`.
4. **Catalog/search/loader and existing-behavior regressions** — every catalog page id has a loader + valid search entries; Global-scope edits still behave like today; existing Node tests and all smoke scripts stay clean; concurrent wallpaper-engine commits/files untouched.
5. **Coverage and inert keys** — every live key listed by this slice's new/expanded pages is reachable; unsupported/dead keys (`transparency.*`, `customSeed`, `language`, `showOverFullscreen`, blur flags, unused nexus keys, `maxWallpapers`, `smartScheme`, `sensorUnits`, `gpuType`, `lock.*`, `paths.lockNoNotifsPic`) are not active controls; Tokens global animation writes work while monitor-scope animation writes are rejected.

---

### Task 1: Config screen-override introspection

**Files:**
- Modify: `quickshell/config/ScreenConfig.js`
- Modify: `quickshell/config/Config.qml`
- Test: `tests/js/screen-config.test.mjs` (add cases) or new `tests/js/settings-scope-api.test.mjs` static checks

**Interfaces:**
- Consumes: existing `ScreenConfig.isGlobalOnly`, `isObjectPath`, `resolveOverride`, `isValidScreenName`.
- Produces: `ScreenConfig.hasOverride(overrides, dottedPath, globalValue) -> bool`; `Config.hasScreenOverride(screenName: string, dottedPath: string): bool`.

- [ ] **Step 1: Write failing tests**

Add pure tests in `tests/js/screen-config.test.mjs`: `hasOverride({bar:{edge:"top"}}, "bar.edge", "left") === true`; wrong JSON kind (`bar.edge = 3` vs global `"left"`) → false; missing path → false; non-object overrides (`null`, `[]`) → false. Add static assertions (new `tests/js/settings-scope-api.test.mjs` or existing `screen-config-qml.test.mjs`) that `Config.qml` defines `function hasScreenOverride(screenName: string, dottedPath: string): bool`, returns false for `""`, invalid names, global-only paths (`ScreenConfig.isGlobalOnly`), object-section paths (`ScreenConfig.isObjectPath`), missing/layer `loadError`, and calls `ScreenConfig.hasOverride(...)` with the global value read from the adapter path.

- [ ] **Step 2: Run tests to verify failure**

Run: `node --test tests/js/screen-config.test.mjs tests/js/settings-scope-api.test.mjs`
Expected: FAIL (`hasOverride` not a function / QML function missing).

- [ ] **Step 3: Implement**

In `ScreenConfig.js`: `function hasOverride(overrides, path, globalValue) { return resolveOverride(overrides, path, globalValue).hit; }` (exported as a global function in `.pragma library` file). In `Config.qml`: add `function readGlobalPath(dottedPath)` walking `adapter` object properties by path segments (returns `undefined` on missing/invalid), then `function hasScreenOverride(screenName, dottedPath): bool` implementing the guards above and returning `ScreenConfig.hasOverride(layer.overrides, path, globalValue)`. Do not change existing slice-6 proxy behavior.

- [ ] **Step 4: Verify and commit**

Run: `node --test tests/js/screen-config.test.mjs tests/js/settings-scope-api.test.mjs && node --test tests/js`
Expected: PASS.
```bash
git add quickshell/config/ScreenConfig.js quickshell/config/Config.qml tests/js/screen-config.test.mjs tests/js/settings-scope-api.test.mjs
git commit -m "Add screen config override introspection"
```

---

### Task 2: Token value, write and override APIs

**Files:**
- Modify: `quickshell/config/Tokens.js`
- Modify: `quickshell/config/Appearance.qml`
- Test: `tests/js/tokens.test.mjs` (add cases)
- Test: `tests/js/settings-scope-api.test.mjs` (extend static checks)

**Interfaces:**
- Consumes: `Tokens.validValue`, `Tokens.isGlobalOnly`, `Tokens.resolveValue`, `Tokens.getAtPath`, `Tokens.setAtPath`, `Tokens.defaults`, existing `Appearance` layers (`tokenLayer`, `_ensureTokenLayer`, `resetOption`, `resetScreen`).
- Produces:
  - `Tokens.hasOverride(overrides, dottedPath) -> bool` (path override exists and passes `validValue`).
  - `Appearance.tokenValue(screenName: string, dottedPath: string): var` — effective raw value (defaults/global/screen; screen overrides honored for non-global-only paths; `""` uses global overrides; invalid path/name handled per spec).
  - `Appearance.setToken(screenName: string, dottedPath: string, value): bool` — validates path/value, writes sparse override through the selected layer (global `tokens.json` for `""`, including global-only `anim.*`/curves; monitor layer for valid non-global-only paths; refuses load errors/invalid names/screen global-only), returns whether write was applied.
  - `Appearance.hasTokenOverride(screenName: string, dottedPath: string): bool` — true when an effective valid override exists in the selected layer.
  - `Tokens.makeRoot` proxy writeToken allows global layer to write global-only `anim.*` paths while screen layers still reject them.

- [ ] **Step 1: Write failing tests**

Pure `Tokens` tests: `hasOverride({radii:{small:20}}, "radii.small") === true`; invalid value `radii.small = -1`/`"x"`/unknown path/curve wrong length → false; missing → false; non-object → false; test `resolveValue` still respects global-only `anim.small` not reading screen override. Static `settings-scope-api.test.mjs` assertions: `Appearance.qml` defines `tokenValue`, `setToken`, `hasTokenOverride` with expected signatures/guards (`Tokens.validValue`, `Tokens.isGlobalOnly`, `resetOption` already exists, token `""` uses `tokenLayer`, screen uses `_ensureTokenLayer`), and `Tokens.js` writeToken condition rejects global-only paths only when target layer is not the global layer.

- [ ] **Step 2: Run tests to verify failure**

Run: `node --test tests/js/tokens.test.mjs tests/js/settings-scope-api.test.mjs`
Expected: FAIL (`hasOverride` missing / static function assertions fail).

- [ ] **Step 3: Implement**

Add `Tokens.hasOverride(overrides, path)` using `getAtPath` + `validValue`. Update `writeToken(path, value)` inner check in `makeRoot`: reject `!layer`, `!validValue(path, value)`, loadError, or `isGlobalOnly(path) && layer !== globalLayer`; then `layer.writeOverrides(setAtPath(current, path, value))`. In `Appearance.qml`: implement `tokenValue(screenName, path)`: if `screenName === ""` return `Tokens.resolveValue(path, tokenLayer.overrides, null, false)`; if invalid screen name return `Tokens.resolveValue(path, tokenLayer.overrides, null, false)` (global fallback, read-only mirroring invalid config behavior); else ensure layer, return `Tokens.resolveValue(path, tokenLayer.overrides, layer.overrides, true)`. `setToken(screenName, path, value): bool`: validate `Tokens.validValue`; for `""`, if `tokenLayer.loadError` non-empty return false, write `Tokens.setAtPath(tokenLayer.overrides || {}, path, value)` via `tokenLayer.writeOverrides` and return true; for non-empty, reject invalid name, loadError, or `Tokens.isGlobalOnly(path)`; ensure layer, write and return true. `hasTokenOverride(screenName, path)`: validate path; for `""` return `Tokens.hasOverride(tokenLayer.overrides, path)`; else reject invalid/global-only/missing layer; return `Tokens.hasOverride(layer.overrides, path)`. Do not alter existing `forScreen`/`resetOption`/`resetScreen` semantics.

- [ ] **Step 4: Verify and commit**

Run: `node --test tests/js/tokens.test.mjs tests/js/settings-scope-api.test.mjs && node --test tests/js && tests/qml-smoke.sh`
Expected: PASS, clean logs.
```bash
git add quickshell/config/Tokens.js quickshell/config/Appearance.qml tests/js/tokens.test.mjs tests/js/settings-scope-api.test.mjs
git commit -m "Add token value, write and override APIs"
```

---

### Task 3: `SettingsScope` singleton

**Files:**
- Create: `quickshell/services/SettingsScope.qml`
- Test: `tests/js/settings-scope.test.mjs`

**Interfaces:**
- Consumes: `Config`, `Config.forScreen`, `Config.screenError`, `Config.resetScreen`, `Config.isGlobalOnly`, `Config.hasScreenOverride` (Task 1); `Appearance.forScreen`, `Appearance.screenError`, `Appearance.tokenValue`, `Appearance.setToken`, `Appearance.hasTokenOverride`, `Appearance.resetOption`, `Appearance.resetScreen`, `Appearance.isGlobalOnly` (Task 2); `Quickshell.screens`.
- Produces: Singleton properties `screen: string` (`""` = Global), `screens: var` (names array), `isScreen: bool`, `config: var` (reactive proxy: `Config` when Global else `Config.forScreen(screen)`), `tokens: var` (`Appearance.forScreen(screen)`), `configError: string`, `tokenError: string`, `error: string` (prefixed `"config.json: "` / `"tokens.json: "` when present), `readOnly: bool` (`isScreen && error.length > 0`); methods `select(name: string)`, `isGlobalOnly(kind: string, path: string): bool` (`kind` `"config"`/`"token"`), `isOverridden(kind: string, path: string): bool`, `resetOverride(kind: string, path: string)`, `resetMonitor()`, `tokenValue(path: string): var`, `setToken(path: string, value): bool`.

- [ ] **Step 1: Write failing static test**

`tests/js/settings-scope.test.mjs` asserts the singleton file has `pragma Singleton`, `Quickshell.screens` derived reactive `screens` names (with `Connections`/binding fallback to `""` if the selected screen is absent), `config` uses `Config.forScreen(screen)` when `isScreen` else `Config`, `configError` uses `Config.screenError`, `tokenError` `Appearance.screenError`, `error` prefixes config.json/tokens.json, `readOnly` is `isScreen && error.length > 0`, `select` only accepts known screens (invalid -> `""`), kind dispatch (`"config"` → Config APIs, `"token"` → Appearance APIs), `resetOverride` calls `Config.resetScreenOption(screen, path)` (config) or `Appearance.resetOption(screen, path)` (token), `resetMonitor` calls both `Config.resetScreen(screen)` and `Appearance.resetScreen(screen)` only in screen scope, `tokenValue`/`setToken` forward to `Appearance.tokenValue(screen, path)`/`Appearance.setToken(screen, path, value)`. Also check `file-size` later.

- [ ] **Step 2: Run test to verify failure**

Run: `node --test tests/js/settings-scope.test.mjs`
Expected: FAIL (file missing).

- [ ] **Step 3: Implement `SettingsScope.qml`**

`pragma Singleton`; imports `QtQuick`, `Quickshell`, `qs.config`. Use `Singleton { id: root ... }`. `screens`: derive `(Quickshell.screens || []).map(s => String(s && s.name ? s.name : "")).filter(n => n.length > 0)`; add `Connections`/property handler or `onScreensChanged` equivalent verified API to fall back `screen = ""` if the stored screen is not in the current list (keep `select(name)` validating against `root.screens`). `config`, `tokens` as bindings; errors as specified; `isGlobalOnly(kind, path)` returns `kind === "token" ? Appearance.isGlobalOnly(path) : Config.isGlobalOnly(path)`; `isOverridden` returns false when not applicable (`kind === "config"` uses `Config.hasScreenOverride(root.screen, path)`; `kind === "token"` uses `Appearance.hasTokenOverride(root.screen, path)`); `resetOverride` only acts when `isOverridden`/not global-only? call Config.resetScreenOption(screen, path) for config (only screen scope; no-op outside) and Appearance.resetOption(screen, path) for token (screen or `""` in Global); `resetMonitor()` calls both resets when `isScreen`; `tokenValue(path)` returns `Appearance.tokenValue(root.screen, path)`; `setToken(path, value)` returns `Appearance.setToken(root.screen, path, value)`; `select(name)` sets `screen = root.screens.indexOf(String(name || "")) !== -1 ? name : ""`.

- [ ] **Step 4: Verify and commit**

Run: `node --test tests/js/settings-scope.test.mjs && node --test tests/js && tests/qml-smoke.sh`
Expected: PASS, clean logs.
```bash
git add quickshell/services/SettingsScope.qml tests/js/settings-scope.test.mjs
git commit -m "Add settings scope singleton"
```

---

### Task 4: Scope-aware settings components

**Files:**
- Create: `quickshell/modules/settings/ScopeSelector.qml`
- Create: `quickshell/modules/settings/ScopeErrorBanner.qml`
- Create: `quickshell/modules/settings/ScopeOverrideBadge.qml`
- Modify: `quickshell/components/SettingRow.qml`
- Test: `tests/js/settings-scope-ui.test.mjs`

**Interfaces:**
- Consumes: `SettingsScope` (Task 3).
- Produces:
  - `ScopeSelector { implicitWidth/Height; signal resetMonitorRequested }` — pill/dropdown using `StyledRect`/`MaterialIcon`/`StateLayer`/`MouseArea` (or existing `SettingDropdown` pattern) showing `public`/`monitor` icon + `"Global"` or `SettingsScope.screen`, opening a menu of Global + each screen with a check; selecting calls `SettingsScope.select(name)`; when `SettingsScope.isScreen` include a "Reset monitor overrides" menu action emitting `resetMonitorRequested` or call directly.
  - `ScopeErrorBanner {}` — visible when `SettingsScope.isScreen && SettingsScope.error.length > 0`, error-container colors, warning icon, error text + overlay path hint; reads `SettingsScope.error`/`screen`.
  - `ScopeOverrideBadge { property string scopeKind: "config"; property string scopePath: "" }` — invisible when path empty/not overridden; otherwise small indicator + 28 px reset icon button calling `SettingsScope.resetOverride(scopeKind, scopePath)`; parent row can reuse it.
  - `SettingRow` additions: `property string scopePath: ""`, `property string scopeKind: "config"`; computed `scopeManaged`, `scopeLocked` (`scopePath.length > 0 && SettingsScope.isScreen && SettingsScope.isGlobalOnly(scopeKind, scopePath)`), `scopeOverridden` (`scopePath.length > 0 && SettingsScope.isOverridden(scopeKind, scopePath)`), `scopeBlocked` (`scopeManaged && (scopeLocked || SettingsScope.readOnly)`); `enabled: !scopeBlocked` (existing rows without `scopePath` unaffected); when `scopeLocked` show small "Global only" badge in control slot, when `scopeOverridden` show reset action via `ScopeOverrideBadge`; existing `label`/`description`/`icon`/default control slot behavior preserved.

- [ ] **Step 1: Write failing static test**

`tests/js/settings-scope-ui.test.mjs` asserts files exist/import `qs.services`+`qs.config`; `ScopeSelector` reads `SettingsScope.screens`, `SettingsScope.screen`, calls `SettingsScope.select`, shows `"Global"` label/menu and check for active scope, includes reset-monitor action; `ScopeErrorBanner` binds `SettingsScope.error`/`isScreen` and uses error-container/on-container tokens; `SettingRow.qml` contains `scopePath`, `scopeKind`, `SettingsScope.isGlobalOnly`, `SettingsScope.isOverridden`, `SettingsScope.readOnly`, "Global only", respects existing label/description/control slot, and does not hard-disable rows without scopePath.

- [ ] **Step 2: Run test to verify failure**

Run: `node --test tests/js/settings-scope-ui.test.mjs`
Expected: FAIL (files missing / props absent).

- [ ] **Step 3: Implement components**

Build `ScopeSelector` as a compact pill button (e.g. `StyledRect` radius height/2, `Colors.surface_container_high`, icon `monitor` or `public`, text, chevron `expand_more`) with a simple inline dropdown panel `StyledRect` listing `"Global"` + `SettingsScope.screens`, check icon for current, state layers; avoid QtQuick.Controls popups unless already used; close menu on selection/outside click. Use `SettingsScope.resetMonitor()` on reset action. `ScopeErrorBanner` uses `Colors.error_container`/`on_error_container` and displays `SettingsScope.error` plus path hint `~/.config/isleap-shell/monitors/<screen>/config.json or tokens.json`. `ScopeOverrideBadge` reads `SettingsScope.isOverridden(scopeKind, scopePath)`, shows a small primary dot + reset `MaterialIcon` ("restart_alt"/"undo") in a circular StateLayer button; clicking resets. Update `SettingRow.qml` with scope props and badges; when `scopeManaged` and scopeLocked show badge with text `"Global only"` (small capsule `surface_container_highest`/`on_surface_variant`), when scopeOverridden place `ScopeOverrideBadge` before user control; preserve `default property alias control: controlLayout.data` so existing children still work; `enabled` binding must not break existing pages that never set scopePath.

- [ ] **Step 4: Verify and commit**

Run: `node --test tests/js/settings-scope-ui.test.mjs && node --test tests/js && tests/qml-smoke.sh`
Expected: PASS, clean logs.
```bash
git add quickshell/modules/settings/ScopeSelector.qml quickshell/modules/settings/ScopeErrorBanner.qml quickshell/modules/settings/ScopeOverrideBadge.qml quickshell/components/SettingRow.qml tests/js/settings-scope-ui.test.mjs
git commit -m "Add settings scope UI components"
```

---

### Task 5: Settings catalog, scope wiring and content split

**Files:**
- Modify: `quickshell/modules/settings/SettingsPages.js`
- Modify: `quickshell/modules/settings/SettingsHeader.qml`
- Modify: `quickshell/modules/settings/SettingsWindow.qml`
- Create: `quickshell/modules/settings/SettingsContent.qml`
- Create: `quickshell/modules/settings/SettingsPageLoader.qml`
- Test: `tests/js/settings-catalog.test.mjs`

**Interfaces:**
- Consumes: `ScopeSelector`, `ScopeErrorBanner` (Task 4), `SettingsScope` (Task 3), existing pages.
- Produces:
  - `SettingsPages.js` entries gain `perScreen: true` for `bar`, `drawers`, `notifications`, `launcher`, `dashboard` (existing) and pages added later set their own `perScreen`; global-only existing pages get `perScreen: false` (explicit or default false). Sections regrouped so new page slots fit: Appearance (`appearance`, `wallpaper`, `animations`), Shell (`bar`, `monitors`, `drawers`, `notifications`), Features (`launcher`, `dashboard`, `files`), System (`services`, `keybinds`, `cli`, `about`); later tasks insert new pages into these arrays (`background` after wallpaper, `tokens` after animations, `sidebar`/`utilities`/`osd`/`session` in Shell, `apps` in Features, `power`/`language` in System).
  - `SettingsHeader` props `showScopeSelector: bool` (true when current page `perScreen`), displays `ScopeSelector` beside actions; hides "Reset page" when `SettingsScope.isScreen`; shows "Reset monitor" action when `scopeShowReset`/screen scope calling `SettingsScope.resetMonitor()`; keeps title/subtitle/close behavior and layout at min width.
  - `SettingsContent.qml` hosts header + `ScopeErrorBanner` + `pageFlick`/Loader/`ScrollBar`; props `currentPage`, `pageShown`, signal `closeRequested`; resets page via loaded item `resetPage()` only in Global scope, wires scope reset via `SettingsScope.resetMonitor()`, disables page content when `SettingsScope.isScreen && SettingsScope.readOnly && currentPage.perScreen`.
  - `SettingsPageLoader.qml` maps current existing page ids to `Component`s (`appearance`, `bar`, `monitors`, `drawers`, `dashboard`, `launcher`, `files`, `notifications`, `wallpaper`, `animations`, `keybinds`, `cli`, `services`, `about`; later tasks add their new ids); unknown id falls back to `PlaceholderPage`.
  - `SettingsWindow.qml` keeps nav/left/search state and hosts `SettingsContent`.

- [ ] **Step 1: Write failing catalog/scope UI test**

`tests/js/settings-catalog.test.mjs` asserts: every existing page id has `perScreen` boolean; `perScreen` true exactly for existing scoped pages (`bar`, `drawers`, `notifications`, `launcher`, `dashboard`); existing page ids preserved and each has `id`, `section`, `title`, `subtitle`, `icon`, `keywords`, `resettable`/`implemented` as before; `SettingsHeader` references `ScopeSelector`, `SettingsScope.isScreen`, hides Reset page in screen scope, emits/applies reset monitor; `SettingsContent.qml` imports header/banner/flickable/loader/scrollbar, binds `pageShown`/`currentPage`, disables content when `SettingsScope.readOnly` and page `perScreen`, calls page `resetPage()` only when `!SettingsScope.isScreen`; `SettingsPageLoader` has components for all 14 existing ids and Placeholder fallback; no duplicate page ids.

- [ ] **Step 2: Run test to verify failure**

Run: `node --test tests/js/settings-catalog.test.mjs`
Expected: FAIL (no perScreen/content split/scope header).

- [ ] **Step 3: Implement split and wiring**

Add `perScreen` flags and section grouping in `SettingsPages.js`. Refactor `SettingsWindow.qml`: move right panel (existing header + pageFlick Loader + ScrollBar) into `SettingsContent.qml`, keep nav/window/root/animations; verify page switch animation behavior preserved (move `pageShown`/`lastPageIndex` state carefully and test via smoke). `SettingsPageLoader.qml` exports a `Loader` wrapping the page component map; new tasks add cases there. Update `SettingsHeader.qml` with scope props and embed `ScopeSelector`/reset-monitor action in actions row: show scope selector when `currentPage.perScreen`; `Reset page` only when `!SettingsScope.isScreen`; when `SettingsScope.isScreen` and perScreen show compact "Reset monitor" pill/icon calling `SettingsScope.resetMonitor()`; keep buttons fitting 1100/min width. Add `ScopeErrorBanner` below header in `SettingsContent`. Bind `pageLoader`/content `enabled: !(SettingsScope.readOnly && currentPage && currentPage.perScreen)` (scope selector/banner remain enabled).

- [ ] **Step 4: Verify and commit**

Run: `node --test tests/js/settings-catalog.test.mjs tests/js/settings-scope-ui.test.mjs && node --test tests/js && tests/qml-smoke.sh`
Expected: PASS, clean logs.
```bash
git add quickshell/modules/settings/SettingsPages.js quickshell/modules/settings/SettingsHeader.qml quickshell/modules/settings/SettingsWindow.qml quickshell/modules/settings/SettingsContent.qml quickshell/modules/settings/SettingsPageLoader.qml tests/js/settings-catalog.test.mjs
git commit -m "Wire settings catalog, scope header and content loader"
```

---

### Task 6: Editor helpers and `StringListEditor`

**Files:**
- Create: `quickshell/modules/settings/SettingsEditors.js`
- Create: `quickshell/modules/settings/editors/StringListEditor.qml`
- Test: `tests/js/settings-editors.test.mjs`

**Interfaces:**
- Produces:
  - `SettingsEditors.js` (`.pragma library`, no `.import`): `asArray(value) -> array` (handles JS array, `{ values }` list model, null); `parseCurveText(text) -> { valid: bool, values: number[] }` (comma/whitespace separated finite numbers, length >=6 and multiple of 6, empty/invalid → `{valid:false, values:[]}`); `formatCurveText(values) -> string` (`values.join(", ")`); `clampNumber(value, min, max, fallback) -> number` (finite/clamped/fallback).
  - `StringListEditor.qml`: props `value: []` (array or list model input), `placeholder: "Add value"`, `addLabel: "Add"`, `interactive: true`; signal `edited(list)` emitted with a fresh array on add/edit/remove; internal `entries` synced from `value` via `Qt.callLater`/binding guard; renders each entry as a 40 px row with `SettingTextField`-like edit (or existing `SettingTextField`) + remove `IconButton`/StateLayer, and an add row with `SettingTextField` + pill add button; Enter accepts add; no mutation of input array; disabled when `interactive: false`.

- [ ] **Step 1: Write failing test**

`tests/js/settings-editors.test.mjs` loads `SettingsEditors.js` via `loadQmlLibrary` and asserts: `asArray([1,2])` → `[1,2]`, `asArray({values:[3]})` → `[3]`, `asArray(null/undefined/"x")` → `[]`; `parseCurveText("0.2, 0, 0, 1, 1, 1")` → valid values `[0.2,0,0,1,1,1]`; 12-number curve valid; non-number/empty/5 or 7 numbers/NaN/Infinity text invalid; whitespace/newlines accepted; `formatCurveText` round-trips `parseCurveText`; `clampNumber("5",0,10,2) === 5`, `Infinity`→10, `-3`→0, `"x"`→2, `NaN`→2. Static assertions that `StringListEditor.qml` imports `qs.components`/`qs.config`/`qs.services`, uses `asArray`, emits fresh arrays on add/edit/remove, doesn't mutate `value` in place, has placeholder/addLabel/interactive props.

- [ ] **Step 2: Run test to verify failure**

Run: `node --test tests/js/settings-editors.test.mjs`
Expected: FAIL (files missing).

- [ ] **Step 3: Implement**

Write pure helpers exactly as above. Implement `StringListEditor` with a `ColumnLayout`: header/add row optional label; Repeater over local `entries` with `SettingTextField { text: modelData; onAccepted: value => update(index, value) }` and remove icon (`MaterialIcon` "close"/`IconButton` 32 px) in a row; an add row `SettingTextField { id: addField; placeholderText: root.placeholder; onAccepted: root.add(text) }` plus small pill/button `Add` or trailing icon; local `function syncFromValue()` copies `Editors.asArray(value)` into `entries`; `function update(i, text)`/`remove(i)`/`add(text)` emit `edited(copy)` and update local `entries`; `onValueChanged` syncs when not editing; disabled opacity when !interactive. Keep ≤300 lines; use screenTokens for fonts.

- [ ] **Step 4: Verify and commit**

Run: `node --test tests/js/settings-editors.test.mjs && node --test tests/js && tests/qml-smoke.sh`
Expected: PASS, clean logs.
```bash
git add quickshell/modules/settings/SettingsEditors.js quickshell/modules/settings/editors/StringListEditor.qml tests/js/settings-editors.test.mjs
git commit -m "Add settings editor helpers and string list editor"
```

---

### Task 7: Tokens page

**Files:**
- Create: `quickshell/modules/settings/pages/TokensPage.qml`
- Create: `quickshell/modules/settings/pages/tokens/RadiiCard.qml`, `SpacingCard.qml`, `TypographyCard.qml`, `MotionTokensCard.qml` (split to stay ≤300 lines)
- Modify: `quickshell/modules/settings/SettingsPages.js`, `SettingsPageLoader.qml`, `SettingsDefaults.js` (only if needed; token defaults come from `Tokens.js`)
- Test: `tests/js/tokens-page.test.mjs`

**Interfaces:**
- Consumes: `SettingsScope` (`tokenValue`, `setToken`, `const ring`, `scopePath` via `SettingRow scopeKind: "token"`), `SettingRow` scope props, `SettingsSlider`/`SettingStepper`/`SettingTextField`, `SettingsEditors.parseCurveText`/`formatCurveText`, `Tokens.defaults`/`curveKeys`/`durationKeys`, `Appearance` tokens for previews, `Defaults` for global reset (`resetPage` cannot restore tokens overrides without keys — implement resetPage by calling `SettingsScope.resetMonitor()` only in screen scope; in Global scope reset tokens by iterating all token paths and calling `Appearance.resetOption("", path)`? Wait Reset page only appears Global; for Tokens global reset should clear token overrides for all radii/spacing/fonts/anim paths via `Appearance.resetOption("", path)` for each path — implement helper `resetGlobalTokens()` calling `resetOption("", path)` for every token path; or add `Appearance.resetScreen("")` works for global tokens! `resetScreen("")` in Appearance clears tokenLayer overrides; yes `resetScreen(screenName)` accepts "" and clears tokenLayer. TokensPage `resetPage()` calls `Appearance.resetScreen("")` only when Global; avoid when monitor scope (page reset hidden). Good.)
- Produces page id `"tokens"` (`section: "Appearance"`, `perScreen: true`, resettable true), loader mapping, search entries (basic; final task consolidates), tests.
  - RadiiCard: rows for `radii.iconHover/small/medium/card/cardLarge/drawer/flare` with `scopeKind: "token"`, path `radii.<key>`, steppers/sliders 0–64 step 1, `value: SettingsScope.tokenValue("radii." + key)`, `onMoved/onChanged: v => SettingsScope.setToken("radii."+key, v)`; live preview box/chip using current token values; read-only note for frame radius pointing to Bar.
  - SpacingCard: same for spacing keys 0–64.
  - TypographyCard: config rows `appearance.fontUi`/`appearance.fontMono` (`scopeKind: "config"`, scopePath, `SettingsScope.config.appearance.fontUi = value`), token rows for fonts sizes 8–200 and weights 100–900 step 100 (`scopeKind:"token"`, path `fonts.*`), specimen preview.
  - MotionTokensCard: duration tokens (`small`, `normal`, `large`, `extraLarge`, `fastSpatial`, `defaultSpatial`, `slowSpatial`, `fastEffects`, `defaultEffects`, `slowEffects`) and 12 curve keys (`anim.curves.<name>`): rows use `scopeKind:"token"`, path `anim.<key>`; when `SettingsScope.isScreen` rows lock via SettingRow's global-only logic (tokens isGlobalOnly returns true for `anim.*`) and values read global; edit calls `SettingsScope.setToken(path, value)` (global writes `tokens.json`, monitor disabled); curves edit via `SettingTextField` text bound to `formatCurveText(value)` with local invalid hint and only call `setToken` when `parseCurveText(...).valid`; note about unity scale/preset; live curve/duration preview maybe small `CurvePreview` or text; keep simple preview using `CurvePreview` if reuse feasible.

- [ ] **Step 1: Write failing static/behavior test**

`tests/js/tokens-page.test.mjs`: asserts `SettingsPages.js` has `id: "tokens"`, `perScreen: true`; `SettingsPageLoader` maps `"tokens"`; TokensPage imports `SettingsScope`, token cards, `SettingsScope.tokenValue`, `SettingsScope.setToken`, `SettingsScope.resetMonitor`/`Appearance.resetScreen("")` in `resetPage` guarded to Global; Radii/Spacing/Typography cards use `scopeKind: "token"` and all token keys/paths (`radii.*` 7, `spacing.*` 6, fonts sizes 7 + weights 3, `appearance.fontUi/fontMono` config scopePath); MotionTokensCard lists all 10 duration keys and 12 curve keys, uses `parseCurveText`/`formatCurveText`, only calls `setToken` on valid curve, relies on `SettingRow` global-only locking for `anim.*`, notes runtime scale/preset; file line counts ≤300.

- [ ] **Step 2: Run test to verify failure**

Run: `node --test tests/js/tokens-page.test.mjs`
Expected: FAIL (page/cards missing).

- [ ] **Step 3: Implement page/cards and wire catalog/loader**

Implement cards as described using existing settings components and `screenTokens`; TokensPage ColumnLayout with cards, `function resetPage()` calls `Appearance.resetScreen("")` (only invoked in Global scope; monitor reset via header). Add page entry to `SettingsPages.js` after `animations`, loader case `"tokens"` in `SettingsPageLoader.qml`. Add basic `SettingsSearch.js` entries (tokens/radii/spacing/typography/motion/font). Keep every file ≤300 lines (split further if needed). Ensure `SettingsDefaults.js` not needed for token defaults; verify no missing defaults.

- [ ] **Step 4: Verify and commit**

Run: `node --test tests/js/tokens-page.test.mjs tests/js/tokens.test.mjs && node --test tests/js && tests/qml-smoke.sh`
Expected: PASS, clean logs.
```bash
git add quickshell/modules/settings/pages/TokensPage.qml quickshell/modules/settings/pages/tokens quickshell/modules/settings/SettingsPages.js quickshell/modules/settings/SettingsPageLoader.qml quickshell/modules/settings/SettingsSearch.js tests/js/tokens-page.test.mjs
git commit -m "Add tokens settings page"
```

---

### Task 8: Background, Sidebar and OSD pages

**Files:**
- Create: `quickshell/modules/settings/pages/BackgroundPage.qml`
- Create: `quickshell/modules/settings/pages/SidebarPage.qml`
- Create: `quickshell/modules/settings/pages/OsdPage.qml`
- Modify: `SettingsPages.js`, `SettingsPageLoader.qml`, `SettingsSearch.js`, `SettingsDefaults.js` (verify defaults; add any missing)
- Test: `tests/js/settings-pages-simple.test.mjs`

**Interfaces:**
- Consumes: `readonly property var cfg: SettingsScope.config`, `SettingRow scopePath/scopeKind`, `SettingsSlider`/`SettingStepper`/`SettingDropdown`/`SettingTextField`/`M3Switch`, `Defaults.background`/`sidebar`/`osd`, `Paths`/widgets.
- Produces pages:
  - `"background"` (`section: "Appearance"`, after `wallpaper`, `perScreen: true`): cards for `background.enabled`; desktop clock (`background.desktopClock.enabled`, `scale` 0.25–3 step 0.05, `position` dropdown/chips 9 values with labels, `invertColors`, background plate `.background.enabled`/`.background.opacity` 0–1, `.shadow.enabled`/`.shadow.opacity` 0–1/`.shadow.blur` 0–2); visualiser (`enabled`, `autoHide`, `rounding` 0–3, `spacing` 0–4, `centerGap` 0–0.8); note backdrop blur unsupported. If `quickshell/services/WallpaperTransition.js` exists in tree, add rows for `background.wallpaperEnabled` and `background.wallpaperTransition` (options from `WallpaperTransition.options`, canonical writes, note global controls on Wallpaper page); add a TODO conditional block not literal dead references if absent (builder inspect at time; ledger ruling if skipped).
  - `"sidebar"` (`section: "Shell"`, after `drawers`, `perScreen: true`): `sidebar.enabled`, `showOnHover`, `minHoverThreshold` 0–1000 px, `dragThreshold` 0–300 px; empty-state path `paths.noNotifsPic` text field (scoped).
  - `"osd"` (`section: "Shell"`, after `utilities` or `sidebar`, `perScreen: true`): `osd.enabled`, `hideDelay` ms 100–10000, `enableBrightness`, `enableMicrophone`, `showOnHover`.
  - Each page `resetPage()` writes `Defaults.<section>` values through global `Config` (only invoked in Global scope); all scoped rows use `cfg`/`scopePath`.
  - Add pages to catalog/loader/search; ensure defaults exist in `SettingsDefaults.js` (background/sidebar/osd already present; verify keys).

- [ ] **Step 1: Write failing static test**

`tests/js/settings-pages-simple.test.mjs` asserts catalog ids/perScreen/order; loader mappings; pages import `qs.config`/`qs.services`/`qs.modules.settings`, expose `resetPage()`, bind `cfg: SettingsScope.config`, cover every listed key via `scopePath` or `cfg.` (regex for specific keys), use range bounds/options exact; BackgroundPage contains note about unsupported blur; if `WallpaperTransition.js` exists, BackgroundPage contains `background.wallpaperEnabled`/`background.wallpaperTransition`/`WallpaperTransition.options`; SidebarPage includes `paths.noNotifsPic`; OSD includes all keys; search entries exist for page ids; files ≤300 lines.

- [ ] **Step 2: Run test to verify failure**

Run: `node --test tests/js/settings-pages-simple.test.mjs`
Expected: FAIL.

- [ ] **Step 3: Implement pages and wire catalog/loader/search**

Implement pages following design section 4 using existing components (`Card`, `SettingRow`, `SettingsSlider`, `SettingStepper`, `SettingDropdown` options `{value,label}`, `M3Switch`, `SettingTextField`); bind scoped controls to `cfg` and `scopePath:"section.key"`; `resetPage()` restores global `Config.*` from `Defaults.*` (all keys present); insert catalog entries with icons/keywords and `perScreen: true`; add loader cases; add search entries for pages and controls (titles/descriptions matching keys). For wallpaper-engine keys apply the concurrency rule from Global Constraints (inspect tree; if `WallpaperTransition.js` and engine files present, add the two scoped rows; otherwise skip and note in report/ledger).

- [ ] **Step 4: Verify and commit**

Run: `node --test tests/js/settings-pages-simple.test.mjs && node --test tests/js && tests/qml-smoke.sh`
Expected: PASS, clean logs.
```bash
git add quickshell/modules/settings/pages/BackgroundPage.qml quickshell/modules/settings/pages/SidebarPage.qml quickshell/modules/settings/pages/OsdPage.qml quickshell/modules/settings/SettingsPages.js quickshell/modules/settings/SettingsPageLoader.qml quickshell/modules/settings/SettingsSearch.js tests/js/settings-pages-simple.test.mjs
git commit -m "Add background, sidebar and OSD settings pages"
```

---

### Task 9: Session, Apps, Language & Region pages and About system info

**Files:**
- Create: `quickshell/modules/settings/pages/SessionPage.qml`
- Create: `quickshell/modules/settings/pages/AppsPage.qml`
- Create: `quickshell/modules/settings/pages/LanguageRegionPage.qml`
- Modify: `quickshell/modules/settings/pages/AboutPage.qml`
- Modify: `SettingsPages.js`, `SettingsPageLoader.qml`, `SettingsSearch.js`, `SettingsDefaults.js` (verify defaults)
- Test: `tests/js/settings-pages-system.test.mjs`

**Interfaces:**
- Consumes: `SettingsScope.config`, `SettingRow` scope props, `StringListEditor` (Task 6), `SettingsEditor` pure helpers, `Defaults.session`/`general`/`services`, `SystemInfo` service read-only fields, `Units.js` accepted values, `Lyrics.qml` backend names (`auto`, `local`, `lrclib`, `netease` — verify in implementation).
- Produces pages:
  - `"session"` (`section: "Shell"`, `perScreen: true`): behaviour `session.enabled`, `dragThreshold` 0–200 px, `vimKeybinds`; icons card four text fields `session.icons.logout/shutdown/hibernate/reboot`; commands card four `StringListEditor`s `session.commands.logout/shutdown/hibernate/reboot` (argv tokens); GIF card scoped `paths.sessionGif` text field + `general.sessionGifSpeed` slider/stepper (0.1–2 step 0.05); resetPage restores global Defaults.
  - `"apps"` (`section: "Features"`, global-only `perScreen: false`): default apps card four `StringListEditor`s `general.apps.terminal/audio/playback/explorer` (global `Config`, `resetPage` defaults); bar logo card `general.logo` path text field (with preview/browse if simple; at least text field + reset). Includes note that default app lists are argv commands.
  - `"language"` (`section: "System"`, `perScreen: false`): Language card with disabled row "UI language: English only" (does not write `general.language`); Units & time card dropdowns `services.weatherUnits` (`auto`/`celsius`/`fahrenheit`/`kelvin`), `services.dataUnits` (`binary`/`decimal`), `services.clockFormat` (`auto`/`twelveHour`/`twentyFourHour`) using `Config` global; note unwired `sensorUnits`/`gpuType` intentionally not exposed.
  - AboutPage: add read-only "System information" card with `SystemInfo.hostName`, `osName`/`osId`, `userName` (existing version/deps/credits kept; no new process unless using existing service). (If `SystemInfo` fields empty until dashboard active, display `"--"` fallback; no crashing.)
  - Add catalog entries (`session` in Shell after notifications, `apps` in Features after files, `language` in System before services), loader cases, search entries; defaults verified present (`Defaults.session`, `Defaults.general.apps`, `Defaults.services.weatherUnits/dataUnits/clockFormat`).

- [ ] **Step 1: Write failing static test**

`tests/js/settings-pages-system.test.mjs` asserts catalog entries/ids/perScreen/order, loader mappings, resetPage functions using `Defaults.*`, SessionPage scoped rows for all `session.*` and `paths.sessionGif`/`general.sessionGifSpeed`, four command `StringListEditor`s, icon fields; AppsPage four app list editors + `general.logo` + no scoped `cfg`; LanguageRegionPage dropdowns for `services.weatherUnits`/`dataUnits`/`clockFormat` and no write to `general.language`/`sensorUnits`/`gpuType`; AboutPage references `SystemInfo` fields and keeps existing cards; search entries exist; files ≤300 lines.

- [ ] **Step 2: Run test to verify failure**

Run: `node --test tests/js/settings-pages-system.test.mjs`
Expected: FAIL.

- [ ] **Step 3: Implement pages and wire**

Implement as specified with global `Config` for global-only pages and `cfg` for session scoped rows; `StringListEditor` bindings: `value: SettingsScope.config.session.commands.logout` (or `Config.general.apps.terminal`) and `onEdited: list => target = list`; ensure empty list handling; icons/commands/text fields reset with defaults. Insert catalog/loader/search entries and ensure defaults exist. Use Material tokens/components, no QtQuick.Controls popups.

- [ ] **Step 4: Verify and commit**

Run: `node --test tests/js/settings-pages-system.test.mjs && node --test tests/js && tests/qml-smoke.sh`
Expected: PASS, clean logs.
```bash
git add quickshell/modules/settings/pages/SessionPage.qml quickshell/modules/settings/pages/AppsPage.qml quickshell/modules/settings/pages/LanguageRegionPage.qml quickshell/modules/settings/pages/AboutPage.qml quickshell/modules/settings/SettingsPages.js quickshell/modules/settings/SettingsPageLoader.qml quickshell/modules/settings/SettingsSearch.js tests/js/settings-pages-system.test.mjs
git commit -m "Add session, apps and language settings pages"
```

---

### Task 10: Power page with idle and battery editors

**Files:**
- Create: `quickshell/modules/settings/pages/PowerPage.qml`
- Create: `quickshell/modules/settings/editors/IdleTimeoutsEditor.qml`
- Create: `quickshell/modules/settings/editors/BatteryWarnLevelsEditor.qml`
- Modify: `SettingsPages.js`, `SettingsPageLoader.qml`, `SettingsSearch.js`
- Test: `tests/js/power-page.test.mjs`

**Interfaces:**
- Consumes: `SettingsEditors.asArray`/`clampNumber`, `SettingRow`, `SettingsSlider`/`SettingsStepper`/`SettingsTextField`/`M3Switch`/`IconButton`/`PillButton`, `Defaults.general.idle/battery`.
- Produces:
  - `"power"` (`section: "System"`, `perScreen: false`): Idle card (`general.idle.inhibitWhenAudio`, `inhibitWhenCharging`, `lockBeforeSleep` switches + `IdleTimeoutsEditor` for `general.idle.timeouts`); Battery card (`general.battery.criticalLevel` stepper 0–100 + `BatteryWarnLevelsEditor` for `general.battery.warnLevels`); `resetPage()` restores `Defaults.general.idle`/`battery`.
  - `IdleTimeoutsEditor { property var value: []; signal edited(list) }`: rows per timeout object with fields `enabled` switch, `timeout` stepper (seconds ≥0), `idleAction` and `returnAction` text fields (support string or argv array: display string as-is; arrays as newline/comma-joined tokens and preserve array if original was array; simple `ActionField` helper function), `inhibitWhenAudio`/`inhibitWhenCharging`/`respectInhibitors` switches; add row defaults `{enabled:true, timeout:300, idleAction:"dpms off", returnAction:null, inhibitWhenAudio:false, inhibitWhenCharging:false, respectInhibitors:true}`; remove; emits fresh array. Defaults/empty handling no throw.
  - `BatteryWarnLevelsEditor { property var value: []; signal edited(list) }`: rows per `{level,title,message,icon,critical}` with stepper 1–100, text fields, switch; add row defaults `{level:15,title:"Low battery",message:"",icon:"battery_android_frame_2",critical:false}`; remove; emits fresh array.
  - Add catalog entry/loader/search entries; defaults already in `Defaults.general`.

- [ ] **Step 1: Write failing static/contract test**

`tests/js/power-page.test.mjs` asserts catalog/loader/search wiring, PowerPage covers all idle/battery keys and both editors, resetPage uses `Defaults.general.idle`/`battery`; editors expose `value`/`edited`, use `asArray`/`clampNumber`/`toArray`, include all timeout/warn fields, add defaults, remove rows, never mutate input arrays (fresh arrays), don't write on invalid numeric (clamped via `clampNumber`); files ≤300 lines.

- [ ] **Step 2: Run test to verify failure**

Run: `node --test tests/js/power-page.test.mjs`
Expected: FAIL.

- [ ] **Step 3: Implement pages/editors and wire**

Implement editors with local `rows` array copied from `value` via `SettingsEditors.asArray` and helper `commit()` emitting deep-ish fresh array copies; edit fields update row copy and emit; use `SettingTextField` for text/action fields, `SettingsStepper` for timeout/level, `M3Switch` for booleans, `IconButton` remove; `idleAction`/`returnAction` editing helper: if original value was array parse input split by commas/newlines trimming whitespace (preserve array), else store string; `returnAction` empty string stores `null`? Keep consistent: empty string → `null` if original null else `""`; document in code comment. PowerPage `resetPage()` assigns `Defaults.general.idle`/`battery` copies (deep clone via `JSON.parse(JSON.stringify(...))` to avoid shared mutation). Wire catalog/loader/search. Keep files ≤300 lines. Verify no new QML errors with qml-smoke (pages load only when opened but static test protects; optionally add temporary local test? no).

- [ ] **Step 4: Verify and commit**

Run: `node --test tests/js/power-page.test.mjs tests/js/settings-editors.test.mjs && node --test tests/js && tests/qml-smoke.sh`
Expected: PASS, clean logs.
```bash
git add quickshell/modules/settings/pages/PowerPage.qml quickshell/modules/settings/editors/IdleTimeoutsEditor.qml quickshell/modules/settings/editors/BatteryWarnLevelsEditor.qml quickshell/modules/settings/SettingsPages.js quickshell/modules/settings/SettingsPageLoader.qml quickshell/modules/settings/SettingsSearch.js tests/js/power-page.test.mjs
git commit -m "Add power settings page and idle/battery editors"
```

---

### Task 11: Utilities page — general, cards, quick toggles, status toasts

**Files:**
- Create: `quickshell/modules/settings/pages/UtilitiesPage.qml`
- Create: `quickshell/modules/settings/pages/utilities/UtilitiesGeneralCard.qml`, `UtilitiesQuickTogglesCard.qml`, `UtilitiesToastsCard.qml` (plus later Task 12 adds `UtilitiesVpnCard.qml`/`UtilitiesGameModeCard.qml`)
- Create: `quickshell/modules/settings/editors/QuickTogglesEditor.qml`
- Modify: `SettingsPages.js`, `SettingsPageLoader.qml`, `SettingsSearch.js`
- Test: `tests/js/utilities-page.test.mjs`

**Interfaces:**
- Consumes: scope config `cfg: SettingsScope.config`, global `Config` for global-only rows (`utilities.toasts`), `SettingRow scopePath`, `Defaults.utilities`, `configList` helpers (`SettingsEditors.asArray`), `Chip`/`M3Switch`/`SettingsSlider`/`SettingsStepper`/`SettingDropdown`/`SettingTextField`.
- Produces:
  - `"utilities"` (`section: "Shell"`, after `sidebar`, `perScreen: true`): cards for General (`utilities.enabled`, `utilities.showOnHover`, `utilities.maxToasts` 1–10; cards switches `utilities.cards.keepAwake`/`recorder`/`quickToggles`), Quick toggles (`QuickTogglesEditor` value from scoped `cfg.utilities.quickToggles` or `SettingsEditors.asArray(Config.utilities.quickToggles)` -> onEdited writes `cfg.utilities.quickToggles = list`; wait `utilities.quickToggles` is per-monitor per slice 6; use `SettingsScope.config.utilities.quickToggles`), Status toasts (`utilities.toasts.fullscreen` dropdown `off`/`important`/`all`; 12 event flags switches; rows global-only with `scopePath` strings `utilities.toasts.*` and bound to global `Config.utilities.toasts.*`; in monitor scope SettingRow locks them; note global-only).
  - `QuickTogglesEditor { property var value: []; signal edited(list) }`: known definitions `[{id:"wifi",icon:"wifi",label:"Wi-Fi"}, {id:"bluetooth",icon:"bluetooth",label:"Bluetooth"}, {id:"mic",icon:"mic",label:"Microphone"}, {id:"settings",icon:"settings",label:"Settings"}, {id:"gameMode",icon:"gamepad",label:"Game mode"}, {id:"wallpaperPlaying",icon:"smart_display",label:"Wallpaper playback"}, {id:"dnd",icon:"notifications_off",label:"Do not disturb"}, {id:"vpn",icon:"vpn_key",label:"VPN"}]`; builds ordered rows preserving unknown entries from input after known rows; each row has up/down reorder icon buttons (disabled at ends), label/icon, `M3Switch` enabled; add/remove none needed (all 8 always represented; if an id missing in input include default enabled false? Better merge input entries into known order with defaults `{id, enabled:false}` for absent, preserving unknown entries at end with their enabled; emits fresh `{id, enabled}` array on toggle/reorder). Tests static/pure? Could use `SettingsEditors.mergeQuickToggles(value)` pure helper added to Task 6? Task 6 already done earlier plan; can't reference later. Could define pure functions in `SettingsEditors.js` in this task too (modify/append functions with tests). Yes Task 11 may extend `SettingsEditors.js` with `normalizeQuickToggles(value)` and test in `utilities-page.test.mjs` or `settings-editors.test.mjs` (we can load helper functions). Interface add `SettingsEditors.normalizeQuickToggles(value) -> array` (known order/merge/defaults/enabled/unknown entries), test.
  - `UtilitiesToastsCard` event flag labels/keys exactly 12; `fullscreen` options off/important/all; row `scopePath: "utilities.toasts.<key>"` bound to global `Config.utilities.toasts.<key>`.
  - Catalog/loader/search entries; `resetPage()` restores `Defaults.utilities` relevant fields (for global-only rows) and for global `Config.utilities.quickToggles`? Since page reset only Global, reset all utilities fields from defaults including cards/showOnHover/maxToasts/enabled/quickToggles/toasts flags/fullscreen (not vpn/gameMode maybe preserve or reset? `Defaults.utilities` includes defaults; resetPage can reset all utilities keys and leave provider arrays? Spec says per-page reset restores defaults; reset `utilities.*` scalar/cards/quickToggles/toasts flags/fullscreen; VPN/gameMode cards added Task 12 reset too; coordinate Task 12 modifies resetPage to include vpn/gameMode defaults).

- [ ] **Step 1: Write failing static/contract test**

`tests/js/utilities-page.test.mjs` asserts catalog/loader/search wiring; page/cards scope bindings for `utilities.enabled/showOnHover/maxToasts/cards.*/quickToggles`, `UtilitiesToastsCard` all 12 flags + fullscreen options global `Config.utilities.toasts.*` with scopePath; QuickTogglesEditor known 8 IDs/icons/labels, up/down reorder, switches, `normalizeQuickToggles` behavior (pure test: known reorder/merge defaults, enabled false, unknown preserved at end, fresh arrays, null → all 8 disabled? define default enabled false or true? Use defaults from `SettingsEditors.normalizeQuickToggles`: missing known entries appended with `enabled: false`? Config default all true except vpn false; editor should display all 8 enabled state from input; if missing, default `false` except none? Plan specify missing known -> `enabled: false` so editor shows off; tests pin), static check no direct `cfg.utilities.toasts` writes (global-only); files ≤300 lines.
- [ ] **Step 2: Run test to verify failure**

Run: `node --test tests/js/utilities-page.test.mjs`
Expected: FAIL.

- [ ] **Step 3: Implement cards/editor/page, add pure helper test, wire catalog/loader/search**

Implement `SettingsEditors.normalizeQuickToggles(value)` in `SettingsEditors.js` with known list order and unknown preservation; tests load via `loadQmlLibrary` (update `tests/js/utilities-page.test.mjs` or `settings-editors.test.mjs`). Implement cards/pages/editor; `UtilitiesPage` ColumnLayout includes General, QuickToggles, Toasts cards (Task 12 inserts VPN/GameMode cards); `resetPage()` sets `Config.utilities.enabled/showOnHover/maxToasts/cards.*` to defaults, resets `utilities.quickToggles` to cloned default list, resets `utilities.toasts` flags/fullscreen to defaults. Insert catalog/loader/search entries. Keep files ≤300 lines (split card files if needed).

- [ ] **Step 4: Verify and commit**

Run: `node --test tests/js/utilities-page.test.mjs && node --test tests/js && tests/qml-smoke.sh`
Expected: PASS, clean logs.
```bash
git add quickshell/modules/settings/pages/UtilitiesPage.qml quickshell/modules/settings/pages/utilities/UtilitiesGeneralCard.qml quickshell/modules/settings/pages/utilities/UtilitiesQuickTogglesCard.qml quickshell/modules/settings/pages/utilities/UtilitiesToastsCard.qml quickshell/modules/settings/editors/QuickTogglesEditor.qml quickshell/modules/settings/SettingsEditors.js quickshell/modules/settings/SettingsPages.js quickshell/modules/settings/SettingsPageLoader.qml quickshell/modules/settings/SettingsSearch.js tests/js/utilities-page.test.mjs
git commit -m "Add utilities settings page general cards and quick toggles editor"
```

---

### Task 12: Utilities page — VPN providers and game-mode options

**Files:**
- Create: `quickshell/modules/settings/pages/utilities/UtilitiesVpnCard.qml`
- Create: `quickshell/modules/settings/pages/utilities/UtilitiesGameModeCard.qml`
- Create: `quickshell/modules/settings/editors/VpnProvidersEditor.qml`
- Create: `quickshell/modules/settings/editors/GameModeOptionsEditor.qml`
- Modify: `quickshell/modules/settings/pages/UtilitiesPage.qml`, `SettingsSearch.js`, `SettingsEditors.js` (helpers if needed)
- Test: `tests/js/utilities-page-editors.test.mjs`

**Interfaces:**
- Consumes: global `Config.utilities.vpn.*`/`utilities.gameMode.options` (global-only per slice 6), `Defaults.utilities.vpn/gameMode`, `SettingsEditors.asArray`/`parseCommandTokens`/`formatCommandTokens` (added in this task), `StringListEditor`/text fields/steppers/switch/icon remove.
- Produces:
  - `SettingsEditors.parseCommandTokens(text) -> string[]` and `SettingsEditors.formatCommandTokens(list) -> string`: shell-like token parsing with single/double quote grouping (`wg-quick up "my iface"` → `["wg-quick","up","my iface"]`; empty/unterminated quote falls back safely without throwing); format joins tokens with quotes around tokens containing spaces/quotes. `SettingsEditors.parseOptionValue(text) -> number|boolean|string`: trimmed finite numeric → Number, `"true"`/`"false"` → boolean, otherwise string.
  - `UtilitiesVpnCard`: global-only rows `utilities.vpn.enabled`, provider selector for `utilities.vpn.selectedProvider` (dropdown/selector from provider entries: id/displayName/name, include `""`/None option) bound global `Config`, `VpnProvidersEditor` value `Config.utilities.vpn.providers` with `edited: list => Config.utilities.vpn.providers = list`; note global-only.
  - `VpnProvidersEditor { property var value: []; signal edited(list) }`: rows for provider objects fields `id` (read-only/generated via `Vpn.generateId()` if available or `"vpn-"+Date.now().toString(36)`), `name`, `displayName`, `interface`, `connectCmd` and `disconnectCmd` text fields formatted with `formatCommandTokens` and committed with `parseCommandTokens`; add row defaults `{ id: generated, name: "custom", displayName: "", interface: "", connectCmd: [], disconnectCmd: [] }`; remove; emits fresh array cloning rows (preserve unknown extra provider fields on existing rows).
  - `UtilitiesGameModeCard`: global-only `GameModeOptionsEditor` value `Config.utilities.gameMode.options` map; edited writes new object `Config.utilities.gameMode.options = map`; resetPage in UtilitiesPage extended to reset `utilities.vpn.enabled/selectedProvider/providers` and `utilities.gameMode.options` to defaults.
  - `GameModeOptionsEditor { property var value: ({}); signal edited(map) }`: rows for each key/value: key text field, value text field parsed with `parseOptionValue` (`"0"`→0, `"1.5"`→1.5, `"true"`→true, else string), remove row; add row default key `""` value `"0"`; empty keys are not committed; renaming to an existing duplicate key keeps the old key (ignored rename); emits fresh object.
  - Extend `UtilitiesPage` resetPage for VPN/gameMode; insert cards into UtilitiesPage layout; add search entries.
  - Pure helper tests for `parseCommandTokens`/`formatCommandTokens`/`parseOptionValue` in `settings-editors.test.mjs`; static tests for editors/cards.

- [ ] **Step 1: Write failing tests**

Extend pure tests `tests/js/settings-editors.test.mjs` with `parseCommandTokens` quoted/paths/empty/unmatched fallback, `formatCommandTokens` round-trip, `parseOptionValue("0") === 0`, `"1.5" === 1.5`, `"true" === true`, `"false" === false`, other text stays string. `tests/js/utilities-page-editors.test.mjs` static asserts UtilitiesPage includes VPN + GameMode cards, resetPage resets vpn/gameMode defaults, cards bind global `Config.utilities.vpn.*`/`gameMode.options` (no cfg), Vpn card has enabled/selectedProvider/provider editor, providers editor fields id/name/displayName/interface/connectCmd/disconnectCmd/add/remove/emits fresh arrays, GameModeOptionsEditor key/value/add/remove emits fresh object, search entries exist, files ≤300 lines.

- [ ] **Step 2: Run tests to verify failure**

Run: `node --test tests/js/settings-editors.test.mjs tests/js/utilities-page-editors.test.mjs`
Expected: FAIL.

- [ ] **Step 3: Implement editors/cards, extend helpers and page**

Add `parseCommandTokens`/`formatCommandTokens`/`parseOptionValue` to `SettingsEditors.js` and tests. Implement `VpnProvidersEditor` and `GameModeOptionsEditor` with local row state synced from `value` (`asArray`/plain object), edit updates copies and emits fresh arrays/objects; add/remove row buttons; validation: provider id fallback generated when empty, commands parsed via `parseCommandTokens`/format `formatCommandTokens`, game mode keys trimmed, empty key rows skipped on commit, duplicate rename ignored (keeps old key). Cards use `SettingRow` with scopePath global-only paths (locked in monitor scope) and bind global `Config`; add table/rows; Vendor card select `selectedProvider` with options; default empty None. Extend `UtilitiesPage.resetPage()` to reset vpn/gameMode fields from Defaults; insert cards into ColumnLayout; add search entries. Keep files ≤300 lines.

- [ ] **Step 4: Verify and commit**

Run: `node --test tests/js/settings-editors.test.mjs tests/js/utilities-page-editors.test.mjs tests/js/utilities-page.test.mjs && node --test tests/js && tests/qml-smoke.sh`
Expected: PASS, clean logs.
```bash
git add quickshell/modules/settings/pages/utilities/UtilitiesVpnCard.qml quickshell/modules/settings/pages/utilities/UtilitiesGameModeCard.qml quickshell/modules/settings/editors/VpnProvidersEditor.qml quickshell/modules/settings/editors/GameModeOptionsEditor.qml quickshell/modules/settings/pages/UtilitiesPage.qml quickshell/modules/settings/SettingsEditors.js quickshell/modules/settings/SettingsSearch.js tests/js/settings-editors.test.mjs tests/js/utilities-page-editors.test.mjs
git commit -m "Add VPN and game mode editors to utilities settings"
```

---

### Task 13: Notifications page expansion and scope

**Files:**
- Modify: `quickshell/modules/settings/pages/NotificationsPage.qml` (split cards under `pages/notifications/` if >300 lines: `NotificationToastCard.qml`, `NotificationPolicyCard.qml`, `NotificationGroupingCard.qml`)
- Modify: `SettingsPages.js` (`perScreen: true`), `SettingsSearch.js`
- Test: `tests/js/notifications-page.test.mjs`

**Interfaces:**
- Consumes: `SettingsScope.config` (`cfg`), `SettingRow scopePath`, `SettingDropdown`/`SettingsSlider`/`SettingsStepper`/`M3Switch`, `Defaults.notifications`.
- Produces:
  - Expanded Notifications page covering all keys: global-only rows `notifications.timeoutMs` (existing), `doNotDisturb` (existing), `expire`, `fullscreen` (`on`/`off`), `fullscreenExpireTimeout` (ms), `actionOnClick` bound global `Config` with scopePath (locked in monitor scope); scoped rows using `cfg`: `position` (4 corners), `clearThreshold` 0–1, `expandThreshold` px, `groupPreviewNum` 1–10, `openExpanded`. Existing explanatory subtitles kept/extended; `resetPage()` restores all `Defaults.notifications` fields via Config; add search entries for new controls. (Task 8 already adds `paths.noNotifsPic` on Sidebar page, so not here.)

- [ ] **Step 1: Write failing static test**

`tests/js/notifications-page.test.mjs` asserts catalog `notifications` perScreen true, all notification keys covered (existing + new), global-only rows bound global `Config`/scopePath, scoped rows use `cfg` with scopePath, fullscreen options on/off, thresholds/groupPreview ranges, resetPage resets all defaults, search entries include expire/fullscreen/grouping/action-on-click, files ≤300 lines.

- [ ] **Step 2: Run test to verify failure**

Run: `node --test tests/js/notifications-page.test.mjs`
Expected: FAIL.

- [ ] **Step 3: Implement split/expanded page and wiring**

Refactor existing NotificationsPage into card components (toast position/timeout/DND; policies; grouping/gestures); bind scoped controls via `cfg` (`readonly property var cfg: SettingsScope.config`) and `SettingRow scopePath`; keep global rows on `Config` with scopePath; use `SettingsScope.isScreen` lock automatically via SettingRow; resetPage restores all keys (deep copies not needed primitives); update catalog perScreen and search entries. Ensure files ≤300 lines.

- [ ] **Step 4: Verify and commit**

Run: `node --test tests/js/notifications-page.test.mjs && node --test tests/js && tests/qml-smoke.sh`
Expected: PASS, clean logs.
```bash
git add quickshell/modules/settings/pages/NotificationsPage.qml quickshell/modules/settings/pages/notifications quickshell/modules/settings/SettingsPages.js quickshell/modules/settings/SettingsSearch.js tests/js/notifications-page.test.mjs
git commit -m "Expand notifications settings page with policy and grouping"
```

---

### Task 14: Launcher page split, scope and app/opening settings

**Files:**
- Create `quickshell/modules/settings/pages/launcher/LauncherOpeningCard.qml`, `LauncherResultsCard.qml`, `LauncherAppLibraryCard.qml`, `LauncherPrefixesCard.qml`, `LauncherWallpaperCard.qml`
- Modify `quickshell/modules/settings/pages/LauncherPage.qml` (container; keep `resetPage()`, add new keys; split existing file)
- Modify `SettingsPages.js` (`perScreen: true`), `SettingsSearch.js`
- Test: `tests/js/launcher-page.test.mjs`

**Interfaces:**
- Consumes: `SettingsScope.config` (`cfg`), `SettingRow scopePath`, `SettingsSlider`/`SettingsStepper`/`SettingsDropdown`/`SettingTextField`/`M3Switch`/`StringListEditor` (Task 6), `Defaults.launcher`, existing launcher wallpaper folder picker logic.
- Produces:
  - Launcher cards covering all launcher keys (functionality existing results/chips/prefixes/wallpaper folder/columns/rows/aspect/palette preview kept): Opening/behaviour card scoped rows `launcher.enabled`, `showOnHover`, `dragThreshold`; global-only rows `specialPrefix`, `enableDangerousActions`, `vimKeybinds` bound global `Config` with scopePath (locked in monitor scope). App library card global-only `StringListEditor`s `launcher.favouriteApps`, `launcher.hiddenApps` and `launcher.useFuzzy.apps/actions/schemes/variants/wallpapers` switches (scopePath). Wallpaper card keeps existing scoped? Note slice6 global-only `launcher.wallpapers.dir` vs per-monitor columns/rows/aspect/showPalettePreview: `dir` bound global Config scopePath; columns/rows/aspect/showPalettePreview bound `cfg` (scoped). Results card `launcher.maxResults` scoped; Prefixes card `prefixes.actions/calc/emoji` global-only bound Config scopePath. (Actions card `launcher.actions` added Task 15; leave space/insert card in container then.)
  - `resetPage()` resets all launcher defaults (including `actions`? Task 15 includes actions reset empty/default). Existing `Defaults.launcher` includes most keys; verify `enabled/showOnHover/dragThreshold/vimKeybinds/maxWallpapers?` maxWallpapers inert excluded; specialPrefix/enableDangerousActions/favouriteApps/hiddenApps/useFuzzy/actions).

- [ ] **Step 1: Write failing static test**

`tests/js/launcher-page.test.mjs` asserts catalog `launcher` perScreen true; LauncherPage container includes cards; each card imports/uses `cfg` where scoped and global `Config` where global-only per slice-6 table; every listed key appears with `scopePath`/binding; `useFuzzy` all 5 switches; favourite/hidden use `StringListEditor`; wallpaper dir/columns/rows/aspect/palette preview preserved with correct scope split; resetPage resets all launcher defaults; files ≤300 lines; search entries exist for new controls.

- [ ] **Step 2: Run test to verify failure**

Run: `node --test tests/js/launcher-page.test.mjs`
Expected: FAIL.

- [ ] **Step 3: Implement split cards and wire**

Move existing LauncherPage sections into card components, preserving existing behavior and `FilePicker` wiring; bind new scoped/global rows per contract with `SettingRow scopePath`; use single `cfg: SettingsScope.config` in scoped cards; global-only cards bind `SettingsScope.config`? Global-only rows bound global `Config` (in Global scope same; locked in monitor scope by SettingRow). `resetPage()` in LauncherPage resets all relevant Config.launcher defaults (`JSON` clone for arrays if needed); update catalog metadata (`perScreen: true`, keywords) and search entries. Keep every file ≤300 lines.

- [ ] **Step 4: Verify and commit**

Run: `node --test tests/js/launcher-page.test.mjs && node --test tests/js && tests/qml-smoke.sh`
Expected: PASS, clean logs.
```bash
git add quickshell/modules/settings/pages/LauncherPage.qml quickshell/modules/settings/pages/launcher quickshell/modules/settings/SettingsPages.js quickshell/modules/settings/SettingsSearch.js tests/js/launcher-page.test.mjs
git commit -m "Split launcher settings and add scope plus app library controls"
```

---

### Task 15: Launcher actions editor

**Files:**
- Create: `quickshell/modules/settings/editors/LauncherActionsEditor.qml`
- Create: `quickshell/modules/settings/pages/launcher/LauncherActionsCard.qml`
- Modify: `quickshell/modules/settings/pages/LauncherPage.qml`, `SettingsEditors.js` (add `normalizeLauncherActions`? optional pure helper), `SettingsSearch.js`
- Test: `tests/js/launcher-actions-editor.test.mjs`

**Interfaces:**
- Consumes: `SettingsEditors.asArray`/`parseCommandTokens`/`formatCommandTokens`, `SettingTextField`/`M3Switch`/`SettingDropdown`/`IconButton`, `Defaults.launcher.actions`, `LauncherActions.js` field names (`name`, `icon`, `description`, `command` array, `enabled`, `dangerous`, optional `autocomplete`, optional `setMode`), global `Config.launcher.actions` (global-only per slice 6), `SettingRow` scopePath.
- Produces:
  - `LauncherActionsEditor { property var value: []; signal edited(list) }`: rows for action objects with fields `name`, `icon`, `description`, `command` text field (parsed via `parseCommandTokens`, formatted with `formatCommandTokens`), `enabled` switch, `dangerous` switch, `autocomplete` dropdown (`""` none / `calc` / `scheme` / `variant` / `wallpaper` matching `LauncherActions.js` supported autocomplete names — verify exact ids at implementation), `setMode` dropdown (`""` none / `light` / `dark`); add row defaults `{ name:"Custom action", icon:"bolt", description:"", command:[], enabled:true, dangerous:false }`; remove row; emits fresh array preserving optional fields only when non-empty valid; empty array means built-in defaults (card note "Empty list uses built-in default actions").
  - `LauncherActionsCard` global-only row/binding `Config.launcher.actions` + `LauncherActionsEditor`, reset button/list note; in monitor scope locked via SettingRow or card disabled with global-only badge; `LauncherPage.resetPage()` resets `Config.launcher.actions = Defaults.launcher.actions` (likely `[]` cloned).
  - Add search entries for launcher actions/custom action/autocomplete/setMode.

- [ ] **Step 1: Write failing test**

`tests/js/launcher-actions-editor.test.mjs` asserts editor props/signal, all field bindings and option values (`calc/scheme/variant/wallpaper`, `light/dark`), command parsing via `SettingsEditors.parseCommandTokens`/`formatCommandTokens`, add default/remove/emit fresh copies, card binds global `Config.launcher.actions` (not `cfg`), LauncherPage includes card + resets actions, search entries, files ≤300 lines. Add pure helper tests if any helper added.

- [ ] **Step 2: Run test to verify failure**

Run: `node --test tests/js/launcher-actions-editor.test.mjs`
Expected: FAIL.

- [ ] **Step 3: Implement editor/card, integrate page and search**

Implement `LauncherActionsEditor` with local rows array copies; edits update field on copy; command text commit via parse/format only when parse result valid (our parse always returns array; empty -> `[]`); autocomplete/setMode dropdowns use options; omit keys when empty; emit deep-cloned rows (JSON clone or map copy). `LauncherActionsCard` uses `SettingRow`/card with description and note; binds global `Config.launcher.actions = list`; `LauncherPage` adds card and resets actions; add search entries. Ensure `LauncherActions.js` actual identifiers are checked before implementing option values; if names differ, adapt and note ruling.

- [ ] **Step 4: Verify and commit**

Run: `node --test tests/js/launcher-actions-editor.test.mjs tests/js/launcher-page.test.mjs && node --test tests/js && tests/qml-smoke.sh`
Expected: PASS, clean logs.
```bash
git add quickshell/modules/settings/editors/LauncherActionsEditor.qml quickshell/modules/settings/pages/launcher/LauncherActionsCard.qml quickshell/modules/settings/pages/LauncherPage.qml quickshell/modules/settings/SettingsSearch.js tests/js/launcher-actions-editor.test.mjs
git commit -m "Add launcher actions editor"
```

---

### Task 16: Dashboard page split, scope and expanded settings

**Files:**
- Create `quickshell/modules/settings/pages/dashboard/DashboardGeneralCard.qml`, `DashboardWeatherCard.qml`, `DashboardResourcesCard.qml`, `DashboardPerformanceCard.qml`, `DashboardMediaCard.qml`
- Modify `quickshell/modules/settings/pages/DashboardPage.qml`, `SettingsPages.js` (`perScreen: true`), `SettingsSearch.js`
- Test: `tests/js/dashboard-page.test.mjs`

**Interfaces:**
- Consumes: `SettingsScope.config` (`cfg`), `SettingRow scopePath`, existing weather location/geocode fields logic (preserve behavior), `SettingsSlider`/`SettingsStepper`/`SettingDropdown`/`SettingTextField`/`M3Switch`/`Chip`, `Defaults.dashboard`.
- Produces:
  - Cards covering all dashboard keys with split documented in design: General card scoped `dashboard.enabled`, `openOnHover`, `showOnHover`, `dragThreshold`, tabs `showDashboard/showMedia/showPerformance/showWeather`, `showClockSeconds`, global-only `dashboard.mediaUpdateInterval` row bound Config scopePath; Weather card keeps existing weather fields (`dashboard.weather.enabled/city/lat/lon/unit/refreshMin` global-only bound Config scopePath) and adds global-only `services.weatherLocation` text-field row "Location override" with precedence description; Resources card scoped `resources.show` multi chips (`cpu`/`ram`/`storage`), `resources.sparklines`, `resources.barModule`, global-only `resources.intervalMs` bound Config scopePath; Performance card scoped all six `performance.*` switches; Media card scoped `paths.mediaGif` path field and `general.mediaGifSpeedAdjustment` slider/stepper (0.5–5? choose 1–1000 ms? value default 300 used as divisor bpm/max(1,speed adjustment) so range 50–2000 step 10 or 0.5–5? Keep numeric ms-ish: 50–2000 step 10; design didn't pin range; choose 50–2000 step 10 and label speed adjustment), note `paths.sessionGif` on Session; `resetPage()` restores all dashboard defaults (global and, when Global scope, scoped values global; page reset only Global).
  - Update catalog metadata/perScreen and search entries for new controls (showOnHover/dragThreshold/media interval/GIF/weather override/scope tabs etc.).

- [ ] **Step 1: Write failing static test**

`tests/js/dashboard-page.test.mjs` asserts catalog `dashboard` perScreen true; DashboardPage includes five cards; all keys present with scope split (`cfg` for scoped, global `Config` for global-only rows with scopePath); `resources.show` chips for cpu/ram/storage; weatherLocation override row sets `Config.services.weatherLocation` with description of precedence; media GIF path/speed fields; resetPage resets all defaults; files ≤300 lines; search entries exist for new controls.

- [ ] **Step 2: Run test to verify failure**

Run: `node --test tests/js/dashboard-page.test.mjs`
Expected: FAIL.

- [ ] **Step 3: Implement split cards, scope wiring, catalog/search**

Move existing DashboardPage sections into card files preserving weather geocoding/location UI behavior and resources/performance existing controls; add new rows with correct scope bindings/SettingRow scopePath; convert existing scoped controls to `cfg`; resetPage resets all `Defaults.dashboard` keys incl weather nested objects, resources, performance, general and (manual list) `services.weatherLocation`? Wait `services.weatherLocation` global-only added to dashboard page reset? `resetPage` should reset pages' controls to defaults? There is no `Defaults.services.weatherLocation`? `Defaults.services` has weatherLocation: "" yes. Include resetting `Config.services.weatherLocation = Defaults.services.weatherLocation` in DashboardPage.resetPage and `Config.general.mediaGifSpeedAdjustment = Defaults.general.mediaGifSpeedAdjustment` and `Config.paths.mediaGif = Defaults.paths.mediaGif`; note Defaults.paths exists. Ensure `Defaults.dashboard` matches Config keys (it does). Wire loader unchanged, catalog metadata/search entries. Keep files ≤300 lines.

- [ ] **Step 4: Verify and commit**

Run: `node --test tests/js/dashboard-page.test.mjs && node --test tests/js && tests/qml-smoke.sh`
Expected: PASS, clean logs.
```bash
git add quickshell/modules/settings/pages/DashboardPage.qml quickshell/modules/settings/pages/dashboard quickshell/modules/settings/SettingsPages.js quickshell/modules/settings/SettingsSearch.js tests/js/dashboard-page.test.mjs
git commit -m "Split dashboard settings and add scope plus new controls"
```

---

### Task 17: Bar page split, scope and basic missing controls

**Files:**
- Create `quickshell/modules/settings/pages/bar/BarLayoutCard.qml`, `BarBehaviourCard.qml`, `BarModulesCard.qml`, `BarWorkspacesCard.qml`, `BarActiveWindowCard.qml`, `BarTrayCard.qml`, `BarClockCard.qml`, `BarStatusCard.qml`, `BarScrollCard.qml`, `BarPopoutsCard.qml` (split further if >300)
- Modify `quickshell/modules/settings/pages/BarPage.qml`, `SettingsPages.js` (`perScreen: true`), `SettingsSearch.js`
- Test: `tests/js/bar-page.test.mjs`

**Interfaces:**
- Consumes: `SettingsScope.config` (`cfg`), `SettingRow scopePath`, existing BarPage module/workspace/status reorder logic and `FilePicker`/edge preview components, `Defaults.bar`/`Defaults.appearance`, `SettingsEditors.asArray`/`clampNumber`, `SettingsSlider`/`SettingsStepper`/`SettingDropdown`/`SettingTextField`/`M3Switch`/`Chip`.
- Produces:
  - BarPage refactored into card components preserving all existing controls (edge preview, thickness/frame thickness, behavior, modules reorder/toggle, workspace style/count/indicators/occupied/unoccupied/per-monitor/show windows/max icons, active window, tray basics, clock, status icons reorder/toggle, scroll actions) and adding in this task: `appearance.frameRadius` scoped control in BarLayoutCard ("Bar & frame", 12–64 px step 1) beside `frameThickness`; `BarPopoutsCard` with `bar.popouts.activeWindow/tray/statusIcons` scoped rows; `bar.workspaces.showWindowsOnSpecialWorkspaces` scoped row (remaining advanced workspace/tray fields added Task 18); scope binding for per-monitor rows per slice-6 table (edge/thickness/frameThickness/frameRadius/autoHide/showOnHover/dragThreshold/modules/disabled/popouts/workspaces activeIndicator/activeTrail/occupiedBg/showUnoccupied/perMonitor/showWindows/maxWindowIcons/showWindowsOnSpecialWorkspaces/displayType/specialDisplayType/labels/capitalisation? labels are per-monitor per slice6? Spec says bar per-monitor except workspaceIcons/specialWorkspaceIcons/ignoredTags/windowIcons/iconSubs/hiddenIcons; labels/capitalisation are per-monitor; yes `bar.workspaces.*` all per-monitor except the icon lists/tags; `tray.background/recolour/compact` per-monitor, iconSubs/hiddenIcons global-only; clock/status/scroll/activeWindow all per-monitor; `appearance.frameThickness/frameRadius` per-monitor; statusIcons/statusDisabled? per-monitor; `bar.modules/disabled` per-monitor; check slice6 globalOnly list only workspace icon arrays/ignoredTags/tray iconSubs/hiddenIcons, so everything else per-monitor).
  - `resetPage()` resets all existing/default bar + appearance frame + missing fields from `Defaults`.
  - Update catalog metadata (`perScreen: true`, keywords/extended) and search entries for new controls (`frameRadius`, popouts, showWindowsOnSpecialWorkspaces). Tests assert all existing keys still present (regression guard), new keys/scopes, resetPage defaults, file sizes ≤300.

- [ ] **Step 1: Write failing static test**

`tests/js/bar-page.test.mjs` asserts catalog `bar` perScreen; BarPage container includes card components; existing keys present (edge/thickness/autoHide/showOnHover/dragThreshold/modules/disabled/workspaceStyle/workspaceCount/clockFormat/showDate/popouts/statusIcons/statusDisabled/scrollActions/tray basics/clock fields/activeWindow fields/workspaces fields); `appearance.frameThickness` and new `appearance.frameRadius` both scoped with scopePath; `bar.popouts.*` and `bar.workspaces.showWindowsOnSpecialWorkspaces` present scoped; correct `cfg` vs global scope split; resetPage resets bar/appearance.frame*/etc from Defaults; search entries exist; files ≤300 lines.

- [ ] **Step 2: Run test to verify failure**

Run: `node --test tests/js/bar-page.test.mjs`
Expected: FAIL.

- [ ] **Step 3: Implement split cards, add new basic controls, scope bindings, catalog/search**

Carefully move existing 736-line BarPage sections into card files (keeping existing `resetPage()` behavior plus new defaults). Use `readonly property var cfg: SettingsScope.config` and `SettingRow scopePath` for every row (global-only rows bound global `Config` with scopePath locked in monitor scope). Add `frameRadius` row in BarLayoutCard and popouts card and showWindowsOnSpecialWorkspaces row; update catalog entry and search entries; keep files ≤300 lines (further split e.g. workspace advanced fields later). Run smoke to ensure all existing Bar page bindings compile.

- [ ] **Step 4: Verify and commit**

Run: `node --test tests/js/bar-page.test.mjs && node --test tests/js && tests/qml-smoke.sh`
Expected: PASS, clean logs.
```bash
git add quickshell/modules/settings/pages/BarPage.qml quickshell/modules/settings/pages/bar quickshell/modules/settings/SettingsPages.js quickshell/modules/settings/SettingsSearch.js tests/js/bar-page.test.mjs
git commit -m "Split bar settings and add scope plus frame radius and popout controls"
```

---

### Task 18: Bar advanced workspace and tray editors

**Files:**
- Create `quickshell/modules/settings/editors/IconRuleListEditor.qml`
- Create `quickshell/modules/settings/editors/TrayIconSubsEditor.qml`
- Create `quickshell/modules/settings/pages/bar/BarWorkspaceAdvancedCard.qml` and `BarTrayAdvancedCard.qml` (or extend existing cards if within size)
- Modify `quickshell/modules/settings/pages/bar/BarWorkspacesCard.qml`/`BarTrayCard.qml`/`BarPage.qml` as needed, `SettingsSearch.js`
- Test: `tests/js/bar-editors.test.mjs`

**Interfaces:**
- Consumes: `SettingsEditors.asArray`, `StringListEditor`, `SettingTextField`/`SettingDropdown`/`IconButton`, global `Config.bar.workspaces.*`/`Config.bar.tray.*` for global-only keys, `SettingRow scopePath`, `Defaults.bar`.
- Produces:
  - `BarWorkspaceAdvancedCard`: `displayType` dropdown (`shapes`/`dots`/`icons`/`text`/`numbers` matching `WorkspaceFormat.resolveDisplayType` accepted values; check exact values), `specialDisplayType` dropdown (`shapes`/`dots`/`icons`/`text`/`numbers`), `label`/`occupiedLabel`/`activeLabel` text fields, `capitalisation` dropdown (`preserve`/`upper`/`lower`), global-only `ignoredTags` `StringListEditor`, `workspaceIcons`/`specialWorkspaceIcons`/`windowIcons` `IconRuleListEditor`s bound global `Config` with scopePath; scoped fields bound `cfg`.
  - `IconRuleListEditor { property var value: []; signal edited(list) }`: rows for icon rule objects consumed by `IconRules.matchIconRule`/workspace formatting: fields `name`, `regex`, `flags`, `icon`; add row defaults `{name:"",regex:"",flags:"",icon:"image"}`; remove; emits fresh array; at least one of name/regex/icon required? keep entries even partial? Better skip removal only user removes; tests static/contract; parse no numeric issues; preserve unknown fields? Clone full objects preserving fields + update fields.
  - `BarTrayAdvancedCard`: scoped `tray.background/recolour/compact` remain in basic card or moved; global-only new rows `StringListEditor` for `tray.hiddenIcons`, `TrayIconSubsEditor` for `tray.iconSubs` (schema inspect existing `Tray.qml`/`IconRules.js` for fields likely `{id,icon,image}`; use `{id, icon, image}` with text fields; add defaults `{id:"",icon:"",image:""}`, remove, emit fresh array; preserve unknown fields).
  - Update BarPage container to include new cards; resetPage includes global keys defaults; search entries for advanced fields/icon rules/tray subs/hidden icons; static tests for editors/cards/scopes/files ≤300; pure helper tests if new helpers.

- [ ] **Step 1: Write failing static/contract test**

`tests/js/bar-editors.test.mjs` asserts `IconRuleListEditor`/`TrayIconSubsEditor` props/value/edited, row fields/options/add defaults/remove/fresh array copies; workspace advanced card covers `displayType`/`specialDisplayType`/`label`/`occupiedLabel`/`activeLabel`/`capitalisation` scoped via `cfg` and `ignoredTags`/`workspaceIcons`/`specialWorkspaceIcons`/`windowIcons` via global `Config` with scopePath, includes editors, BarPage includes cards, resetPage resets global lists from Defaults, search entries exist, files ≤300 lines. (Builder inspects `Tray.qml`/`IconRules.js`/workspace formatting to confirm field names/options; if names differ, implement actual consumed names and note ruling.)

- [ ] **Step 2: Run test to verify failure**

Run: `node --test tests/js/bar-editors.test.mjs`
Expected: FAIL.

- [ ] **Step 3: Implement editors/cards, integrate page/search**

Implement editors with local row state copied via `asArray`, preserving additional object fields when cloning rows; edit updates field copies and emits fresh array; add/remove row buttons. Build cards with proper scope bindings and `SettingRow scopePath`; verify option values against actual shell code (`WorkspaceFormat.js`, `Tray.qml`, `IconRules.js`); update BarPage layout/reset and search entries; keep files ≤300 lines.

- [ ] **Step 4: Verify and commit**

Run: `node --test tests/js/bar-editors.test.mjs tests/js/bar-page.test.mjs && node --test tests/js && tests/qml-smoke.sh`
Expected: PASS, clean logs.
```bash
git add quickshell/modules/settings/editors/IconRuleListEditor.qml quickshell/modules/settings/editors/TrayIconSubsEditor.qml quickshell/modules/settings/pages/bar quickshell/modules/settings/pages/BarPage.qml quickshell/modules/settings/SettingsSearch.js tests/js/bar-editors.test.mjs
git commit -m "Add advanced bar workspace and tray editors"
```

---

### Task 19: Services page expansion and player aliases editor

**Files:**
- Create `quickshell/modules/settings/pages/services/ServicesPollingCard.qml`, `ServicesMediaCard.qml`, `ServicesInputCard.qml`, `ServicesTuningCard.qml` (optional split; keep files ≤300)
- Create `quickshell/modules/settings/editors/PlayerAliasesEditor.qml`
- Modify `quickshell/modules/settings/pages/ServicesPage.qml`, `SettingsPages.js` (keywords; stays global-only), `SettingsSearch.js`
- Test: `tests/js/services-page.test.mjs`

**Interfaces:**
- Consumes: global `Config` (services section global-only per slice 6), `SettingRow scopePath` for global-only rows? (optional; page perScreen false so no scope selector; rows can bind `Config` directly with no scope props or add scopePath; use normal), `SettingsSlider`/`SettingsStepper`/`SettingDropdown`/`SettingTextField`/`StringListEditor`/`PlayerAliasesEditor`, `Defaults.services`/`Defaults.dashboard`/`Defaults.nexus`/`Defaults.paths`, `Lyrics.qml` backend options, `Players`/existing services for defaultPlayer suggestions optional, `FilePicker` for lyricsDir optional.
- Produces:
  - ServicesPage expanded preserving Optional services (`services.weather`, `services.battery`) and Live status; Polling card `dashboard.mediaUpdateInterval` (100–2000 step 50), `dashboard.resources.intervalMs` (500–10000 step 100), `nexus.networkRescanInterval` (5000–120000 step 1000); Media & lyrics card `services.lyricsBackend` dropdown (`auto`/`local`/`lrclib`/`netease` verified against Lyrics.qml), `services.defaultPlayer` text field, `PlayerAliasesEditor` for `services.playerAliases`, `paths.lyricsDir` path text field; Input increments card `services.audioIncrement` & `brightnessIncrement` percent steppers 1–50 (store fraction), `services.maxVolume` percent stepper 50–200 (store fraction); Service tuning card `services.visualiserBars` stepper 10–120 step 2 + note unwired `smartScheme`/`sensorUnits`/`gpuType` not exposed.
  - `PlayerAliasesEditor { property var value: []; signal edited(list) }`: rows objects `{from, to}` text fields (`from` non-empty filtered/kept? add row default `{from:"",to:""}`, remove, emit fresh array cloning rows including empty? Better emit only rows? Filtering empty could delete row while typing; emit rows preserving; service handles aliases? Existing Player.qml maps aliases strings; empty entries harmless; keep simple filter out both-empty on add? Define emit rows as-is with strings trimmed on field accept; tests static), add/remove.
  - `resetPage()` resets all services keys, polling (`dashboard.mediaUpdateInterval`, `dashboard.resources.intervalMs`, `nexus.networkRescanInterval`), `paths.lyricsDir`, etc. to defaults; ensure Defaults values exist (check `Defaults.services` has all; yes; `Defaults.dashboard.mediaUpdateInterval` yes; `Defaults.paths.lyricsDir` yes).
  - Update catalog keywords/search entries for all new controls; files ≤300.

- [ ] **Step 1: Write failing static/contract test**

`tests/js/services-page.test.mjs` asserts cards/keys/options/ranges, `PlayerAliasesEditor` fields/add/remove/fresh copies, ServicesPage includes cards + preserves existing optional services/live status, resetPage resets all listed defaults, search entries exist, files ≤300 lines; note about unwired keys present; defaultPlayer field binding Config.services.defaultPlayer; lyrics options match Lyrics backend accepted values.

- [ ] **Step 2: Run test to verify failure**

Run: `node --test tests/js/services-page.test.mjs`
Expected: FAIL.

- [ ] **Step 3: Implement editors/cards, update page/catalog/search**

Implement cards and editor; compute percentages via roundtrip (`value: Math.round(Config.services.audioIncrement * 100)`, `onMoved: v => Config.services.audioIncrement = v / 100`, similarly brightness/maxVolume); polling values as ms directly (labels note seconds/ms units); lyrics options verify `Lyrics.qml` actual values; defaultPlayer text field; lyricsDir path field; resetPage sets all defaults; replace ServicesPage content with cards while keeping existing live status rows/list (maybe move existing content into cards); update catalog keywords/search entries; keep files ≤300.

- [ ] **Step 4: Verify and commit**

Run: `node --test tests/js/services-page.test.mjs && node --test tests/js && tests/qml-smoke.sh`
Expected: PASS, clean logs.
```bash
git add quickshell/modules/settings/pages/ServicesPage.qml quickshell/modules/settings/pages/services quickshell/modules/settings/editors/PlayerAliasesEditor.qml quickshell/modules/settings/SettingsPages.js quickshell/modules/settings/SettingsSearch.js tests/js/services-page.test.mjs
git commit -m "Expand services settings page"
```

---

### Task 20: Drawers scope and existing-page polish

**Files:**
- Modify: `quickshell/modules/settings/pages/DrawersPage.qml`
- Modify: `quickshell/modules/settings/pages/AnimationsPage.qml`
- Modify: `quickshell/modules/settings/pages/AppearancePage.qml`
- Modify: `SettingsSearch.js` (scope/global-only notes entries if needed)
- Test: `tests/js/drawers-page.test.mjs`

**Interfaces:**
- Consumes: `SettingsScope.config` (`cfg`), `SettingRow scopePath`, `Defaults.drawers`, `Defaults.appearance`.
- Produces:
  - DrawersPage (`perScreen: true` in catalog) binds all four rows (`drawers.openOnHover`, `hoverDelayMs`, `launcherWidth`, `controlCenterWidth`) to `cfg` with `scopePath`; resetPage restores `Defaults.drawers` globally (only called in Global scope).
  - AnimationsPage adds note/link text that raw animation duration/curve tokens are editable on Tokens → Motion (global-only; scale/preset still apply), preserves existing controls; reset unchanged.
  - AppearancePage adds brief note that transparency/custom seed are not implemented/exposed (while keeping existing controls unchanged).
  - Catalog metadata: ensure `drawers` perScreen true; existing global-only pages `perScreen: false` (explicit; task 5 may set defaults). Search entries updated for drawers scope? optional.
- [ ] **Step 1: Write failing static test**

`tests/js/drawers-page.test.mjs` asserts DrawersPage has `cfg: SettingsScope.config`, all 4 scope paths bound to cfg, resetPage defaults; catalog `drawers` perScreen true; AnimationsPage mentions Tokens/Motion tokens/global-only; AppearancePage notes unsupported transparency/custom seed; files compile/no missing imports.

- [ ] **Step 2: Run test to verify failure**

Run: `node --test tests/js/drawers-page.test.mjs`
Expected: FAIL.

- [ ] **Step 3: Implement page updates and verify/commit**

Update DrawersPage bindings; add notes; update catalog/search if needed. Run:
```
node --test tests/js/drawers-page.test.mjs
node --test tests/js
tests/qml-smoke.sh
```
Expected: PASS, clean logs.
```bash
git add quickshell/modules/settings/pages/DrawersPage.qml quickshell/modules/settings/pages/AnimationsPage.qml quickshell/modules/settings/pages/AppearancePage.qml quickshell/modules/settings/SettingsSearch.js tests/js/drawers-page.test.mjs
git commit -m "Scope drawers page and polish existing settings notes"
```

---

### Task 21: Search/defaults consolidation, coverage test, settings smoke, file-size, README, final verification

**Files:**
- Modify: `quickshell/modules/settings/SettingsSearch.js` (split into `search/*.js` modules if >300 lines; keep `find(query, pages)` API)
- Modify: `quickshell/modules/settings/SettingsDefaults.js` (only if missing defaults/split if >300)
- Create: `tests/js/settings-coverage.test.mjs`
- Create: `tests/js/settings-search.test.mjs`
- Create: `tests/settings-smoke.sh`
- Modify: `tests/js/file-size.test.mjs`
- Modify: `README.md`
- Test: run full suite + all smoke scripts sequentially

**Interfaces:**
- Consumes: all previous tasks; `SettingsPages.js` catalog, `SettingsPageLoader.qml` mappings, `SettingsSearch.js` entries; concurrent wallpaper-engine files/README if present.
- Produces:
  - `SettingsSearch.js` complete entries for every page/control (including all new pages/keys; split into `.pragma library` modules if >300 lines; `find(query, pages)` unchanged and returns `{page,title,description,pageTitle}`).
  - `SettingsDefaults.js` verified matching `Config.qml` defaults for all resetPage functions.
  - `tests/js/settings-coverage.test.mjs`: every catalog page id has a `SettingsPageLoader` component; every search entry page id exists; expected live-key manifest covering all keys from design section 4/5 (`background.desktopClock.*`, `background.visualiser.*`, `background.enabled`, `sidebar.*`, `paths.noNotifsPic`, `osd.*`, `utilities.*` live fields incl 8 quick toggles/12 toast flags/VPN/gameMode options, `session.*`, `paths.sessionGif`, `general.sessionGifSpeed`, `apps general.apps.*`, `general.logo`, `general.idle.*`, `general.battery.*`, `services.weatherUnits/dataUnits/clockFormat/lyricsBackend/defaultPlayer/playerAliases`, `paths.lyricsDir`, `dashboard.*` new keys incl mediaGif/mediaGifSpeedAdjustment/services.weatherLocation, `launcher.*` new keys incl actions/useFuzzy/favourites/hiddenApps, `notifications.*` new keys, `bar.*` new keys incl popouts/workspaces advanced/tray advanced/frameRadius, token paths for radii/spacing/fonts/anim/curves, config/token scope APIs) appears literally in settings files as `.dotted.path`/`scopePath`/binding; inert keys (`transparency`, `customSeed`, `language`, `showOverFullscreen`, blur flags, `nexus.wallpapersPerRow/maxNetworksShown`, `launcher.maxWallpapers`, `smartScheme`, `sensorUnits`, `gpuType`, `lock.`, `paths.lockNoNotifsPic`) are not wired as active controls (allow text in explanatory notes only, check no `Config.<inert>`/`cfg.<inert>` writes or `scopePath: "<inert>"`); perScreen metadata consistent with pages using `SettingsScope`; every new settings file included in file-size test.
  - `tests/js/settings-search.test.mjs`: search `find` resolves new page ids/terms (tokens, radius, background clock visualiser, sidebar, utilities quick toggles VPN game mode, OSD, session, apps terminal, power idle battery, language units, monitor scope/override/reset, etc.) and every entry references a real page; query trimming/multi-term behavior preserved.
  - `tests/settings-smoke.sh` executable using `tests/run-shell.sh`: open settings via `ipc settings open`, loop every page id from `SettingsPages.js` (can parse ids with node/sed or hardcode the full list matching catalog) calling `ipc settings showPage <id>`, sleep modestly between pages to let Loader instantiate, assert clean logs; close. Use read-only IPC only; no user config/state mutation. Ensure it passes when run alone/sequentially.
  - `tests/js/file-size.test.mjs`: add new settings dirs/files (`modules/settings/pages/bar`, `pages/dashboard`, `pages/launcher`, `pages/utilities`, `pages/services`, `pages/tokens`, `editors`, new `Settings*.qml` files, `SettingsScope.qml`, new settings JS helpers) with ≤300 cap; leave pre-existing oversized settings files if not split? All pages we split and new files cap; existing untouched files >300 (WallpaperPage/MonitorsPage/SchemeCard/MonitorDiagram/SettingsNav/SettingsWindow original? SettingsWindow now split maybe ≤300; SettingsDefaults/Search split if >300) note cap list only files expected ≤300; do not raise cap.
  - README updates: remove slice-6 "settings window edits global only until Nexus" wording; document Global/monitor scope selector, overrides/indicators/reset monitor, malformed overlay error behavior, Tokens page (radii/spacing/fonts per-monitor, motion global-only, runtime scale/preset), new pages/coverage, unsupported/inert key list, and that Network/Bluetooth/Audio remain popouts/CLI; preserve/merge concurrent wallpaper-engine README updates without overwriting.
  - Final verification: `node --test tests/js`; `tests/qml-smoke.sh`; `tests/launcher-smoke.sh`; `tests/drawers-smoke.sh` (if present) or existing listed smokes (`popouts-smoke.sh`, `notifs-smoke.sh`, `sidebar-utilities-smoke.sh`, `per-screen-smoke.sh`, `settings-smoke.sh`) sequentially; `git diff --check`; `git status --short`. If concurrent wallpaper-engine files exist, ensure their tests also run/clean and README wording merged. Commit exact message `Document and verify settings and Nexus parity`.

- [ ] **Step 1: Write failing coverage/search/smoke tests**

Write `tests/js/settings-coverage.test.mjs`, `tests/js/settings-search.test.mjs`, and executable `tests/settings-smoke.sh` per interfaces. Run `node --test tests/js/settings-coverage.test.mjs tests/js/settings-search.test.mjs` and `tests/settings-smoke.sh` — expect failure for missing search entries/coverage/loader/page errors until fixed.

- [ ] **Step 2: Update search/defaults/split oversized files**

Complete `SettingsSearch.js` entries (split into `search/*.js` if >300 lines, keeping `.pragma library` pure find API and Node tests loadable — tests load `SettingsSearch.js` via vm; if using `.import` modules, ensure tests can load; alternatively split data into a single pure JS file if under ~400? cap 300; define `SettingsSearch.js` that exports `entries` built from plain arrays? Node `loadQmlLibrary` cannot resolve `.import`; avoid QML `.import` by concatenating? Best: keep `SettingsSearch.js` ≤300 lines by moving helper/entries to `SettingsSearchData.js`? `SettingsSearch.js` can include `entries` imported? QML JS `.import "SettingsSearchData.js" as Data` works in runtime but Node `loadQmlLibrary` would not resolve; however existing search tests may load with vm? We can have tests read entries via regex? Better implement `SettingsSearch.js` with `.pragma library` and split data using `import`? Need plan concrete: `tests/js/settings-search.test.mjs` can load using loadQmlLibrary only functions; finding entries requires `find` function which uses internal entries; we can test `find` results by loading `SettingsSearch.js`, but if it uses `.import` statement Node vm fails. To keep Node-testable, keep `SettingsSearch.js` pure ES5-ish with all entries and helper, but line count cap 300; current file 164 lines with ~160 entries? Adding many entries will exceed 300 lines. Could write compact entries multiple per line? Style; or split `find` logic into pure JS and entries into JSON? QML JS can load JSON via `FileView` no. Could relax file-size cap for SettingsSearch? Spec says split if >300; we can create `SettingsSearchCore.js` pure `findEntries(entries, query, pages)` used by `SettingsSearch.js` (keeps `find` wrapper) and `SettingsSearchEntries*.js` accessed via `.import`; Node tests load `SettingsSearchCore.js` with sample entries + perhaps parse entries files via vm concatenation? Simpler: keep `SettingsSearch.js` as thin `.pragma library`: `.import "search/entries.js" as ..` not compatible with current QML? QML JS supports `.import "file.js" as Alias` at top, but Node `vm` doesn't. However `tests/js/settings-search.test.mjs` can load a pure helper `SettingsSearchCore.js` and test search behavior with sample entries, plus static test checks SettingsSearch.js/entries references; not necessarily execute actual file in Node. Existing tests? Check if any existing test loads SettingsSearch.js; earlier tests list no `settings-search.test.mjs`; so we can split Search into `.import` modules and static test file contents/presence; but risk QML `.import` works in `.pragma library` files—it does (QML JS imports). Alternative avoid `.import` by `SettingsSearch.js` loading entries from a pure JS `SettingsSearchData.js` via `Qt.include`? no. QML `.import "search/sections.js" as Sections` works. We'll mention in plan: split `SettingsSearch.js` into `.pragma library` modules using `.import`; keep `find(query,pages)` exported; new `tests/js/settings-search.test.mjs` can statically assert page ids/terms and/or test `find` via a small QML? Hmm better plan specify a pure `SettingsSearchCore.js` `.pragma library` with `find(entries, query, pages)` and `SettingsSearch.js` imports it plus entries modules; Node test loads `SettingsSearchCore.js` with synthetic/collected entries lists from parsing? Could test real `find` by evaluating concatenated? Too much. Plan can say: keep `SettingsSearch.js` as the pure facade under 300 lines by moving only non-entry logic? Current entries 164 lines; adding ~80 lines entries -> ~244 under 300 if compact one line per entry; actually current 164 lines includes ~108 entries + function ~25 lines; adding maybe 60 entries -> ~230 lines, still under 300! Let's estimate new entries: 9 pages + ~60 controls = ~70 lines → 164+70=234 <300. So no split needed unless >300; plan says split only if exceeds 300. Node test can load `SettingsSearch.js` via `loadQmlLibrary(path, ["find"])` because no imports; existing pattern. Good. `SettingsDefaults.js` 398 lines pre-existing >300; new defaults barely needed (all sections exist) so no edit/split needed! Task 21 can say add missing defaults only if found; don't add cap list for SettingsDefaults (existing oversized) or split optionally; better if missing keys none. Fine.
  - SettingsSearch entry additions should have been added incrementally in page tasks; Task 21 audits/completes and writes tests. Ensure each page task adds entries; plan says so.
  - `tests/settings-smoke.sh`: uses `ipc settings showPage <id>`; need settings window open; loop all page ids: existing 14 + new 9 = 23 ids; parse from `SettingsPages.js` via node? Simpler smoke script can hardcode list `appearance wallpaper background animations tokens bar monitors drawers sidebar utilities osd notifications session launcher dashboard files apps power language services keybinds cli about` (update if order changes) and call `ipc settings showPage "$id"`, sleep 0.2. If `ipc settings showPage` unknown page leaves placeholder; smoke just checks logs clean; coverage test ensures loader pages exist. Add `ipc settings open`, loop, `ipc settings close`. Use `tests/run-shell.sh` pattern (stdin script; inside script can't use bash array? yes `for id in ...; do ipc settings showPage "$id"; sleep 0.15; done`). Clean logs.
  - README updates.
  - file-size test list new files/dirs ≤300. Check DrawerHost etc not touched.

- [ ] **Step 3: Run full verification sequentially and fix failures**

Run sequentially:
```
node --test tests/js
tests/qml-smoke.sh
tests/config-runtime-smoke.sh
tests/drawers-smoke.sh
tests/launcher-smoke.sh
tests/popouts-smoke.sh
tests/notifs-smoke.sh
tests/sidebar-utilities-smoke.sh
tests/per-screen-smoke.sh
tests/settings-smoke.sh
git diff --check
git status --short
```
Expected all exit 0 with only baseline tolerated logs; Node suite all pass; status only task files (never AGENTS/PROMPTS). If concurrent wallpaper-engine commits add smoke scripts/files, run their script too sequentially and ensure clean.

- [ ] **Step 4: Commit**

```bash
git add quickshell/modules/settings tests/js/settings-coverage.test.mjs tests/js/settings-search.test.mjs tests/settings-smoke.sh tests/js/file-size.test.mjs README.md
git commit -m "Document and verify settings and Nexus parity"
```

---

## Notes for the executor

- Keep every new/modified file ~≤300 lines; split cards/editors by responsibility as named above when a file approaches the limit. Do not restructure unrelated parts of existing pages beyond the split required to add controls/scope.
- Existing page ids and `settings` IPC/CLI contracts are frozen. Never add active controls for the documented inert/dead keys; explanatory notes and README lines are allowed.
- Concurrent wallpaper-engine slice: re-read shared files (`WallpaperPage.qml`, `README.md`, tests, `background` surface config), never revert its changes; when it has landed, provide per-monitor `background.wallpaperEnabled`/`background.wallpaperTransition` rows in BackgroundPage using its options helper and merge its WallpaperPage global controls untouched. If it has not landed, leave those two keys to it and record a ledger ruling in the implementation report.
- Shell scripts are run sequentially from the worktree root; do not modify user config/state files during tests.
