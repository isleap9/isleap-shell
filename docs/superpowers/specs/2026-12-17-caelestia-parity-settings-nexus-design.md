# Caelestia parity — Settings / Nexus (slice 7) design

Date: 2026-12-17
Status: proposed
Reference: caelestia-shell v2.6.0 (source tarball extracted at
`/tmp/opencode/caelestia-src`)
Depends on: slices 1–6 (foundations, bar/popouts, launcher, dashboard/drawers,
sidebar/utilities/background, per-monitor config + shell tokens)

## Intent and why

Slices 1–6 added the Caelestia v2.6.0 settings keys, services, shell surfaces
and per-monitor config/token layers, but deliberately deferred their settings
UI to this slice. Today `Config.qml` declares ~335 properties and only ~115
config paths are referenced by the 14 settings pages; whole sections
(`sidebar.*`, `utilities.*`, `background.*`, `osd.*`, `session.*`, most
notification policy/grouping keys, idle/battery, apps, paths, service tuning)
exist only in `config.json`. The settings window also still edits only the
global config proxy: there is no monitor selector, no override indicator or
reset, no malformed-layer error banner, and no token editor, even though slice
6 provides `Config.forScreen` / `Appearance.forScreen` / `resetScreenOption` /
`resetScreen` / `isGlobalOnly` and live `SparseJsonLayer` files.

This slice closes those deferred non-goals. It keeps isleap's own floating
settings window (1100×760, left navigation with cross-page search, right panel
of cards/rows) rather than porting Caelestia's separate Nexus window, and uses
the Caelestia Nexus pages as a checklist for features/settings coverage.

## Goals

- Add a **scope selector** (Global + each Quickshell screen) for pages that
  edit per-monitor settings. In Global scope controls edit the global config
  as today; in a monitor scope controls bind the cached per-screen config/token
  proxies, writing sparse overrides (`monitors/<screen>/config.json`,
  `monitors/<screen>/tokens.json`). Global-only keys are visibly locked in
  monitor scope; effective per-key overrides show an indicator/reset action;
  a "Reset monitor" action clears the selected monitor's config + token
  overlays; malformed overlay files show an error banner and disable editing
  for that monitor (writes remain safe/ignored).
- Add a **Tokens** page: edit radii, spacing and typography (sizes/weights plus
  the per-monitor `fontUi`/`fontMono` config values) for Global or the
  selected monitor, and global-only animation duration/curve tokens, with
  per-token reset/default values and live preview.
- Add new settings pages/cards for every live setting added in slices 1–6:
  **Background** (desktop clock + visualiser), **Sidebar**, **Utilities**
  (cards, quick toggles, status-toast event flags/fullscreen mode, VPN
  providers, game-mode Hyprland overrides), **OSD**, **Session** (power menu
  icons/commands/drag/vim + session GIF path), **Apps** (default app commands,
  bar logo), **Power** (idle timeouts + battery warning levels), **Language &
  Region** (weather units, data units, clock format, language note), plus
  expanded **Services**, **Notifications**, **Launcher**, **Dashboard**, **Bar**,
  **Launcher/Library** and **About** (system info) coverage. Every live key
  has a control; complex list/map/object values get focused reusable editors.
- Keep settings live and persistent: every control writes through the active
  scope proxy (global or screen layer) or the token APIs immediately and the
  shell reacts live; per-page reset remains for Global scope; defaults mirror
  `Config.qml` in `SettingsDefaults.js`.
- Update cross-page search entries, page metadata, README and tests (scope
  API/helper tests, settings coverage, search validity, file-size cap, settings
  smoke opening every page).
- Split already-oversized settings pages/files we must touch (BarPage,
  DashboardPage, SettingsSearch, SettingsDefaults, SettingsWindow content) so
  each settings file stays ~≤300 lines.

## Non-goals

- No separate Caelestia-style Nexus window, no navigation-subpage rewrite of
  the settings window; isleap's existing left-nav + card pages stay.
- No Caelestia Nexus connectivity/management pages for Network, Connected
  devices/Bluetooth, Audio devices/streams, Updates or Plugins: isleap already
  manages these through bar popouts, the control center and the `isleap` CLI.
- No lock-screen settings page/UI in this slice; `lock.*` keys and
  `paths.lockNoNotifsPic` are consumed/configured by the later Lock slice
  (which can add its page using the scope pattern introduced here).
- Do not implement or expose config keys that have no consumer in the merged
  tree yet (verified by grep) as active controls: `appearance.transparency.*`,
  `appearance.customSeed`, `general.language` (English only),
  `general.showOverFullscreen`, `background.desktopClock.background.blur`,
  `background.visualiser.blur`, `nexus.wallpapersPerRow`,
  `nexus.maxNetworksShown`, `launcher.maxWallpapers`,
  `services.smartScheme`, `services.sensorUnits`, `services.gpuType`, and
  `lock.*`/`paths.lockNoNotifsPic`. (A short note in the relevant card/README
  explains the unsupported keys; no dead toggles.)
