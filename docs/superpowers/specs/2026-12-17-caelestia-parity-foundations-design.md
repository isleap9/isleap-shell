# Caelestia parity — shared foundations (slice 1) design

Date: 2026-12-17
Status: proposed
Reference: caelestia-shell v2.6.0 (`/tmp/caelestia-src/caelestia-shell-v2.6.0`, revision `e357dfb`)

## Intent and why

isleap is a fresh, pure-QML Quickshell shell whose goal is to reproduce the
Caelestia v2.6.0 experience — every feature, setting and behaviour — with
isleap's own edits (frame layout, bar on any edge, control centre, file
manager, CLI, wallpaper grid) kept on top. The parity audit split the work
into an ordered series of slices. This is slice 1: the shared foundations
that every later slice depends on.

Why foundations first: almost every missing surface needs a service or a
config key that does not exist yet. Bar popouts and Nexus pages need full
NetworkManager/VPN state; utilities and the sidebar need a recorder service,
an idle-inhibit state and a shell toast service; the lock screen and session
menu need a session manager and idle-timeout daemon; the dashboard
visualiser needs an audio-reactive cava provider; settings and lock need the
Caelestia config keys to exist in `config.json`.

## Goals

- Extend `config/Config.qml` (`~/.config/isleap-shell/config.json`) with all
  Caelestia v2.6.0 settings not yet represented, without renaming or breaking
  existing isleap keys.
- Add the missing shared services:
  - `Time`, `Units`, `SessionManager`, `Toaster`, `Recorder`, `Cli`
  - `Nmcli` (full NetworkManager state/operations) with existing
    `Network.qml` kept as a compatible facade
  - `Vpn` with configurable providers and built-in adapters
  - `Cava` (audio-reactive visualiser values from the `cava` CLI)
  - extensions to `Audio`, `Brightness`, `Player`, `Weather`, `Lyrics`, `Hypr`
- Add the missing daemons: `BatteryMonitor`, `IdleInhibit`, `IdleMonitors`,
  and upgrade `GameMode` to the full Caelestia option-override behaviour.
- Add their IPC handlers (`toaster`, `brightness`, `idleInhibitor`,
  `gameMode`, `audio`).
- Keep the shell starting with no errors/warnings after every step, and keep
  every existing UI surface working unchanged.

## Non-goals (this slice)

- No new visible panels/pages: sidebar, utilities, lock screen, settings
  pages, background desktop clock/visualiser UI, bar popouts, window info.
  (`Cava` and `Toaster` services are built here; their UI arrives with the
  slices that own them.)
- Notifications persistence/grouping model and UI — lands with the
  notifications/sidebar slice. This slice only adds the config keys and the
  `Hypr` fullscreen helpers it will need.
- Beat tracker (dashboard/media slice), wallpaper transition shaders,
  wallpaper desktop clock, translation/i18n infrastructure, Qalculate
  calculator, per-screen config override files, `tokens.json` config.
- No new C++ plugin or build step; no new packages installed by the agent
  (existing tools only; missing optional tools degrade gracefully).
- Existing flows stay as they are until their slice: `isleap lock` and the
  power menu keep using hyprlock/systemctl directly (except as noted for
  `SessionManager`), `PowerMenu` layout and behaviour are untouched.

## Constraints

- Follow `AGENTS.md`: fresh code (Caelestia is GPL-3.0 inspiration only),
  verify every Quickshell API against the docs/types available for installed
  Quickshell 0.3.2, one concern per file around 300 lines, `qs -c isleap`
  clean after each step, commit after each working step.
- Pure QML + existing CLI tools; no compiled QML plugin.
- Machine has (verified): `nmcli` (NetworkManager 1.58.1), `cava` 1.0.0,
  `gdbus` (glib2), `loginctl`/`systemctl`, `brightnessctl`, `ddcutil`,
  `gpu-screen-recorder`, `qalc`, `grim`/`slurp`, `wl-copy`. Not installed
  (optional, feature hides/degrades): `fprintd`, `howdy`, `visage`,
  `asdbctl`.
- Hyprland 0.55+ with Lua config; no hyprlang.
- Login shell is fish; scripts start with `#!/usr/bin/env bash` if created.

## Approaches considered

- **Config schema**: extend the existing single `Config.qml` FileView +
  JsonAdapter in place, keeping every existing isleap key and adding the
  missing sections/keys (chosen). Rejected: switching to Caelestia's
  `shell.json` layout (breaks existing user config, settings UI and every
  consumer), and splitting into per-subsystem config files (fragments the
  single source of truth; JsonAdapter sub-objects must be declared inline).
- **Network**: a new `Nmcli.qml` QML service driving `nmcli` through
  `Process`, with `Network.qml` kept as a thin facade for existing consumers
  (chosen). Rejected: Quickshell's `Networking` backend alone — it exposes
  devices/access points but not saved networks, add/edit network, ethernet
  details or VPN; and a Python helper (extra IPC surface for something
  `nmcli` already does). Caelestia itself uses nmcli.
