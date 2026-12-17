# Caelestia parity — per-monitor config & shell tokens (slice 6) design

Date: 2026-12-17
Status: proposed
Reference: caelestia-shell v2.6.0 (`/tmp/opencode/caelestia`)
Depends on: slices 1–5. Slice 5 (sidebar, utilities, background) is being
implemented in a separate worktree; its new shell surfaces must follow the
same screen-scoped resolution convention defined here once merged.

## Intent and why

Caelestia configures monitors individually: sparse files under
`~/.config/caelestia/monitors/<monitor_name>/shell.json` override the global
config key by key, and `shell-tokens.json` / per-monitor
`shell-tokens.json` override internal design tokens. isleap currently has
one global `Config` singleton and one global `Appearance` token set, so none
of those overrides exist.

This slice adds per-monitor config and shell-token overrides in pure QML,
preserving isleap's existing global `config.json`, its `Config`/`Appearance`
public property names, and the existing settings window. Caelestia achieves
per-screen lookup with C++ attached properties; isleap deliberately stays
100% QML/JS with explicit screen-scoped reactive proxies instead of adding a
compiled QML plugin and build/install step.

## Goals

- Add `Config.forScreen(screenName)` returning a cached, reactive,
  screen-scoped config proxy: per-monitor overrides fall back key by key to
  the global config, with Caelestia-style global-only keys rejected in
  overlays. Support live reload from files, sparse writes, per-key/whole-layer
  reset APIs for future Nexus, and a readable per-screen load error.
- Add `Appearance.forScreen(screenName)` with the same layer model for token
  files, keeping global token overrides in `tokens.json` and per-monitor token
  overrides in `monitors/<screen>/tokens.json`.