- Do not duplicate or overwrite the concurrent in-shell wallpaper-engine
  slice (`docs/superpowers/specs/2026-12-17-caelestia-parity-wallpaper-engine-design.md`,
  committed on `main` as `9d7dac5`): that slice owns `WallpaperPage`'s global
  "In-shell wallpaper" (`background.wallpaperEnabled`) and "Transition"
  (`background.wallpaperTransition`) controls, the wallpaper window/engine and
  the `background.wallpaper*` limitation wording. This slice leaves those
  global controls to it. If the wallpaper-engine implementation has landed
  when Settings work begins, keep/merge its WallpaperPage controls untouched
  and additionally add per-monitor scope support for those two keys in
  `BackgroundPage` (moving them out of the dead-key note); if it has not
  landed, leave them for that slice and note the dependency. Re-read shared
  files (`WallpaperPage.qml`, `README.md`, tests) before editing; never revert
  its changes.
- No new `config.json` keys, no changes to defaults/schema/token schema, no
  config/token file format changes, no new packages, no C++ plugin, no i18n
  translation work, no shell behavior changes outside supporting the new
  settings/scope APIs and fixing token write handling needed by the editor.
- Do not edit the user's real `~/.config/isleap-shell` or state files during
  tests; never stage `AGENTS.md`/`PROMPTS.md`.

## Constraints

- Follow `AGENTS.md`: fresh code, verify Quickshell 0.3.2/Qt APIs against
  installed types, one concern per file and ~≤300 lines (new files enforced in
  `tests/js/file-size.test.mjs`), English UI text, `Colors.*`/`Appearance.*`
  tokens, `MaterialIcon`, `StyledRect`, `StateLayer`, `Anim`/`CAnim`, existing
  components. Use the window's `Appearance.forScreen(window screen)` tokens for
  rendering, as existing pages do.
- Work in the isolated slice worktree based on `main` at `9d7dac5` (contains
  the committed wallpaper-engine design doc); commit each working step staging
  only that step's files. A concurrent session may implement the in-shell
  wallpaper-engine slice on `main` while this slice runs: touch shared files
  additively, re-read before editing, never revert its commits/edits, and
  integrate its `WallpaperPage` controls as described in Non-goals when
  present.
- Preserve existing settings page ids (`appearance`, `wallpaper`, `animations`,
  `bar`, `monitors`, `drawers`, `notifications`, `launcher`, `dashboard`,
  `files`, `keybinds`, `cli`, `services`, `about`) and CLI/settings IPC
  contracts (`Settings.showPage`, `isleap shell settings page <id>`).
- Existing global settings behavior, tests (`node --test tests/js`, qml,
  launcher, drawers, popouts, notifications, sidebar-utilities, per-screen
  smoke scripts) stay green and clean; shell scripts run sequentially.
- Slice 6 API contracts: `Config.forScreen(screen)`, `screenError`,
  `resetScreenOption(screen, dottedPath)`, `resetScreen(screen)`,
  `isGlobalOnly(path)`; `Appearance.forScreen(screen)`, `screenError`,
  `resetOption(screen, dottedPath)`, `resetScreen(screen)`, `isGlobalOnly(path)`;
  invalid non-empty screen names return read-only global-fallback proxies; only
  `""` is the writable global root. Config `resetScreenOption`/`resetScreen`
  ignore `""`/invalid names; token APIs support `""` for global overrides.

## Approaches considered

- **A — Extend the existing settings window with a global/monitor scope
  (chosen):** keep isleap's 14-page floating window, add `SettingsScope` +
  scope selector + per-row override controls + new pages/expanded cards and a
  Tokens page, organized like Caelestia Nexus's coverage but in isleap's
  design. Full per-monitor/token editing, no duplicate window, preserves all
  existing settings pages/IPC/CLI. Cost: many existing pages must be bound to
  the scope proxy and oversized pages split.
- **B — Port Caelestia's separate Nexus window** (glass/blob window, nav pane,
  page registry, subpages and connectivity managers): rejected — duplicates
  the existing settings window, loses isleap's pages/extensions, and Network/
  Bluetooth/Audio management duplicates existing popouts/CLI.
- **C — Config-coverage pass only** (add missing controls to existing pages,
  leave monitor selector/tokens for later): rejected — leaves slice 6's
  `forScreen`/reset/load-error APIs and per-monitor/token files edited only by
  hand, contradicting the slice-6 design that deferred these to Settings/Nexus.

For per-monitor editing inside approach A:
- **Single reactive scope singleton (chosen):** `SettingsScope` stores the
  selected scope (`""` = Global, or screen name) and exposes a reactive
  `config` proxy and token helpers; pages bind a local `readonly property var
  cfg: SettingsScope.config` and write `cfg.section.key = value`. Changing the
  scope rebinds every page live; no per-page widget rebuild code.
- **Per-page duplicate proxy parameters threaded through every card:**
  rejected — noisy and error-prone across ~20 pages.

## Design

### 1. Introspection APIs and `SettingsScope`

Small pure/config additions needed by the UI:

- `quickshell/services/SettingsScope.qml` (new `pragma Singleton` under
  `qs.services`, so all pages already importing `qs.services` can use it):
  - `property string screen: ""` (selected monitor name; default Global).
  - `readonly property var screens`: current screen names from
    `Quickshell.screens` (`{ name }` / strings), updated reactively; if the
    selected screen disappears, fall back to `""`.
  - `readonly property bool isScreen: screen.length > 0`.
  - `readonly property var config`: `isScreen ? Config.forScreen(screen) : Config`.
  - `readonly property var tokens`: `Appearance.forScreen(screen)` (or token
    helper methods).
  - `readonly property string configError`: `isScreen ?
    Config.screenError(screen) : Config.loadError`; `readonly property string
    tokenError: Appearance.screenError(screen)`; `readonly property string
    error`: first non-empty, prefixed with which file ("config.json: …" /
    "tokens.json: …") for the banner; `readonly property bool readOnly:
    isScreen && error.length > 0`.
  - `select(name)`: switch scope to valid screen or `""`; `isGlobalOnly(kind,
    path)` (`kind` `"config"`/`"token"`), `isOverridden(kind, path)`,
    `resetOverride(kind, path)`, `resetMonitor()` (only in screen scope;
    calls `Config.resetScreen(screen)` and `Appearance.resetScreen(screen)`).
  - `tokenValue(path)` / `setToken(path, value)` forwarding to the new token
    APIs for the active scope; `tokenKind`.
- `Config.qml`: add `hasScreenOverride(screenName: string, dottedPath: string):
  bool` — true only when the cached screen layer exists, has no load error,
  the path is not global-only, and the layer's raw override at `dottedPath`
  resolves as an effective override (same JSON kind as the global value, same
  rule as `ScreenConfig.resolveOverride`; false for `""`, invalid names, and
  unknown/object-section paths). Add a pure helper in `ScreenConfig.js` (e.g.
  `hasEffectiveOverride(overrides, path, globalValueOrKind)`) with Node tests.
- `Appearance.qml` + `Tokens.js`: add
  - `tokenValue(screenName: string, dottedPath: string): var` — effective raw
    token value for `radii.*`/`spacing.*`/`fonts.*`/`anim.*` (global overrides
    then defaults; screen overrides for non-global-only paths; never applies
    `animScale`/curve presets — the token editor shows raw token defaults and
    notes that Animations → Motion scale/preset still transform durations and
    curves at runtime). Invalid/unknown path/name returns `undefined`/global
    fallback consistently with slice 6 rules.
  - `setToken(screenName: string, dottedPath: string, value): bool` — validates
    through `Tokens.validValue` and path rules; writes sparse override to the
    global `tokens.json` layer for `""` (including global-only `anim.*`/curves)
    or to the monitor token layer for a valid screen; rejects invalid values,
    global-only paths on a screen layer, malformed layers (loadError), and
    invalid screen names; returns whether it wrote. (Also fix
    `Tokens.makeRoot`'s `writeToken` so a global layer can accept global-only
    `anim.*` writes while screen layers still reject them, keeping proxy
    writes consistent; add token tests.)
  - `hasTokenOverride(screenName: string, dottedPath: string): bool` — true
    when an effective (valid-value) override exists in the selected layer
    (global layer for `""`, screen layer for a monitor; false for global-only
    paths on a screen layer).
  - Keep `resetOption(screen, dottedPath)` working for both layers (already
    does) and `resetScreen(screen)` (already does); screen `""` targets
    `tokens.json`.
- Pure functions in `ScreenConfig.js`/`Tokens.js` (path resolution, validation,
  override detection, global-only checks) are Node-tested; QML singletons keep
  their existing slice-6 behavior for all callers.

### 2. Settings window scope UI and reset/error behavior

- `SettingsPages.js` page metadata gains `perScreen: boolean` (true for pages
  with at least one per-monitor live key: `background`, `tokens`, `bar`,
  `drawers`, `sidebar`, `utilities`, `osd`, `notifications`, `session`,
  `launcher`, `dashboard`; false for global-only pages `appearance`,
  `wallpaper`, `animations`, `monitors`, `files`, `apps`, `power`, `language`,
  `services`, `keybinds`, `cli`, `about`). Add new page entries (ids below)
  with titles/subtitles/icons/keywords (search uses them).