- **Audio visualiser**: a `Cava.qml` service that spawns the installed
  `cava` CLI with a generated raw-output config and parses its
  semicolon-separated frames (chosen). Verified on this machine:
  `cava -p <conf>` with `method = raw`, `data_format = ascii`,
  `ascii_max_range = 100`, `bar_delimiter = 59`, `frame_delimiter = 10`
  emits one frame per line (`0;0;1;...`). Rejected: a C++ libcava plugin
  (Caelestia's route; isleap is pure QML) and procedural bars (not parity).
  The provider only runs while UI consumers hold it (acquire/release), so
  idle CPU cost is zero.
- **Session/logind**: a QML `SessionManager` using `loginctl`/`systemctl`
  for actions and a long-lived `gdbus monitor --system --dest
  org.freedesktop.login1` process to watch `PrepareForSleep` and session
  `Lock`/`Unlock` signals (chosen). Rejected: a C++ D-Bus plugin (heavy),
  and polling loginctl (misses transient sleep/resume events).
- **Daemons**: new `quickshell/daemons/` singletons, force-loaded from
  `shell.qml` in `Component.onCompleted` (same pattern Caelestia uses to
  force-load eager singletons). `GameMode` stays in `services/` because
  existing UI already imports it from there and is upgraded in place.

## Design

### 1. Config schema expansion (`quickshell/config/Config.qml`)

Keep the single `FileView` + `JsonAdapter` over
`~/.config/isleap-shell/config.json` (`watchChanges: true`,
`onAdapterUpdated: writeAdapter()`). Existing keys keep their names and
shapes. Add the sections/keys below. Strings are the config vocabulary
(plain lowercase/camelCase), booleans/numbers as shown; arrays/objects use
`property var` with the shown default. Enum-like settings accept tolerant
aliases in code where useful.

**`appearance` (add)**
- `transparency: { enabled: false, base: 0.85, layers: 0.4 }`

**`general` (new)**
- `logo: ""` (path; empty = built-in logo)
- `language: ""` (reserved for the i18n slice)
- `apps: { terminal: ["foot"], audio: ["pwvucontrol"], playback: ["mpv"], explorer: ["thunar"] }`
- `idle`:
  - `lockBeforeSleep: true`, `inhibitWhenAudio: true`, `inhibitWhenCharging: false`
  - `timeouts`: array of
    `{ enabled: true, timeout: 180, idleAction: "lock", returnAction: null, inhibitWhenAudio: false, inhibitWhenCharging: false, respectInhibitors: true }`
    with defaults:
    1. `{ enabled: true, timeout: 180, idleAction: "lock" }`
    2. `{ enabled: true, timeout: 300, idleAction: "dpms off", returnAction: "dpms on" }`
    3. `{ enabled: true, timeout: 600, idleAction: ["suspendThenHibernate"], respectInhibitors: true }`
- `battery`:
  - `criticalLevel: 3`
  - `warnLevels`: array of `{ level, title, message, icon, critical: false }` with defaults 20 / 10 / 5 ("Low battery", "Critical battery level", material icon names, the 5% one `critical: true`, matching Caelestia's copy).
- `showOverFullscreen: false`, `mediaGifSpeedAdjustment: 300`, `sessionGifSpeed: 0.7`

**`background` (new)**
- `enabled: true`, `wallpaperEnabled: true`, `wallpaperTransition: "crossfade"`
- `desktopClock: { enabled: false, scale: 1.0, position: "bottom-right", invertColors: false, background: { enabled: false, opacity: 0.7, blur: true }, shadow: { enabled: true, opacity: 0.7, blur: 0.4 } }` (positions: `top-left`, `top-center`, `top-right`, `middle-left`, `middle-center`, `middle-right`, `bottom-left`, `bottom-center`, `bottom-right`)
- `visualiser: { enabled: false, autoHide: true, blur: false, rounding: 1, spacing: 1, centerGap: 0.2 }`

**`bar` (add)**
- `popouts: { activeWindow: true, tray: true, statusIcons: true }`
- `workspaces`: add `showWindowsOnSpecialWorkspaces: true`,
  `displayType: "shapes"`, `specialDisplayType: "icons"`, `label`,
  `occupiedLabel`, `activeLabel` (empty strings = isleap Material defaults),
  `capitalisation: "preserve"`, `workspaceIcons: []`,
  `specialWorkspaceIcons: []`, `windowIcons: []`, `ignoredTags: []`
  (icon rule entries `{ name, regex, flags, icon }`).
- `tray`: add `iconSubs: []` (`{ id, icon, image }`), `hiddenIcons: []`.
- Note: isleap's `modules` list already plays the role of Caelestia's
  `entries`; no duplicate `entries` key is added. `monitors.barHidden`
  already covers `excludedScreens`; no duplicate key.

**`dashboard` (add)**
- `dragThreshold: 50`, `mediaUpdateInterval: 500`, `showOnHover: true`
  (existing `openOnHover` remains the toggle used by current code; new code
  prefers `showOnHover` only when wiring the dashboard slice — document the
  alias in Settings later).

**`launcher` (add)**
- `enabled: true`, `showOnHover: false`, `maxWallpapers: 9`,
  `specialPrefix: "@"`, `enableDangerousActions: false`,
  `dragThreshold: 50`, `vimKeybinds: false`, `favouriteApps: []`,
  `hiddenApps: []`, `useFuzzy: { apps: false, actions: false, schemes: false, variants: false, wallpapers: false }`,
  `actions: []` (custom action entries
  `{ enabled: true, name, icon, description, command: [], dangerous: false }`).
- Existing `maxResults`, `showChips`, `prefixes`, `wallpapers` stay.

**`notifications` (add)**
- `expire: true`, `fullscreen: "on"`, `fullscreenExpireTimeout: 2000`,
  `actionOnClick: false`, `clearThreshold: 0.3`, `expandThreshold: 20`,
  `groupPreviewNum: 3`, `openExpanded: false`.
- Existing `timeoutMs` remains the default expire timeout (Caelestia's
  `defaultExpireTimeout` is not duplicated); `position` and `doNotDisturb`
  stay.

**`osd` (new)**
- `enabled: true`, `hideDelay: 2000`, `enableBrightness: true`,
  `enableMicrophone: false`, `showOnHover: true`

**`session` (new)**
- `enabled: true`, `dragThreshold: 30`, `vimKeybinds: false`
- `icons: { logout: "logout", shutdown: "power_settings_new", hibernate: "downloading", reboot: "cached" }`
- `commands: { logout: ["logout"], shutdown: ["poweroff"], hibernate: ["hibernate"], reboot: ["reboot"] }`

**`sidebar` (new)**
- `enabled: true`, `showOnHover: false`, `minHoverThreshold: 200`, `dragThreshold: 80`

**`utilities` (new)**
- `enabled: true`, `maxToasts: 4`, `showOnHover: true`
- `toasts`: `{ fullscreen: "off", configLoaded: true, chargingChanged: true, gameModeChanged: true, dndChanged: true, audioOutputChanged: true, audioInputChanged: true, capsLockChanged: true, numLockChanged: true, kbLayoutChanged: true, kbLimit: true, vpnChanged: true, nowPlaying: false }`
- `vpn`: `{ enabled: false, selectedProvider: "", providers: [] }` (provider entries `{ id, name, displayName, interface, connectCmd: [], disconnectCmd: [] }`)
- `cards`: `{ keepAwake: true, recorder: true, quickToggles: true }`
- `quickToggles`: `[ { id: "wifi", enabled: true }, { id: "bluetooth", enabled: true }, { id: "mic", enabled: true }, { id: "settings", enabled: true }, { id: "gameMode", enabled: true }, { id: "wallpaperPlaying", enabled: true }, { id: "dnd", enabled: true }, { id: "vpn", enabled: false } ]`
- `gameMode.options`: `{ "animations:enabled": 0, "decoration:shadow:enabled": 0, "decoration:blur:enabled": 0, "general:gaps_in": 0, "general:gaps_out": 0, "general:border_size": 1, "decoration:rounding": 0, "general:allow_tearing": 1 }`

**`lock` (new)**
- `enabled: true`, `hidden: false`, `useWallpaper: false`, `recolourLogo: true`
- `enableFprint: true`, `maxFprintTries: 3`, `enableFaceAuth: true`,
  `maxFaceAuthTries: 3`, `faceAuthProvider: "howdy"`, `triggerFaceAuthOnWake: true`
- `hideNotifs: false`, `enableSessionControls: false`

**`nexus` (new)**
- `wallpapersPerRow: 4`, `maxNetworksShown: 5`, `networkRescanInterval: 15000`

**`paths` (new)**
- `lyricsDir: "~/Music/Lyrics/"`, `sessionGif: ""`, `mediaGif: ""`,
  `noNotifsPic: ""`, `lockNoNotifsPic: ""` (empty = built-in placeholder
  icons in UI; isleap ships no gif/image assets in this slice).

**`services` (add; existing `weather`/`battery` toggles stay)**
- `weatherLocation: ""` (lat,lon or city name; overrides dashboard weather
  location when non-empty)
- `weatherUnits: "auto"`, `sensorUnits: "celsius"`, `dataUnits: "binary"`,
  `clockFormat: "auto"`, `gpuType: "auto"`
- `visualiserBars: 60`, `audioIncrement: 0.1`, `brightnessIncrement: 0.1`,
  `maxVolume: 1.0`, `smartScheme: true`, `defaultPlayer: "Spotify"`,
  `playerAliases: [ { "from": "com.github.th_ch.youtube_music", "to": "YT Music" } ]`,
  `lyricsBackend: "auto"`

Also:
- `Config.qml` stays the only adapter. Because Quickshell JsonObject
  sub-adapters are declared inline, the file will exceed 300 lines; keep it
  as compact/readable as possible and move any pure helper logic out to JS.
  Verify whether custom QML files can root on `JsonObject`; if not, accept
  the larger Config.qml as the documented exception.
- `SettingsDefaults.js` mirrors all new defaults alongside existing ones so
  reset buttons and the search index stay consistent as pages are added.
- Config load feedback: on first successful load, when
  `utilities.toasts.configLoaded` is true, push a `Toaster` success toast
  ("Config loaded"); on load failure, push a Toaster error toast (keep
  `printErrors: false`). Uses a `loaded` property on `Config`.
- No data migration needed: missing keys take defaults and are written back
  on the next adapter update.

### 2. Core services and daemons

All new services live in `quickshell/services/` as `pragma Singleton`,
matching existing isleap style. New daemons live in `quickshell/daemons/`
as singletons; `shell.qml` imports `qs.daemons` and references them in
`Component.onCompleted` to force-load them.

#### `Cli.qml`
- `readonly property string runner`: path to the CLI entry script, same
  convention as `Wallpaper.qml`'s existing `cliRunner`
  (`$HOME/Documents/GitHub/isleap-shell/scripts/isleap`). Later refactor
  `Wallpaper.qml` to use it; `Recorder` uses it now.

#### `Units.qml` and `Time.qml`
- `Units` (pure helpers): `twelveHourClock` (from `services.clockFormat`
  with `auto` resolving to locale/24h), `toTemperature(celsius, unit)` and
  `formatTemp`, `formatData(bytes)` (binary/decimal via `dataUnits`),
  `formatSpeed`, `formatPercent`, `clockTime(date)` honoring clock format.
- `Time`: 1 s ticker singleton: `date`, `hours`, `minutes`, `seconds`,
  `timeStr`, `hourStr`, `minuteStr`, `amPmStr`, `format(pattern)`.
  Used by `Recorder` elapsed and future surfaces; existing bar clock keeps
  its own config until the bar slice.

#### `SessionManager.qml`
- State: `locked: bool` (in-memory), `readonly property bool sessionActive`
  not needed.
- Signals: `lockRequested()`, `unlockRequested()`, `aboutToSleep()`,
  `resumed()`.
- Actions (run via `Process`/detached commands): `logout()` (terminate
  current logind session: `loginctl terminate-session $XDG_SESSION_ID`,
  falling back to `hyprctl dispatch hl.dsp.exit()`), `suspend()`
  (`systemctl suspend`), `suspendThenHibernate()`
  (`systemctl suspend-then-hibernate`), `hibernate()`
  (`systemctl hibernate`), `poweroff()` (`systemctl poweroff`), `reboot()`
  (`systemctl reboot`).
- `exec(command: list<string>): bool`: recognises the names above (also
  `systemctl <x>` / `loginctl <x>` two-element shorthand and
  `loginctl terminate-user ""` → logout; normalise case/underscores/hyphens)
  and runs the matching action; returns false for unknown commands so
  callers can fall back to `Quickshell.execDetached(command)`.
- Lock requests: `lock()` sets `locked = true`, emits `lockRequested`. Until
  the lock slice lands, the lock action also launches `hyprlock` (the
  current isleap lock). The lock slice will replace that fallback with the
  built-in lock surface, which binds to `locked`/`lockRequested`.
  `unlock()` sets `locked = false`, emits `unlockRequested`.
- logind watcher: long-lived `Process` running
  `gdbus monitor --system --dest org.freedesktop.login1`; line parsing:
  `PrepareForSleep` true → `aboutToSleep()`, false → `resumed()`;
  session `Lock` → `locked = true` + `lockRequested`; `Unlock` →
  `locked = false` + `unlockRequested`. Restart on unexpected exit with a
  modest delay; if `gdbus` is missing, actions still work and the watcher
  stays off.

#### `Toaster.qml`
- Shell status toasts (distinct from desktop notifications in `Notifs`).
- `readonly property list<var> toasts` (newest first or append order; UI
  later), `readonly property var types` / constants `info`, `success`,
  `warning`, `error` (string values).
- `toast(title, message, icon, type = "info", timeout = 5000)` creates a
  toast object with `title`, `message`, `icon`, `type`, `timeout`, `closed`,
  `close()`, `lock(sender)`, `unlock(sender)`; auto-closes after `timeout`
  ms unless locked; removal updates the `toasts` list. Max concurrent count
  enforced by UI later via `utilities.maxToasts`; service keeps all until
  closed or capped at a sane bound.
- `clear()` closes all (used when appropriate).
- Event hooks wired here/from owners, each gated by its
  `utilities.toasts.*` flag when that flag exists:
  - config loaded / failed (`configLoaded`) — from `Config`
  - charging change, battery warnings (`BatteryMonitor`, `chargingChanged`)
  - game mode on/off (`GameMode`, `gameModeChanged`)
  - DND toggled (`Notifs`/`Config.notifications.doNotDisturb` connection, `dndChanged`)
  - default audio output/input changed (`Audio`; `audioOutputChanged`, `audioInputChanged`)
  - Caps Lock / Num Lock / keyboard layout changed (`Keyboard`; corresponding flags)
  - VPN status changes (`Vpn`; `vpnChanged`)
  - now playing track change (`Player`; `nowPlaying`, off by default)
  - `kbLimit` toast: hook only where a real layout-limit event exists
    (deferred to keyboard-layout UI slice if not present in `Keyboard`).
- IPC target `toaster`: `info(title, message, icon)`,
  `success(...)`, `warn(...)`, `error(...)`.

#### `Recorder.qml`
- Mirrors Caelestia's Recorder contract: `running`, `paused`, `elapsed`
  (via `PersistentProperties` so state survives shell reload), `refCount`
  (UI sets it while visible), `start(extraArgs = [])`, `stop()`,
  `togglePause()`.
- Implementation: `pidof gpu-screen-recorder` reconciliation via
  `Process`; start invokes `isleap record ...extraArgs`, stop invokes
  `isleap record` (toggle), pause invokes `isleap record -p`; verify exact
  grammar against `scripts/isleap_lib/record.py` during implementation and
  adapt. Poll every 1 s only while `refCount > 0`; elapsed increments on
  `Time.seconds` while running and not paused; reconcile external
  start/stop.
- No UI in this slice.

#### `Hypr.qml` extensions
- `hasFullscreenWindowOnWs(ws)`: any toplevel on `ws` with
  `lastIpcObject.fullscreen > 1`; `hasFullscreenWindow(mon)` checking the
  monitor's special workspace if present else active workspace.
- `applyOptions(options: object)`: batch Hyprland Lua config eval in the
  same shape Caelestia uses: for each `"a:b": value` build
  `eval hl.config({ a = { b = value } })`; send one
  `hyprctl --batch` request (`[[BATCH]]` form or `hyprctl --batch` command).
  Called by `GameMode`.
- `reloadConfig()`: send Hyprland reload (same as `hyprctl reload`).
- `signal configReloaded()`: emit when Hyprland's raw event
  `configreloaded` arrives (extend existing `Hyprland.rawEvent` connection).

#### Daemons (`quickshell/daemons/`)
- **`GameMode.qml`** is upgraded in place in `services/`:
  - When enabled, apply `utilities.gameMode.options` via
    `Hypr.applyOptions`.
  - When disabled, `Hypr.reloadConfig()` to restore config (Caelestia
    semantics: config file is the source of truth).
  - Keep existing `enabled`/`available`/`toggle()`/`setEnabled()` API and
    polling of `animations:enabled` so external changes stay reflected.
  - Toast on enable/disable gated by `utilities.toasts.gameModeChanged`.
  - Re-apply options when `Hypr.configReloaded` fires while enabled.
  - Add IPC target `gameMode`: `isEnabled()`, `toggle()`, `enable()`,
    `disable()`.
  - Keep existing animation-only fallback if `Hypr.applyOptions` fails
    (set `available = false` as today).
- **`BatteryMonitor.qml`** (service singleton so Battery + Toaster can use
  it; lives in `quickshell/daemons/`): mirrors Caelestia: track last
  percentage; on battery, when crossing each `general.battery.warnLevels`
  level downward, push a Toaster toast (critical → `error` type, else
  `warning`, icon/title/message from config, fallback strings); below
  `general.battery.criticalLevel` start a 5 s timer then
  `SessionManager.hibernate()` and toast once; on AC plug/unplug toasts
  gated by `utilities.toasts.chargingChanged`; reset last percentage to 100
  when charging. Uses `Battery` service / `UPower`.
- **`IdleInhibit.qml`**: `inhibitIdle: bool` (in-memory),
  `inhibitingSince: real` (epoch ms when enabled), `readonly active` (bool =
  inhibitIdle); owns a `Quickshell.Wayland.IdleInhibitor` with a 0-size
  transparent `PanelWindow` + empty `Region` mask (enabled: `inhibitIdle`);
  IPC target `idleInhibitor`: `isEnabled()`, `toggle()`, `enable()`,
  `disable()`.
- **`IdleMonitors.qml`**: instantiates a `Quickshell.Wayland.IdleMonitor`
  per entry of `general.idle.timeouts` (need `Variants`/repeater; follows
  Caelestia logic): disabled when global inhibition is active
  (`IdleInhibit.active`, `general.idle.inhibitWhenAudio` and a player is
  playing, `general.idle.inhibitWhenCharging` and charging), per-entry
  `enabled`, `inhibitWhenAudio`, `inhibitWhenCharging`, `respectInhibitors`,
  `timeout`. On `isIdleChanged`, resolve `idleAction` (idle) or
  `returnAction` (not idle): `"lock"` → `SessionManager.lock()` (which
  falls back to hyprlock this slice), `"unlock"` → `SessionManager.unlock()`,
  `"dpms off"`/`"dpms on"` → Hyprland Lua dispatch
  (`hl.dsp.dpms({ action = "disable"|"enable" })`), string → Hypr dispatch
  or `SessionManager.exec`, array → `SessionManager.exec` else
  `Quickshell.execDetached`. `SessionManager.aboutToSleep` → if
  `general.idle.lockBeforeSleep` call `SessionManager.lock()`.

### 3. Network and VPN services

#### `Nmcli.qml` + `NmcliParse.js`
Full NetworkManager service via `nmcli` (chosen approach), following
Caelestia's state model and exposed under these names (so later UI slices
are straightforward):
- State: `available`, `deviceStatus`, `wirelessInterfaces`,
  `ethernetInterfaces`, `isConnected`, `connecting`, `activeInterface`,
  `activeConnection`, `wifiEnabled`, `scanning`, `networks` (entries:
  `ssid`, `signal`, `security`, `active`, `saved`, `connecting`), `active`,
  `savedConnections`, `savedConnectionSsids`, `savedConnectionSecurity`,
  `wifiConnectionQueue`, `pendingConnection`, `wirelessDeviceDetails`,
  `ethernetDeviceDetails`, `ethernetSpeed`, `ethernetDataUsage`,
  `ethernetDevices` (entries: `name`, `state`, `connection`, `connected`,
  `speed`, `details`), `activeEthernet`, `hasAvailableEthernet`.
- Signals: `connectionFailed(ssid)` (including password-required detection
  like Caelestia's `detectPasswordRequired`), plus refresh signals as
  needed.
- Operations: `refresh()` (devices + active), `refreshNetworks()`,
  `refreshSavedConnections()`, `scan()` / rescan (debounced, respects
  `Config.nexus.networkRescanInterval`), `toggleWifi()`,
  `setWifiEnabled(bool)`, `connect(ssid, password)` with queued connection
  handling (saved vs new, hidden networks, pending/failed detection),
  `disconnect()`, `forget(ssid)`, ethernet details refresh, and network
  detail lookups for later Nexus pages (`connectionInfo`/device show
  parsing: IPv4/IPv6 addresses + gateway, DNS, MAC, speed read from sysfs
  for the active interface).
- `NmcliParse.js`: pure parsers/formatters (t-separated escaped nmcli
  output, `device show` key/value blocks, wifi list rows, security
  classification) kept out of the QML file.
- Verify every nmcli command/output flavour on this machine while building;
  record the commands/outputs in the step summary.
- `Network.qml` facade: keep the exact public API current consumers use
  (`wifiEnabled`, `wifiHardwareEnabled`, `wifiDevice`, `wiredDevice`,
  `wiredConnected`, `wifiNetworks` with fields used by `NetworkSection`
  such as `name`/`connected`/`known`, `activeName`, `icon`,
  `wifiConnected`, `connected`, `toggleWifi()`, `needsPassword(network)`,
  `connectNetwork(network)`, `connectWithPassword(network, password)`,
  `requestScan()`), now backed by `Nmcli`. Existing `StatusCapsule` and
  `NetworkSection` keep working with no UI changes.

#### `Vpn.qml` + `VpnProviders.js`
Config-driven provider model (Caelestia semantics):
- `providers`: from `utilities.vpn.providers`; each resolved entry exposes
  `id`, `name`, `displayName` (custom or adapter default), `interface`,
  `connectCmd`, `disconnectCmd`, defaulted per built-in adapter and
  overridable by config; unknown names fall back to `<name> up/down` and an
  interface-presence status check.
- Built-in adapters: `wireguard`, `warp`, `netbird`, `tailscale` (default
  interface, commands, status command/parsing, auth URL extraction where
  applicable), implemented in `VpnProviders.js` as pure helpers.
- Provider management: `addProvider(data)`, `updateProvider(index, data)`,
  `deleteProvider(index)`, `setActiveProvider(index)`,
  `ensureSelection()`, stable generated ids; `selectedProvider` persisted in
  config, `utilities.vpn.enabled` reflects desired connection state.
- Connection state: `connected`, `connecting`, `disconnecting`, `status`
  `{ connected, state, reason, authUrl, server }`, `enabled`;
  `connect()`, `disconnect()`, `toggle()`, `checkStatus()` polling while
  enabled/selected, `refreshStats()` updating `connectedSince`, `bytesIn`,
  `bytesOut`, `pingMs`, `serverLocation`.
- Toasts on connect/disconnect/auth-required/error gated by
  `utilities.toasts.vpnChanged`.
- Auto-connect on shell start when `utilities.vpn.enabled` and a provider is
  selected (matches Caelestia's `autoConnectPending`).
- `utilities.vpn.enabled` toggled true on connect and false on disconnect
  (not on provider switch).

### 4. Audio, brightness, player, weather, lyrics

#### `Cava.qml`
- `readonly property int bars` (`Config.services.visualiserBars`),
  `readonly property list<real> values` (0..1, length `bars`),
  `readonly property bool available`, `readonly property bool running`.
- Consumer API: `acquire(owner)` / `release(owner)` (owner-keyed set; run
  cava only while at least one consumer holds it). Later visualiser
  components call these when shown/active.
- Writes `~/.local/state/isleap-shell/cava-raw.conf` (bars, framerate 30,
  `[input] method = pulse`, `[output] method = raw`, `raw_target =
  /dev/stdout`, `data_format = ascii`, `ascii_max_range = 100`,
  `bar_delimiter = 59`, `frame_delimiter = 10`), spawns
  `cava -p <conf>` as a `Process` with a `SplitParser` stdout reading lines,
  splits each line on `;`, clamps `0..100` to `0..1`; ignores stderr;
  restarts when `visualiserBars` changes; if cava is missing/exits with an
  error, sets `available = false` and keeps `values` at zeros without log
  spam; retries on next acquire.

#### `Audio.qml` extensions
- Add `sinks` (already has), `sources` (same pattern: sinks/sources lists of
  `Pipewire.nodes` filtered by `isSink`/`!isStream` and `!isSink`/`!isStream`),
  `streams` (audio streams: nodes with `isStream` and audio, expose name
  helper).
- Functions: `setSourceVolume(v)`, `incrementSourceVolume(amount)`,
  `decrementSourceVolume(amount)`, `setAudioSource(node)`,
  `cycleNextAudioOutput()`, `setAudioSink(node)` (existing), plus
  `setStreamVolume(stream, v)`, `setStreamMuted(stream, muted)`,
  `getStreamVolume(stream)`, `getStreamMuted(stream)`,
  `getStreamName(stream)` (app name → description → name fallback).
- All existing properties/functions kept (`sink`, `volume`, `muted`,
  `source`, `sourceVolume`, `sinks`, `setVolume`, `setSink`, `toggleMute`,
  `increment`, `decrement`, icons).
- `PwObjectTracker` tracks default sink/source + sinks + sources + streams.
- `Cava` instance exposed as `readonly property alias cava` (and wired to
  `Config.services.visualiserBars` within `Cava` itself).
- Change toasts via `Toaster`: default output/input device name change →
  gated by `utilities.toasts.audioOutputChanged` /
  `audioInputChanged`; initial values must be seeded so the first
  assignment doesn't toast.
- IPC target `audio`: `cycleOutput()`.
- Beat tracker deferred to the dashboard slice.

#### `Brightness.qml` extensions
- Per-monitor brightness controllers for each `Quickshell.screens` monitor,
  exposed as `monitors` entries (`screenName`, `brightness` 0..1,
  `available`, `method`, `setBrightness(v)`, `setPercent(p)`), with backends
  chosen per monitor, in order: `asdbctl` for Apple Studio Display when
  installed, `ddcutil` when a DDC monitor bus matches the connector
  (`cardN-CONNECTOR`), else backlight via `brightnessctl` (matching device
  where possible). Detect once per session/refresh; graceful when tools are
  missing (monitor `available = false`).
- Keep legacy single-value API (`available`, `percent`, `max`, `backend`,
  `setPercent(v)`, `increment(step)`, `decrement(step)`) delegating to the
  focused/primary monitor's controller so the existing OSD and control
  centre keep working.
- Increment uses `Config.services.brightnessIncrement` when no explicit step
  is passed.
- IPC target `brightness`: `get()`, `getFor(query)`, `set(value)`,
  `setFor(query, value)`, `increase()`, `decrease()` — value syntax like
  brightnessctl (`10%`, `+10%`, `10%-`, `0.5`, `+0.1`) resolved against the
  monitor found by connector/name/model query.
- Poll brightness for changes (existing poll mechanism) across active
  backends.

#### `Player.qml` extensions
- Identity mapping through `Config.services.playerAliases`
  (`from` → `to`) and `getIdentity()` used for display and default player
  matching; art URL fallback for known services like Caelestia's (e.g.
  missing art on YouTube Music).
- Active player selection keeps "prefers playing" and adds
  `Config.services.defaultPlayer` as the tie-break before first player;
  existing `selectNextPlayer()`/manual override stays.
- Now-playing toast on track change when title and artist are usable,
  once per track, gated by `utilities.toasts.nowPlaying`; watch
  trackTitle/trackArtist changes so progressive metadata still fires once.
- Existing properties/functions and IPC `mpris` unchanged.

#### `Weather.qml` extensions
- Location precedence: `Config.services.weatherLocation` when non-empty
  (`"lat,lon"` used directly; otherwise treated as a city name through the
  existing geocoder) → existing `Config.dashboard.weather.{lat,lon,city}`
  → IP geolocation via `http://ip-api.com/json?fields=status,message,city,lat,lon`
  with rate-limit handling (`x-rl`/`x-ttl` backoff) and city caching;
  cached last forecast stays as today.
- Units: read `Config.services.weatherUnits` (`auto` → fall back to
  `dashboard.weather.unit`: metric→celsius, imperial→fahrenheit; explicit
  `celsius|fahrenheit|kelvin` respected); use `Units` for conversion and
  formatting so the `tempUnit`/`windUnit` labels stay consistent.
- Add hourly forecast: request
  `hourly=temperature_2m,weather_code&forecast_days=1` (or equivalent) and
  expose `hourlyForecast` entries (`time`, `temp`, `code`, `icon`); bump
  the weather cache schema and ignore older/incompatible caches as today.
- Keep all existing properties used by dashboard/weather widgets
  (`current`, `daily`, `cityLabel`, `tempUnit`, `windUnit`, `loading`,
  `error`, geocoding fields, refresh timer, `ensureFresh`, etc.).
- Preserve user-visible behaviour when offline: cached last response served.

#### `Lyrics.qml` extensions
- `Config.services.lyricsBackend` (`auto` | `local` | `lrclib` |
  `netease`); fallback chain cycles through the other backends if the
  preferred one yields nothing (auto order: local → lrclib → netease).
- Local backend: search `Config.paths.lyricsDir` (expand `~`) for `.lrc`
  files matching the track (normalised case-insensitive artist/title
  filename variants such as `Artist - Title.lrc`, `Title.lrc`); parse with
  existing `LrcParser.js`.
- LRCLIB backend: keep existing request/search logic.
- NetEase backend: search API for candidates and fetch lyric
  (`/api/song/lyric?id=...&lv=-1&tv=-1`), parse LRC; set backend label.
- Expose `backend` string (for the existing lyrics info panel), `offset`
  (ms, applied to active line timing; set to 0 default; persistence/UI
  later), `candidates` list and `selectCandidate(index)` for the later
  lyrics selector UI. Preserve existing `lines`, `plainText`, `synced`,
  `instrumental`, `activeIndex`, `hasLyrics`, `loading`, `error`, track
  sync behaviour.
- Failure states stay equivalent ("Instrumental track", "No lyrics found",
  offline error) in English this slice.

### 5. Compatibility, dependencies, verification

- Existing consumers must keep working without UI edits: `StatusCapsule`,
  `NetworkSection`, `AudioSection`, `OsdState`, `ControlCenterTiles`,
  `BarClock`, widgets using `Weather`/`Lyrics`/`Player`/`Brightness`.
- Update `README.md` requirements for any newly used tool that is not
  listed yet (`cava`, `glib2`/`gdbus`, `networkmanager`/`nmcli`, optional
  `asdbctl` note) — packages are already installed; no silent installs.
- Per AGENTS.md step discipline: after each implemented step run
  `qs -c isleap` (short timeout, capture output, or `qs -c isleap -l` log)
  and fix any error/warning; smoke-test the relevant IPC handler
  (`qs -c isleap ipc call brightness get`, `... toaster info ...`,
  `... gameMode isEnabled`, `... idleInhibitor isEnabled`, etc.).
- Before wiring nmcli/cava/brightness commands, run them on this machine
  and include the chosen commands and representative output in the step
  summary.
- Commit each working step with a clear message, staging only the files
  for that step (the repo has pre-existing user edits in `AGENTS.md` and
  `PROMPTS.md` that must not be committed).

### 6. Suggested step order (implementation plan will refine)

1. Config schema expansion + `SettingsDefaults.js` mirror (no behaviour
   change yet).
2. `Cli`, `Units`, `Time`, `Hypr` extensions (fullscreen helpers,
   `applyOptions`, `reloadConfig`, `configReloaded`).
3. `SessionManager`, `Toaster` (+ IPC), daemon scaffolding in
   `shell.qml`.
4. `BatteryMonitor`, `IdleInhibit`, `IdleMonitors`; `GameMode` upgrade.
5. `Nmcli` + parsers + `Network` facade.
6. `Vpn` + provider adapters.
7. `Cava`; `Audio` extensions + IPC + toasts.
8. `Brightness` per-monitor + IPC; `Player` extensions.
9. `Weather` extensions; `Lyrics` backends.
10. `Recorder`; final smoke pass + README dependency list.

## What's left to the builder

- Exact file splits to stay under ~300 lines (especially `Nmcli`,
  `Vpn`, `Config.qml`), and whether `JsonObject` can live in its own QML
  file (verify; otherwise Config.qml is the exception).
- Exact nmcli command/output variants and parser details on this machine,
  exact cava config/write mechanism, gdbus monitor line formats, brightness
  device matching heuristics.
- Whether `Quickshell.Io.PersistentProperties` (used for Recorder) behaves
  as expected in 0.3.2; fall back to plain properties if not.
- Precise toast wording/icons (English; i18n later) and minor helper
  function names.
- Anything in the non-goals list belongs to a later parity slice, in the
  agreed order: bar & popouts → launcher → dashboard/drawers → sidebar,
  utilities, background → settings (Nexus) → lock.