- Migrate every per-screen shell surface (frame, bar, drawers, popouts,
  OSD/toasts, and slice 5's background/sidebar/utilities surfaces) so its
  per-monitor config and per-monitor token values come from its own screen,
  not the global singleton. Shared UI components resolve per-monitor tokens
  automatically from their window's screen.
- Keep existing global APIs working: `Config.bar.edge = ...`,
  `Appearance.anim.defaultSpatial`, the settings window (which continues to
  edit global `config.json`), `SettingsDefaults.js`, and all existing
  `config.json` keys/defaults.
- Add focused unit/static/smoke coverage and document per-monitor config,
  the global-only list, and `tokens.json` in README.

## Non-goals

- No per-monitor editing UI or monitor selector in the settings window, no
  token editing page, and no settings-search entries for the new files. Those
  belong to the later Settings/Nexus slice. Existing settings pages keep
  editing the global config only; per-monitor overrides are file-edited (or
  API-edited by future Nexus) in this slice.
- No new or renamed `config.json` keys and no changes to global defaults or
  the existing config upgrade write-back. The token file is a new, separate
  file, not a new section in `config.json`.
- No C++ plugin, compiled QML module, build step, or new packages.
- No animation/curvePreset UI redesign, and no change to how existing
  `Config.appearance.animScale` or `curvePreset` settings work.
- No lock-screen, Nexus, i18n or wallpaper-engine work. The lock section's
  per-monitor keys are recognized by the layer model so the future lock
  surface can read them, but no lock UI changes are made here.
- Do not duplicate or reimplement slice 5 surfaces. If slice 5 has not merged
  when implementation starts, either base work on it or add its files to the
  migration once merged; do not edit its worktree concurrently.

## Constraints

- Follow `AGENTS.md`: fresh code, Quickshell 0.3.2 APIs verified against the
  installed types, one concern per file (~≤300 lines; add new foundation
  files to `tests/js/file-size.test.mjs`), commit each working step staging
  only that step's files.
- Never edit or stage the user's `AGENTS.md`/`PROMPTS.md`; never modify the
  user's real `~/.config/isleap-shell` or state files during tests.
- Pure QML/JS. Verified APIs used by this design: `FileView`
  (`watchChanges`, `blockLoading`, `printErrors`, `atomicWrites`, `setText`,
  `reload`), `JsonAdapter`/`JsonObject`, `Component.createObject`, JavaScript
  `Proxy`, and Quickshell's attached `QsWindow.window` with
  `windowChanged` notification and `window.screen.name`.
- Verified in a Qt test: cached JS `Proxy` getters/setters that read a QObject
  property (global `JsonObject`/`JsonAdapter` values plus a layer's
  `overrides` QObject property) remain reactive in QML bindings when either
  the global value or the override object changes.
- Existing `tests/js/file-size.test.mjs` cap stays in force for new files;
  existing smoke scripts and Node suite stay clean.

## Approaches considered

- **A — Pure-QML screen-scoped proxies (chosen):** cached reactive JS proxy
  trees over the existing global config objects and new sparse per-monitor
  `SparseJsonLayer` objects, plus window-screen resolution in QML. Full
  Caelestia parity (per-monitor config + global/per-monitor tokens), no build
  step or ABI coupling. Cost: explicit migration of per-screen QML files.
- **B — Global tokens only, per-monitor config:** simpler and fewer token
  edits, but does not support `monitors/<name>/shell-tokens.json`, so not full
  parity. Rejected.
- **C — C++ QML plugin attached properties (like Caelestia):** automatic
  screen inheritance, but requires CMake/Qt6/QML module installation, breaks
  the pure-QML dotfiles workflow, is coupled to Qt/Quickshell ABI, and still
  needs much of Caelestia's settings-node machinery. Rejected; user chose full
  QML.

## Files and formats

- Up to date global config (unchanged): `~/.config/isleap-shell/config.json`,
  full schema, existing `FileView` + `JsonAdapter` implementation in
  `quickshell/config/Config.qml`.
- Per-monitor config (new): `~/.config/isleap-shell/monitors/<screen>/config.json`,
  a sparse JSON object containing only overridden keys, nested like the
  global config.
- Global token overrides (new): `~/.config/isleap-shell/tokens.json`, sparse.
- Per-monitor token overrides (new):
  `~/.config/isleap-shell/monitors/<screen>/tokens.json`, sparse.
- `<screen>` is the Quickshell screen name as in `config.json`/Hyprland
  (e.g. `DP-1`). Reject names that are non-empty but contain `/`, `\` or `..`
  as invalid: `forScreen(invalidName)` returns a read-only global-fallback
  proxy (reads resolve global values, writes/resets are ignored, no files are
  touched, `screenError` reports `"invalid screen name"`). Only the explicitly
  empty name `""` returns the writable global root. This keeps an invalid
  screen name from silently mutating the global config or token files.
- Files are JSON objects. Missing file means no overrides with no error.
  Malformed JSON or a non-object root means no overrides plus a layer-level
  load error exposed to QML; it never breaks the shell and does not emit
  console warnings/errors. While a layer has a load error, writes to that
  layer are refused rather than clobbering the invalid file.
- Valid JSON objects are additionally checked per known path:
  - known object paths (sections/subobjects in the path table) must be plain
    JSON objects; a non-object value there is ignored on read (that subtree
    falls back to global) and preserved in the file on unrelated writes;
  - known leaf keys whose value is a different JSON kind from the global
    value (boolean / number / string / array / plain object; keys whose global
    default/current value is `null` accept any JSON value; lists vs objects
    are distinguished) are ignored on read and fall back to global, while
    being preserved on unrelated writes;
  - unknown keys/subtrees are ignored by reads and preserved on writes.
  A syntactically valid file with wrong-typed entries is not a layer-level
  load error: it still loads, remains writable, and only the bad entries
  fall back. When a setter writes a child beneath a wrong-typed known object
  path (e.g. `bar.edge` when the file has `"bar": 3`), the parent is replaced
  with a plain object containing the new child, dropping the invalid scalar
  parent. This needs only the object-path table plus kind checks against the
  global values, not a duplicate type schema for every key.
- Writes are sparse pretty JSON (2-space indent, trailing newline), preserve
  unrelated/unknown keys already in a valid overlay file, prune empty parent
  objects when a reset removes the last child, and create the parent
  directory (`mkdir -p`) on first write. Writes are debounced (~100 ms) per
  layer.
- Read/write loops are avoided by comparing the incoming file text with the
  last written text / JSON-stringifying overrides before replacing the
  reactive `overrides` property.

## Config keys: what may be overridden per monitor

Following Caelestia's global-only model, the following are global-only; all
other keys in those sections are overridable per monitor. Sections not listed
with exceptions are either wholly global-only or wholly per-monitor as stated.

- Whole global-only sections: `monitors`, `fileManager`, `theming`,
  `keybinds`, `services`.
- `appearance`: global `mode`, `schemeType`, `schemeName`, `schemeFlavour`,
  `contrast`, `wallpaper`, `wallpaperDir`, `avatar`, `customSeed`,
  `animScale`, `curvePreset`, `transparency.*`; per-monitor
  `frameThickness`, `frameRadius`, `fontUi`, `fontMono`.
- `general`: global `logo`, `language`, `apps.*`, `idle.*`, `battery.*`;
  per-monitor `showOverFullscreen`, `mediaGifSpeedAdjustment`,
  `sessionGifSpeed`.
- `background`: all keys per-monitor.
- `bar`: per-monitor except global `workspaces.workspaceIcons`,
  `workspaces.specialWorkspaceIcons`, `workspaces.ignoredTags`,
  `workspaces.windowIcons`, `tray.iconSubs`, `tray.hiddenIcons`.
- `drawers`: all keys per-monitor (isleap extension; drawer hover/widths can
  differ per screen).
- `launcher`: global `specialPrefix`, `enableDangerousActions`, `vimKeybinds`,
  `favouriteApps`, `hiddenApps`, `prefixes.*`, `useFuzzy.*`, `actions`,
  `wallpapers.dir`; per-monitor `maxResults`, `showChips`, `enabled`,
  `showOnHover`, `maxWallpapers`, `dragThreshold`, `wallpapers.columns`,
  `wallpapers.rows`, `wallpapers.aspect`, `wallpapers.showPalettePreview`.
- `dashboard`: global `weather.*`, `mediaUpdateInterval`,
  `resources.intervalMs`; per-monitor `enabled`, `openOnHover`,
  `showOnHover`, `dragThreshold`, `showDashboard`, `showMedia`,
  `showPerformance`, `showWeather`, `showClockSeconds`, `resources.show`,
  `resources.sparklines`, `resources.barModule`, `performance.*`.
- `notifications`: global `timeoutMs`, `doNotDisturb`, `expire`, `fullscreen`,
  `fullscreenExpireTimeout`, `actionOnClick`; per-monitor `position`,
  `clearThreshold`, `expandThreshold`, `groupPreviewNum`, `openExpanded`.
- `osd`: all keys per-monitor.
- `session`: all keys per-monitor, including `icons.*` and `commands.*`.
- `sidebar`: all keys per-monitor.
- `utilities`: global `toasts.*`, `vpn.*`, `gameMode.*`; per-monitor
  `enabled`, `maxToasts`, `showOnHover`, `cards.*`, `quickToggles`.
- `lock`: global `enabled`, `enableFprint`, `maxFprintTries`,
  `enableFaceAuth`, `faceAuthProvider`, `maxFaceAuthTries`,
  `triggerFaceAuthOnWake`, `enableSessionControls`; per-monitor `hidden`,
  `useWallpaper`, `recolourLogo`, `hideNotifs`.
- `nexus`: global `networkRescanInterval`; per-monitor `wallpapersPerRow`,
  `maxNetworksShown`.
- `paths`: global `lyricsDir`; per-monitor `sessionGif`, `mediaGif`,
  `noNotifsPic`, `lockNoNotifsPic`.

Reads of a global-only path from an overlay proxy return the global value;
ignoring an override for it. Writes of a global-only path through an overlay
proxy are ignored (global keys remain writable through `Config.<section>` /
`Config.forScreen("")` and the settings window). Overlay files may contain
ignored/unknown keys; they are preserved on later sparse writes unless
explicitly reset.

## Design

### 1. `SparseJsonLayer.qml`

New reusable component under `quickshell/config/` owning one sparse overlay
file:

- Properties: `path`, `overrides` (JS object, default `{}`), `loadError`
  (string), `loaded` (bool). `overrides` is a normal notifyable QML property;
  replacing it is what makes proxy getters re-evaluate bindings.
- `FileView` with `watchChanges: true`, `blockLoading: true`,
  `printErrors: false`, `atomicWrites: true`; on load/fileChanged reload and
  parse text. Missing file -> `overrides = {}`, no error. Invalid JSON or
  non-object root -> `overrides = {}`, `loadError` set. Valid file -> replace
  `overrides` only when its JSON string differs from the current overrides
  (avoids redundant binding churn).
- Methods: `writeOverrides(next)` replaces `overrides`, skips when layer has a
  load error, debounces a write of sparse pretty JSON to `path`; `clear()`
  writes `{}`. Ensures parent dir exists using a `Process` `mkdir -p` before
  first write. Ignores the resulting self-write reload via the last-written
  text guard.
- No dependency on `Config` or `Appearance` so both can own instances.

### 2. Screen config helper and `Config.qml`

New pure JS library `quickshell/config/ScreenConfig.js` (`.pragma library`):
object-path table (all sections/subobjects above), global-only table/predicate
`isGlobalOnly(path)`, path helpers for reading/setting/deleting a dotted
path in a plain override object (with empty-parent pruning and cloning, no
mutation of the current reactive object), layer JSON parsing/validation, and
a cached Proxy-tree builder. Proxy getters resolve an overridable path as
"own property in `layer.overrides` if present, else read the corresponding
global `JsonObject` property"; global-only paths always read the global
property. Each getter reads the layer's reactive `overrides` property and
the global QObject property directly so QML dependency tracking works.
Proxy setters clone/set the path into the override tree and call
`layer.writeOverrides(next)`; global-only/unknown paths and invalid layers
are ignored without throwing. Nested object paths return cached child proxies
so repeated reads are cheap. Section paths/keys not declared in the path
table are treated as unknown for overlay writes.

`Config.qml` keeps its existing global `FileView`, `JsonAdapter` schema,
aliases, `loaded`/`loadError`, and upgrade logic unchanged. Add:

- Lazy per-screen `SparseJsonLayer` creation keyed by screen name (using a
  `Component` + `createObject` with the computed
  `monitors/<screen>/config.json` path), and a cache of screen root proxies.
  `""` returns the global adapter root; an invalid non-empty screen name
  returns a cached read-only global-fallback proxy (reads global values,
  writes ignored, no layer/file).
- `Config.forScreen(screenName)`: returns the cached screen-scoped proxy root.
  `Config.forScreen("")` returns the global adapter root: reads resolve global
  config, writes still persist through the existing global `configFile` path.
  For invalid non-empty names returns the read-only global-fallback proxy
  described above.
- `Config.screenError(screenName)`: current layer load error string (empty for
  none/global).
- `Config.resetScreenOption(screenName, dottedPath)` and
  `Config.resetScreen(screenName)`: remove one override key (pruning empties)
  or clear the whole screen layer through the layer writer; no-op for
  empty/invalid screen names.
- `Config.isGlobalOnly(dottedPath)`: predicate for future Nexus UI.

Writing through `Config.forScreen("DP-1").bar.edge = "top"` writes only that
key to `monitors/DP-1/config.json`; the global config file is untouched.
Global config edits via `Config.bar.edge = ...`/settings still work and become
the fallback for screens without that override. External file edits and
global edits update live through the reactive proxy getters.

### 3. Config consumption and screen resolution

Convention for QML files that read per-monitor config keys (all shell
surfaces, including slice 5 additions):

- Resolve the owning screen from the window the item lives in via
  `QsWindow.window` (`window.screen.name`; the attached `window` property has
  `windowChanged` notification, so the binding updates once the item enters
  its window). Define local readonly helpers `windowScreenName`, `screenCfg:
  Config.forScreen(windowScreenName)` and `screenTokens:
  Appearance.forScreen(windowScreenName)`; empty/unassigned -> global fallback.
  Screen-root windows that already have an explicit `screen`/`modelData`/
  `screenName` may seed the name from that property directly.
- Replace per-screen config reads/writes in `modules/frame/**`,
  `modules/drawers/**`, `modules/popouts/**`, background/sidebar/utilities
  surface files, and shared components with `screenCfg` (or a passed
  `screenCfg` property where a component is used both on- and off-screen).
  Components/windows kept global-only (settings pages, file manager UI,
  picker, wallpaper video control code) may continue reading global `Config`
  for global-classified keys.
- Services that do not belong to a window but read a per-monitor key resolve
  the target/focused screen explicitly:
  - `Drawers.qml`: enabled gating for launcher/dashboard/session checks the
    target screen's `Config.forScreen(target).<section>.enabled`, using the
    requested screen for `open`/`openOn`/hover and the focused screen for
    plain `toggle()`; closing-on-disable behavior remains based on the
    active target screen/global change.
  - `Popouts.qml`: anchor fallback uses the target screen's bar edge/config.
  - `OsdState.qml`: emission gating and visible rows use the focused screen's
    `osd` config; per-screen `Osd`/`OsdPanel` renderers read their own screen
    config too.
  - `SysMon.qml`: its compact bar-resources polling gate
    (`barResources`) is not a global scalar — `bar.disabled`,
    `bar.modules` and `dashboard.resources.barModule` are per-monitor. Compute
    it as true when the dashboard is active or **any** connected screen's
    effective config asks for the resources module: for every
    `Quickshell.screens` entry, `cfg = Config.forScreen(s.name)` and
    `resources` is not in `cfg.bar.disabled` and either
    `cfg.dashboard.resources.barModule` is true or `cfg.bar.modules` includes
    `"resources"`. If no screens are reported yet, fall back to the global
    config with the same check. Reading each proxy's active keys in this
    binding makes it react live to global and per-monitor override file
    changes, and it does not depend on `Frame`/bar instances existing.
  - Other services read only global-classified keys from this slice's table
    (Weather/Units weather location+refresh, VPN, Toaster, Notifs policy,
    Storage/NetworkUsage intervals, idle/battery, theming, etc.) and stay
    unchanged.
- Existing settings pages and `SettingsDefaults.js` keep writing/reading the
  global config. A global edit does not clear per-monitor overrides; future
  Nexus will show/edit the selected screen's proxy and use the reset APIs.

### 4. Shell tokens (`tokens.json`)

New pure JS library `quickshell/config/Tokens.js` defines the token schema,
defaults (matching current `Appearance.qml` values), sanitization and pure
computation helpers, and a token proxy builder (same reactive proxy approach
as config). Token file shape mirrors isleap's token names:

```json
{
  "radii": { "iconHover": 14, "small": 12, "medium": 16, "card": 24,
             "cardLarge": 28, "drawer": 36, "flare": 28 },
  "spacing": { "xs": 4, "sm": 8, "md": 12, "lg": 16, "xl": 24, "xxl": 32 },
  "fonts": { "body": 14, "secondary": 13, "caption": 12, "sectionTitle": 16,
             "pageTitle": 28, "clock": 168, "terminal": 14,
             "weightLight": 300, "weightRegular": 400, "weightMedium": 500 },
  "anim": {
    "small": 200, "normal": 400, "large": 600, "extraLarge": 1000,
    "fastSpatial": 350, "defaultSpatial": 500, "slowSpatial": 650,
    "fastEffects": 150, "defaultEffects": 200, "slowEffects": 300,
    "curves": {
      "emphasized": [/* number array */],
      "emphasizedAccel": [/* ... */],
      "emphasizedDecel": [/* ... */],
      "standard": [/* ... */],
      "standardAccel": [/* ... */],
      "standardDecel": [/* ... */],
      "fastSpatial": [/* ... */],
      "defaultSpatial": [/* ... */],
      "slowSpatial": [/* ... */],
      "fastEffects": [/* ... */],
      "defaultEffects": [/* ... */],
      "slowEffects": [/* ... */]
    }
  }
}
```

The curve key list is exhaustive: all 12 curves that exist as
`Appearance.anim.*Curve` properties are overridable under
`anim.curves.<name>` (property names drop the `Curve` suffix). Their defaults
are the existing arrays in `Appearance.qml`.

- Existing `Appearance` property names are preserved: `radii.*`, `spacing.*`,
  `fonts.*`, `anim.*` including derived duration aliases (`standardSmall`,
  `standardNormal`, `standardLarge`, `standardExtraLarge`) and all curve
  properties (`emphasizedCurve`, `emphasizedAccelCurve`, ...,
  `defaultSpatialCurve`, etc.), `anim.scale`, `anim.curvePreset`.
- `radii.frame` and `fonts.ui`/`fonts.mono` are not token-file keys:
  `radii.frame` follows `Config.appearance.frameRadius`; font families follow
  `Config.appearance.fontUi`/`fontMono` (overridable per monitor as config
  above).
- Animation durations and curve arrays are global-only tokens (matching
  Caelestia's `CONFIG_GLOBAL_PROPERTY` token definitions): a per-monitor
  `tokens.json` may contain `anim` but it is ignored; `Appearance.forScreen(n).anim`
  is the same global anim proxy for every screen. Radii, spacing and font
  sizes/weights are per-monitor.
- Precedence: built-in defaults < global `tokens.json` override <
  per-monitor `tokens.json` override (for radii/spacing/fonts). Existing
  `Config.appearance.animScale` multiplies duration tokens as today (after
  base duration override); `Config.appearance.curvePreset` transforms the
  effective curve tokens as today (`"material"` uses the token curve; other
  presets keep their existing fixed-curve behavior). `frameRadius` and font
  families come from `Config.forScreen(screen)` as above.
- Sanitization: ignore unknown keys and values of the wrong type/non-finite;
  radii/spacing/durations must be non-negative finite numbers, font sizes
  positive finite numbers, weights finite numbers; curve arrays must contain
  finite numbers in a length Qt's `BezierSpline` accepts (multiple of 6, at
  least 6). Invalid entries fall back to the next layer/default. Defaults are
  exposed read-only for future Nexus reset UI.

### 5. `Appearance.qml` and per-monitor token consumption

`Appearance.qml` keeps `fallback` colors untouched and owns a global
`SparseJsonLayer` for `~/.config/isleap-shell/tokens.json` plus lazy
per-screen token layers for `monitors/<screen>/tokens.json`. It exposes:

- The existing global properties `radii`, `spacing`, `fonts`, `anim` backed by
  reactive token proxies reading the global token layer/defaults (so global
  `tokens.json` edits apply live everywhere using the global `Appearance`
  API).
- `Appearance.forScreen(screenName)` returning a cached root object with
  `radii`, `spacing`, `fonts`, `anim` proxies for that screen;
  `Appearance.forScreen("")` returns the global token root proxy (writes go
  to `tokens.json`); invalid non-empty screen names return a read-only
  global-fallback token proxy with writes ignored.
- `Appearance.loadError` (global tokens file error), `Appearance.screenError(screenName)`,
  `Appearance.resetOption(screenName, dottedPath)`,
  `Appearance.resetScreen(screenName)` (for `""`, resets global token
  overrides back to built-in defaults), and `Appearance.isGlobalOnly(path)`.

Token consumption across QML:

- Every QML file that references per-monitor tokens
  (`Appearance.radii.*`, `Appearance.spacing.*`, `Appearance.fonts.*`) gets a
  local screen-resolved `screenTokens` proxy (same `QsWindow.window` screen
  convention; root/floating windows may use their explicit screen name) and
  replaces those references with `screenTokens.*`. Shared components in
  `quickshell/components/` resolve it internally so existing call sites do
  not need prop drilling. Files that only use `Appearance.anim`,
  `Appearance.fallback` or `Appearance.applyPreset` keep using the global
  singleton (animation tokens and colors are global).
- This includes shell surfaces and shared components, and the existing
  settings/file-manager QML files that reference radii/spacing/fonts so their
  rendering follows the window's monitor. Existing settings logic still edits
  only global config keys as agreed.
- A static test can enforce that no QML file other than `Appearance.qml`
  directly references `Appearance.radii`/`spacing`/`fonts`, and that shell
  surface config reads go through `screenCfg`/`Config.forScreen` rather than
  the global config singleton.

## Slice 5 integration

Slice 5 adds new per-screen shell files (`modules/background/*`,
sidebar/utilities components, status toasts) and shared drawer/host changes.
They must use `screenCfg` for per-monitor config keys (`background.*`,
`sidebar.*`, `utilities.*`, `notifications.*`, `bar`/`drawers` geometry,
`paths.*` media images, etc.) and `screenTokens` for radii/spacing/fonts, and
must be included in the migration/static checks once present. Implementation
should start from a tree containing slice 5 (or rebase onto it before the
migration tasks) to avoid overwriting its files and conflicts in
`DrawerHost`/`Drawers`/`Config` consumers.

## Testing and verification

- Node tests for `ScreenConfig.js`/`Tokens.js`: path set/delete/prune/clone,
  override resolution precedence, global-only read/write rejection, malformed
  layer parsing, sparse write payload shape, unknown-key preservation, token
  sanitization/defaults, per-monitor ignores `anim`, duration scaling and
  curve preset transformations, token proxy precedence.
- Static component tests: per-monitor token/config references use
  `forScreen`/`screenTokens`/`screenCfg` in shell files, no regressions in
  existing config schema/settings-defaults tests, file-size guard covers new
  foundation files, and `Appearance.forScreen`/`Config.forScreen` APIs are
  wired.
- Shell smokes: add `tests/per-screen-smoke.sh` using an isolated temporary
  `HOME`/state directory (never the real config): start with global config +
  per-monitor override files and assert an observable per-monitor effect via
  existing IPC (e.g. global `launcher.enabled: false`, focused screen's
  overlay `launcher.enabled: true` -> drawer toggle opens); start cleanly with
  malformed per-monitor/token files; start cleanly with global and
  per-monitor `tokens.json` overrides. Run `node --test tests/js`,
  `qml-smoke.sh`, `launcher-smoke.sh`, `drawers-smoke.sh`,
  `popouts-smoke.sh`, and file-size checks.
- Manual spot-check: set a per-monitor bar edge/color-neutral token/radius and
  confirm only that screen changes, live reload works, and global settings UI
  still edits global values.

## README

Document: per-monitor config path and sparse inheritance/reset behavior; the
global-only key list; malformed-file behavior; `tokens.json` schema/defaults,
per-monitor support, global-only animation tokens, precedence with
`animScale`/`curvePreset`/`frameRadius`/font families; existing settings
window still edits global config until Nexus; no C++ plugin needed.

## What's left to the builder

- Exact helper/function names and internal split of `ScreenConfig.js` vs
  `Tokens.js` (keep new files ≤300 lines and testable in Node).
- Whether lazy screen layers are created with `Component.createObject` or a
  pre-declared per-screen creation pattern, as long as `forScreen` is lazy,
  cached, and reactive; verify `FileView` load timing with `blockLoading`.
- Exact wording of internal comments and the minor migration order of QML
  files (group by surface so each commit leaves the shell starting cleanly).
- Mechanical choice of local helper property names (`screenCfg`,
  `screenTokens`, `windowScreenName`) as long as collision-free per file.