- `SettingsHeader.qml`: when the current page has `perScreen`, show a
  `ScopeSelector` pill/dropdown (new `modules/settings/ScopeSelector.qml`):
  `public`/`monitor` icon + "Global" or selected screen name + chevron; menu
  lists "Global" and each screen with a check on the active scope. Beside it,
  when `SettingsScope.isScreen` show a compact destructive "Reset monitor"
  action (`IconButton`/pill with `restore` icon, calls
  `SettingsScope.resetMonitor()`); "Reset page" remains visible only in Global
  scope (it keeps calling each page's existing `resetPage()`). Header adjusts
  width so title/subtitle elide cleanly at the minimum window width.
- `modules/settings/ScopeErrorBanner.qml`: visible under the header when the
  current page is `perScreen` and `SettingsScope.error.length > 0`; error
  container styling (`Colors.error_container`/`on_error_container`), warning
  icon, text "Monitor overrides could not be loaded — editing is disabled
  until the file is fixed" plus the error detail and the overlay path
  (`~/.config/isleap-shell/monitors/<screen>/…`). While `SettingsScope.readOnly`
  is true, all scope-managed controls are disabled (the page loader's content
  is disabled for `perScreen` pages except the scope selector/banner; writes
  are also refused by the layers themselves).
- `components/SettingRow.qml` gains optional scope props (existing callers
  unchanged): `property string scopePath: ""`, `property string scopeKind:
  "config"` (also accept `"token"`); when `scopePath` is set:
  - `locked`: in monitor scope and `SettingsScope.isGlobalOnly(kind, path)` —
    row disabled, with a small "Global only" pill/badge in the control slot;
  - `overridden`: `SettingsScope.isOverridden(kind, path)` — show a small
    override indicator and a 28 px `restart_alt`/`undo` icon action that calls
    `SettingsScope.resetOverride(kind, path)` (in monitor scope for effective
    screen overrides, or in Global scope for global token overrides);
  - disabled/opacity 0.45 when `locked` or `SettingsScope.readOnly`.
  For cards/list editors not using `SettingRow`, reuse `ScopeOverrideBadge`
  (small component for indicator/reset) and bind `enabled` to
  `!SettingsScope.readOnly` / global-only lock as appropriate.
- Page binding convention: pages with per-monitor keys add `readonly property
  var cfg: SettingsScope.config` instead of reading/writing `Config.*` for all
  scoped controls (in Global scope `SettingsScope.config` is the global adapter,
  so existing semantics are unchanged); global-only controls in mixed pages
  stay on global `Config` (or use scope marker only) and bind `enabled:
  !SettingsScope.isScreen` via `SettingRow.scopePath` where convenient.
  Reset functions (`resetPage()`) continue resetting global values via
  `Config.*`/`Defaults.*` (called only in Global scope); per-monitor reset is
  `SettingsScope.resetMonitor()` / per-row reset.
- `SettingsWindow.qml`: extract the right-panel header/flickable/loader/scroll
  wiring into a focused component (e.g. `SettingsContent.qml` /
  `SettingsPageLoader.qml`) to stay ≤300 lines while adding the scope selector,
  error banner, per-page binding and new page components. Keep the Loader
  switch or switch to a page-component map; every new page id resolves to its
  component.
- `SettingsSearch.js`: add entries for every new page and new control (monitor
  scope/tokens/overrides, background clock/visualiser, sidebar, utilities,
  cards, quick toggles, VPN, game mode, OSD, session, apps, idle/power,
  language/units, expanded notification/launcher/dashboard/bar/services
  controls). If the index grows beyond ~300 lines, split entries per section
  into `.pragma library` files and keep `SettingsSearch.js` as the lookup
  facade with the same `find(query, pages)` API. Search result selection still
  switches page; scope selection persists.
- `SettingsDefaults.js`: ensure every new page/control has defaults matching
  `Config.qml` (most keys already exist there; add any missing, e.g. paths/
  nexus/general values needed by new reset functions). If it exceeds ~300
  lines, split defaults into focused modules imported by the facade while
  keeping `Defaults.<section>` access used by pages.

### 3. Tokens page (`pages/TokensPage.qml` + token row components)

- Uses `SettingsScope` token helpers (`tokenValue`/`setToken`/`isGlobalOnly`/
  `resetOverride`) with `SettingRow { scopeKind: "token"; scopePath: ... }`.
- Cards:
  - **Radii**: sliders/steppers for `radii.iconHover`, `small`, `medium`,
    `card`, `cardLarge`, `drawer`, `flare` (0–64 px, step 1) with live preview
    chip/rect using current values. The frame radius is not a token-file key:
    it follows `appearance.frameRadius` and is edited with `frameThickness` in
    Bar → "Bar & frame" (show a read-only note/current value here pointing to
    Bar settings; do not duplicate the editable control).
  - **Spacing**: `spacing.xs`, `sm`, `md`, `lg`, `xl`, `xxl` (0–64 px step 1).
  - **Typography**: font family text fields bound to the scoped config proxy
    (`appearance.fontUi` → Rubik, `appearance.fontMono` → JetBrains Mono;
    scopePath `appearance.fontUi`/`fontMono` on `"config"`), plus token sizes
    (`fonts.body`, `secondary`, `caption`, `sectionTitle`, `pageTitle`,
    `clock`, `terminal`, ranges sensible e.g. 8–200) and weights
    (`weightLight`, `weightRegular`, `weightMedium`, 100–900 step 100), with a
    small specimen preview.
  - **Motion (Global only)**: when a monitor scope is selected these rows show
    the "Global only" locked state (tokens `anim.*` are global-only); global
    edits write `tokens.json` via `Appearance.setToken("", path, value)`.
    Duration tokens (`small`, `normal`, `large`, `extraLarge`, `fastSpatial`,
    `defaultSpatial`, `slowSpatial`, `fastEffects`, `defaultEffects`,
    `slowEffects`, ms, step 10, non-negative) show a note that
    Animations → Motion scale/preset still applies transforms at runtime; curve
    tokens (`anim.curves.<name>` for all 12 curves) edit as 6/12-number
    comma-separated fields validated by `Tokens.validValue` with inline error
    state (invalid text not written; shows "invalid curve" hint) and reset to
    default; reset actions per row clear the override.
  - Shows token layer errors through the shared scope banner (monitor scope) or
    a global token error note when `Appearance.loadError` is non-empty in
    Global scope; invalid writes are not committed.

### 4. New pages

All new pages use existing `Card`/`SettingRow`/`SettingsSlider`/
`SettingStepper`/`SettingDropdown`/`SettingTextField`/`M3Switch` patterns,
`Reset page` in Global scope via `Defaults`, and scope rows as described.
Complex editors live in `modules/settings/editors/` and stay ≤300 lines.

- **`pages/BackgroundPage.qml`** (`id: "background"`, perScreen):
  - Background card: `background.enabled`; plus `background.wallpaperEnabled`
    and `background.wallpaperTransition` when the concurrent wallpaper-engine
    slice has landed (options from its `WallpaperTransition.options` helper;
    canonical writes), noting the global controls live in Settings →
    Wallpaper.
  - Desktop clock card: `background.desktopClock.enabled`, `.scale` slider
    (0.25–3), `.position` dropdown/chips for the 9 positions
    (`top-left` … `bottom-right`), `.invertColors`, clock plate
    (`background.enabled`, `background.opacity` 0–1), shadow
    (`shadow.enabled`, `shadow.opacity` 0–1, `shadow.blur` 0–2). Note line:
    backdrop blur is not supported.
  - Visualiser card: `visualiser.enabled`, `.autoHide`, `.rounding` (0–3),
    `.spacing` (0–4), `.centerGap` (0–0.8).
- **`pages/SidebarPage.qml`** (`id: "sidebar"`, perScreen):
  - Behaviour card: `sidebar.enabled`, `sidebar.showOnHover`,
    `sidebar.minHoverThreshold` (0–1000 px), `sidebar.dragThreshold`
    (0–300 px).
  - Empty state card: `paths.noNotifsPic` path text field (with browse via
    existing `FilePicker` if available, else text field).
- **`pages/UtilitiesPage.qml`** (plus split card components in
  `pages/utilities/`; `id: "utilities"`, perScreen):
  - General card (scoped): `utilities.enabled`, `showOnHover`, `maxToasts`
    (1–10); cards switches `utilities.cards.keepAwake`, `.recorder`,
    `.quickToggles`.
  - Quick toggles card (scoped): reorderable/toggleable list of the 8 known
    ids (`wifi`, `bluetooth`, `mic`, `settings`, `gameMode`,
    `wallpaperPlaying`, `dnd`, `vpn`) editing `utilities.quickToggles` as
    `{ id, enabled }` in order; preserve unknown entries if present
    (builder uses existing reorder patterns).
  - Status toasts card (global-only rows): `utilities.toasts.fullscreen`
    dropdown (`off`, `important`, `all`) and the 12 boolean event flags
    (`configLoaded`, `chargingChanged`, `gameModeChanged`, `dndChanged`,
    `audioOutputChanged`, `audioInputChanged`, `capsLockChanged`,
    `numLockChanged`, `kbLayoutChanged`, `kbLimit`, `vpnChanged`,
    `nowPlaying`) with labels; marked global-only in monitor scope.
  - VPN card (global-only): `utilities.vpn.enabled`, `selectedProvider`
    dropdown from provider entries, `VpnProvidersEditor` for
    `utilities.vpn.providers` rows (`id` read-only/generated, `name`,
    `displayName`, `interface`, `connectCmd`/`disconnectCmd` argv token
    lists), add/remove/reset provider actions using the fields consumed by
    `VpnProviders.resolveProvider`.
  - Game mode card (global-only): `GameModeOptionsEditor` for
    `utilities.gameMode.options` map (`hyprland:option` key + scalar value
    rows, add/remove, reset to `Defaults.utilities.gameMode.options`).
- **`pages/OsdPage.qml`** (`id: "osd"`, perScreen): `osd.enabled`,
  `osd.hideDelay` (ms), `osd.enableBrightness`, `osd.enableMicrophone`,
  `osd.showOnHover`.
- **`pages/SessionPage.qml`** (`id: "session"`, perScreen):
  - Behaviour: `session.enabled`, `session.dragThreshold`,
    `session.vimKeybinds`.
  - Power menu icons: `session.icons.logout`, `.shutdown`, `.hibernate`,
    `.reboot` text fields (Material Symbols names).
  - Power commands: `session.commands.logout`, `.shutdown`, `.hibernate`,
    `.reboot` using `StringListEditor` (argv tokens, e.g. `systemctl`,
    `hibernate`).
  - Session GIF card (scoped): `paths.sessionGif` path field and
    `general.sessionGifSpeed` numeric/slider field (both per-monitor per
    slice 6 and read through `screenCfg` by `PowerMenu.qml`).
- **`pages/AppsPage.qml`** (`id: "apps"`, global-only):
  - Default applications card: `general.apps.terminal`, `.audio`, `.playback`,
    `.explorer` via `StringListEditor` (argv lists, e.g. `foot`).
  - Appearance/logo card: `general.logo` path text field with preview/browse
    (bar distro/logo image, consumed by `OsIcon`).
- **`pages/PowerPage.qml`** (`id: "power"`, global-only):
  - Idle card: `general.idle.inhibitWhenAudio`,
    `general.idle.inhibitWhenCharging`, `general.idle.lockBeforeSleep`;
    `IdleTimeoutsEditor` editing `general.idle.timeouts` objects (`enabled`,
    `timeout` seconds, `idleAction`, `returnAction` — string or argv list,
    `inhibitWhenAudio`, `inhibitWhenCharging`, `respectInhibitors`) add/
    remove/reset.
  - Battery card: `general.battery.criticalLevel` stepper (0–100 %);
    `BatteryWarnLevelsEditor` editing `general.battery.warnLevels` objects
    (`level`, `title`, `message`, `icon`, `critical`) add/remove/reset.
  - (GIF speeds are per-monitor and live on Session — `general.sessionGifSpeed`
    — and Dashboard → Media — `general.mediaGifSpeedAdjustment`.)
- **`pages/LanguageRegionPage.qml`** (`id: "language"`, global-only):
  - Language card: UI language row disabled/note "English only — translation
    infrastructure is not part of this shell yet" (does not write
    `general.language`).
  - Units & time card: `services.weatherUnits` dropdown (`auto`, `celsius`,
    `fahrenheit`, `kelvin`), `services.dataUnits` (`binary`, `decimal`),
    `services.clockFormat` (`auto`, `twelveHour`, `twentyFourHour` labels
    matching `Units.js`); note that legacy `services.sensorUnits`/`gpuType`
    are not wired in isleap.
- **`pages/ServicesPage.qml`** (existing page, expanded; maybe split into
  `pages/services/*` cards; global-only):
  - Keep Optional services (`services.weather`, `services.battery`) and Live
    status cards.
  - Polling card: `dashboard.mediaUpdateInterval` (ms, 100–2000 step 50),
    `dashboard.resources.intervalMs` (ms, 500–10000 step 100),
    `nexus.networkRescanInterval` (ms, 5000–120000 step 1000).
  - Media & lyrics card: `services.lyricsBackend` (`auto`, `local`, `lrclib`,
    `netease` per `Lyrics.qml`), `services.defaultPlayer` text field,
    `PlayerAliasesEditor` for `services.playerAliases` rows (`from`, `to`),
    `paths.lyricsDir` path field.
  - Input increments card: `services.audioIncrement` and
    `services.brightnessIncrement` shown as percentages (1–50%, stored
    fractions), `services.maxVolume` percentage (50–200%, stored fraction).
  - Service tuning card: `services.visualiserBars` (10–120 step 2); note on
    unwired keys `smartScheme`/`sensorUnits`/`gpuType`.
- **`pages/AboutPage.qml`** (existing): add a read-only System information
  card using existing `SystemInfo` (hostname, OS name/id, user) plus version
  info already present; do not invoke privileged commands.

### 5. Expanded existing pages

- **`pages/NotificationsPage.qml`** (perScreen, split into cards if needed):
  - Toast position/timeout/DND remain; `timeoutMs`, `doNotDisturb`, `expire`,
    `fullscreen` (`on`/`off`), `fullscreenExpireTimeout` (ms),
    `actionOnClick` are global-only; `position`, `clearThreshold` (0–1),
    `expandThreshold` (px), `groupPreviewNum` (1–10), `openExpanded` are
    per-monitor keys using `cfg`.
  - Include descriptions of expire/fullscreen policy behavior from slice 4.
- **`pages/LauncherPage.qml`** (perScreen, split into cards in
  `pages/launcher/`):
  - Existing Results, Prefix modes, Wallpaper picker cards remain; new:
  - Behaviour/opening card: `enabled`, `showOnHover`, `dragThreshold` as
    per-monitor keys; `vimKeybinds`, `specialPrefix`,
    `enableDangerousActions` global-only rows with scope markers.
  - App library card: global-only `StringListEditor`s for
    `launcher.favouriteApps` and `launcher.hiddenApps` (regex/name lists) and
    `useFuzzy` switches (`apps`, `actions`, `schemes`, `variants`,
    `wallpapers`).
  - Actions card: `LauncherActionsEditor` for `launcher.actions` rows
    (`name`, `icon`, `description`, `command` argv list, `enabled`,
    `dangerous`, optional `autocomplete` one of `calc`/`scheme`/`variant`/`wallpaper`
    and `setMode` `light`/`dark` per `LauncherActions.js`), add/remove/reset to
    empty (empty = built-in defaults, note it); empty-list hint.
- **`pages/DashboardPage.qml`** (perScreen, split into `pages/dashboard/`
  cards):
  - Existing tabs/weather/resources/performance; add missing locks:
    `enabled`, `openOnHover`, `showOnHover`, `dragThreshold`,
    `showDashboard`, `showMedia`, `showPerformance`, `showWeather`,
    `showClockSeconds`, `resources.show`, `resources.sparklines`,
    `resources.barModule`, `performance.*` use scoped `cfg`;
    `mediaUpdateInterval`, `weather.*`, `resources.intervalMs` are global-only
    rows; add `paths.mediaGif` path field and `general.mediaGifSpeedAdjustment`
    numeric/slider field (scoped, consumed by `MediaMiniCard.qml`);
  - Weather card adds a global-only `services.weatherLocation` text-field row
    ("Location override") with description that it takes precedence over the
    dashboard city/coordinates (`Weather.qml`/`WeatherHelpers.js`) and empty
    falls back to the dashboard location.
  - Use `MultiSelectChips`/`Segmented`-style chips for `resources.show`
    (`cpu`, `ram`, `storage`).
- **`pages/BarPage.qml`** (perScreen, split into `pages/bar/` cards; currently
  736 lines):
  - Existing layout/behaviour/modules/workspaces/active window/tray/clock/
    status/scroll cards kept; "Bar & frame" also adds the live per-monitor
    `appearance.frameRadius` control beside the existing scoped
    `appearance.frameThickness` row; add missing keys:
    - Popouts: `bar.popouts.activeWindow`, `.tray`, `.statusIcons` toggles.
    - Workspaces advanced: `displayType` and `specialDisplayType` selects
      (`shapes`/`dots`/`icons`/`text`/`numbers` per existing helpers),
      `label`/`occupiedLabel`/`activeLabel` text fields, `capitalisation`
      (`preserve`/`upper`/`lower`), `showWindowsOnSpecialWorkspaces`,
      `ignoredTags` string list, `workspaceIcons`/`specialWorkspaceIcons`/
      `windowIcons` icon-rule editors (`IconRuleListEditor` rows
      `name`/`regex`/`flags`/`icon` matching `IconRules.matchIconRule`).
    - Tray advanced: `tray.iconSubs` (`id`, `icon`, `image` rows) and
      `tray.hiddenIcons` string list (fields as consumed by `Tray.qml`/
      `IconRules.js`).
    - Per-monitor vs global-only rows marked per slice-6 tables (e.g.
      workspace icon lists, ignoredTags, iconSubs/hiddenIcons global-only).
    - `activeWindow` stays per-monitor; clock/status/scroll per-monitor.
- **`pages/AppearancePage.qml`** (global-only): keep existing; add font family
  quick link/controls? Font families live on Tokens page (perScreen); no
  change needed unless `customSeed`/transparency excluded note; ensure
  `appearance.wallpaper/wallpaperDir` remain on Wallpaper page. Add a small
  note that transparency/custom seed are not implemented.
- **`pages/DrawersPage.qml`** (perScreen): bind existing four controls to
  `cfg` with scope rows.
- **`pages/AnimationsPage.qml`** (global-only): keep; add link/note to Tokens →
  Motion for raw duration/curve tokens and explain Motion scale/preset still
  transforms them.
- **`pages/MonitorsPage.qml`, `WallpaperPage.qml`, `FileManagerPage.qml`,
  `KeybindsPage.qml`, `CliPage.qml`**: remain global-only; ensure no
  regressions and add scope-free behavior. MonitorsPage remains Hyprland
  display config.

### 6. Settings catalog, sections, defaults and files

- `SettingsPages.js` sections/pages order (existing ids unchanged, new ids
  added):
  - **Appearance**: `appearance`, `wallpaper`, `background` (new),
    `animations`, `tokens` (new).
  - **Shell**: `bar`, `monitors`, `drawers`, `sidebar` (new), `utilities`
    (new), `osd` (new), `notifications`, `session` (new).
  - **Features**: `launcher`, `dashboard`, `files`, `apps` (new).
  - **System**: `power` (new), `language` (new), `services`, `keybinds`,
    `cli`, `about`.
  Each entry has `perScreen`, `resettable` and keywords updated for search.
- `SettingsDefaults.js` additions for new pages; split if >300 lines.
- `SettingsSearch.js` entries for new pages/controls; split if >300 lines.
- New reusable interactives under `modules/settings/` / `editors/`:
  `ScopeSelector.qml`, `ScopeErrorBanner.qml`, `ScopeOverrideBadge.qml`,
  `StringListEditor.qml`, `LauncherActionsEditor.qml`,
  `VpnProvidersEditor.qml`, `GameModeOptionsEditor.qml`,
  `IconRuleListEditor.qml`, `IdleTimeoutsEditor.qml`,
  `BatteryWarnLevelsEditor.qml`, `PlayerAliasesEditor.qml`,
  `TrayIconSubsEditor.qml` (or combined small editors); each focused and
  ≤300 lines, tested by static/behavior contracts where pure helpers are
  extracted (e.g. list/map edit/prune helpers in `SettingsEditors.js` or
  `ScreenConfig.js`-style `.pragma library`).
- Existing oversized pages touched are split into card components:
  `pages/bar/*`, `pages/dashboard/*`, `pages/launcher/*`, `pages/services/*`
  as needed; new files enforced ≤300 lines in `tests/js/file-size.test.mjs`.
- README updates: remove "settings window edits global config only until
  Nexus" wording from the per-monitor section; document scope selector,
  override badges/reset/errors, Tokens page, new pages, unsupported/dead keys
  list and that Network/Bluetooth/Audio management remains in popouts/CLI.

## Edge cases and failure handling

- **Malformed per-monitor/global token layers:** `SettingsScope.error` surfaces
  the layer error and `readOnly` disables scoped controls; writes are refused
  by `SparseJsonLayer`/proxy/token APIs; switching to Global keeps working;
  global token errors show on Tokens page without breaking other pages.
- **Missing/disappearing screens:** if the selected screen disappears from
  `Quickshell.screens`, `SettingsScope` falls back to Global; invalid names are
  never selectable; `resetMonitor()` is a no-op outside screen scope.
- **Invalid editor input:** numeric fields clamp/validate ranges and never
  write NaN/negative values; curve text accepts only valid 6/12-number arrays
  (invalid shows inline hint, no write); list/object editors preserve valid
  entries and never write malformed JSON shapes; global-only rows cannot be
  written through a screen proxy (markers + proxy guards).
- **Reset behavior:** per-page Reset only applies in Global scope; per-row reset
  removes only that override path in the active layer; Reset monitor clears
  both config + token overlays for the selected screen; Resetting defaults
  never touches other monitors.
- **Search/IPC:** unknown page ids fall back safely as today; every page id in
  `SettingsPages.js` has a loader component and search entries reference only
  existing page ids; IPC `settings showPage` works for all new ids.
- **Performance/resource:** no polling/timers added beyond existing; token/
  config writes are debounced by slice-6 layers; editing updates live through
  existing reactive proxies.

## Testing and verification

- Node unit tests (`tests/js/`):
  - `screen-config.test.mjs` / new `settings-scope.test.mjs` for
    `hasScreenOverride`/effective-override/global-only behavior including
    invalid/malformed layers and global-only paths.
  - `tokens.test.mjs` additions for `tokenValue`/`setToken`/
    `hasTokenOverride` (global incl. anim/curves, screen radii/fonts/spacing,
    screen anim rejection, invalid values/load errors, reset) and global-only
    proxy write fix.
  - `settings-coverage.test.mjs`: enumerate live config keys (sections/leaves
    used by shell) and assert each appears in `SettingsPages.js`/settings QML
    (`scopePath`/`cfg.`/`Config.` patterns) or is in the documented inert
    exclusion list; assert every `SettingsPages.js` id has a loader component
    and every `SettingsSearch.js` entry page exists; assert every new page has
    `perScreen` metadata consistent with whether it reads `SettingsScope.config`
    or token helpers.
  - Static component tests: `settings-scope-ui.test.mjs` for
    ScopeSelector/banner/SettingRow scope props/load-error lock; editors tests
    for pure list/map/curve input helpers (parse/clamp/add/remove/reset) and
    static wiring of each editor; update `file-size.test.mjs` for new settings
    files/dirs and `config-schema.test.mjs` only if needed (no schema changes).
  - Existing helper tests (`screen-config`, `tokens`, `notif-*`, etc.) stay
    green.
- Shell smoke: `tests/settings-smoke.sh` (using `tests/run-shell.sh`, isolated
  temp HOME if needed) opens the settings window and loops
  `ipc settings showPage <id>` for every catalog page id (existing + new),
  verifying clean logs/no WARN/ERROR and no crash; existing qml/launcher/
  drawers/popouts/notifs/sidebar-utilities/per-screen smoke scripts stay
  clean and run sequentially.
- Manual checks on live shell: scope selector on a multi-monitor / virtual
  screen; editing a per-monitor key creates a sparse overlay and only changes
  that screen; global-only rows locked in monitor scope; override indicator
  and row reset; Reset monitor clears both overlay files; malformed
  `monitors/<screen>/config.json` banner + disabled editing; Tokens page edits
  radii/spacing/fonts globally and per-monitor, curves reject bad input;
  every new/expanded page control changes behavior live and survives reload;
  search finds new pages/controls.

## What's left to the builder / builder latitude

- Exact component splits/sizes (keep new files ~≤300 lines; split BarPage/
  DashboardPage/LauncherPage/ServicesPage/SettingsSearch/SettingsDefaults/
  SettingsWindow content as needed).
- Exact visual styling of ScopeSelector, override badge/reset button, error
  banner, list/map editors (use Material 3 tokens/components, accessible
  labels, English strings); exact slider ranges/step values within sensible
  bounds stated above.
- Exact helper function names/signatures inside the new editors and pure
  list/map parse helpers, as long as behavior is tested.
- Exact placement of the "Reset monitor" action (header dropdown item vs icon
  button) as long as it is reachable in monitor scope and confirms/clearly
  resets both overlays.
- Exact wording of unsupported-key notes and README documentation details.
- Whether global token layer error shows as a banner or card note on Tokens
  page (must be visible and informative).
- Test assertions beyond the listed coverage contracts.

## Settled calls (conversation + builder check rulings)

- Per-monitor GIF speeds follow the slice-6 contract: `general.sessionGifSpeed`
  is scoped on Session next to `paths.sessionGif`;
  `general.mediaGifSpeedAdjustment` is scoped on Dashboard → Media next to
  `paths.mediaGif`; Power page is global-only (idle/battery).
- `appearance.frameRadius` is edited with `appearance.frameThickness` in the
  scoped Bar → "Bar & frame" card; Tokens → Radii only notes that frame radius
  follows that config key (no duplicate control).
- Live `services.weatherLocation` gets a global-only "Location override" row
  in Dashboard → Weather, documented as taking precedence over the dashboard
  city/coordinates and empty falling back to them.
- Keep and extend isleap's existing settings window as the Settings/Nexus
  surface; do not port Caelestia's separate Nexus window.
- Do not include Caelestia Nexus Network/Connected devices/Audio/Updates/
  Plugins management pages; existing popouts/control center/CLI cover them.
- Add a Global + per-screen scope selector with sparse per-monitor editing,
  override indicators/per-row reset, monitor reset, malformed-layer error
  banner, and a Tokens page (radii/spacing/fonts per-monitor; animation tokens
  global-only).
- Expose all live settings from slices 1–6 with focused editors; dead/unwired
  keys are not shown as active controls and are documented; Lock keys/settings
  wait for the Lock slice.
- Preserve existing page ids, IPC/CLI settings contracts, global defaults and
  two-stage `Appearance`/`Config` scope semantics.
