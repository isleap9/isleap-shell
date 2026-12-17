# Caelestia parity — dashboard & drawers (slice 4) design

Date: 2026-12-17
Status: proposed
Reference: caelestia-shell v2.6.0 (`/tmp/opencode/caelestia`)

## Intent and why

Close the remaining Caelestia v2.6.0 parity gaps in the dashboard drawer and
the other drawers (notifications/toasts, OSD, power/session menu, control
center) while keeping isleap's frame-attached drawer geometry and its own
extensions (four-corner notification positions, control center layout, launcher
and wallpaper grid).

The dashboard tabs/widgets and control center already exist and are close to
the reference. This slice is mostly about behaviour, live data and config keys
that are currently declared but ignored, plus the media beat/GIF and OSD
features that were deferred from the foundations slice.

## Goals

- Dashboard opening behaves like Caelestia's: `dashboard.enabled` gates every
  entry point, hover works only when both `openOnHover` and the Caelestia
  `showOnHover` key are true, hover-opened dashboards auto-close when the
  pointer leaves, and a top-edge drag up/down opens/closes using
  `dashboard.dragThreshold`. Explicit opens (bar clock, IPC) stay pinned until
  outside click / Escape.
- Media tab uses real `Cava` bars in the cover visualiser, adds a pure-QML BPM
  estimator for optional GIF speeds, wires `paths.mediaGif` /
  `paths.sessionGif`, and honours `dashboard.mediaUpdateInterval`.
- OSD keeps isleap's frame-attached drawer on the edge opposite the bar but
  becomes a Caelestia-style slider stack (volume, microphone, brightness)
  honouring every `osd.*` key, wheel adjustment, hover-to-show and hide delay.
- Notification popups honour `expire`, `fullscreen`, `fullscreenExpireTimeout`,
  `actionOnClick`, `clearThreshold`, `expandThreshold`, `openExpanded`, render
  markdown/links and accept image/markup capabilities from the server.
- Power/session drawer keeps isleap's bottom frame drawer with five cards
  (Lock + Caelestia's four configurable actions), uses session icon/command
  keys, `SessionManager`, vim/arrow/Tab keyboard control, drag-to-close, the
  optional session GIF and the `session.enabled` guard.
- Control center remains isleap's extension; its notification rows gain
  markdown rendering and skip default actions.

## Non-goals

- No sidebar notification dock, grouped-by-app notifications, persistent
  notification history across restarts, utilities drawer, background desktop
  clock or desktop visualiser — those belong to the next sidebar/utilities/
  background slice. The `groupPreviewNum` key is not used yet.
- No full settings UI for the new keys (Settings/Nexus slice). Existing
  settings pages keep working; no config keys are added or renamed.
- No Caelestia floating wrappers / right-edge OSD/session panel; frame-attached
  geometry stays. No bundled GIF assets; empty paths hide the GIF slots.
- No new packages, C++ plugin or aubio dependency; the BPM estimate is an
  approximation. No i18n infrastructure.
- GPU detection stays current (NVIDIA via `SysMon`); no AMD/Intel GPU support.
- Lock screen replacement remains out of scope; Lock calls
  `SessionManager.lock()` (current hyprlock fallback).

## Constraints

- Follow `AGENTS.md`: fresh code (Caelestia is behavioural reference only),
  verify Quickshell 0.3.2 APIs in `.qmltypes`, ~≤300 lines per new/modified
  file, clean `qs -p` logs, commit every working step.
- Verified APIs and existing pieces: `NotificationServer` supports
  `bodyMarkupSupported`, `bodyHyperlinksSupported`, `bodyImagesSupported`,
  `persistenceSupported`; `Hypr.hasFullscreenWindow(monitor)` already exists;
  `Audio` exposes `cava`, source volume/mute, increments; `Cava` supports
  `acquire(owner)` / `release(owner)` and `values`; `Brightness` exposes
  per-monitor setters; `M3Slider` is 52 px high with wheel support; `Toaster`
  and `SessionManager` already exist. Config already declares all keys used
  below.
- Existing user config currently has `dashboard.openOnHover: false`,
  `dashboard.showOnHover: true`; the conjunction rule keeps hover off for that
  setup while Caelestia's key works with defaults.
- Tests: `node --test tests/js`, `tests/qml-smoke.sh`,
  `tests/launcher-smoke.sh`, `tests/popouts-smoke.sh`, plus new drawer smoke
  coverage; pure helpers covered by Node tests.

## Approaches considered

- **OSD**: keep the frame-attached drawer on the edge opposite the bar and
  upgrade it to the slider stack (chosen by user) vs adopt Caelestia's
  right-edge panel (rejected: breaks isleap frame geometry) vs keep the
  single-value compact OSD (rejected: ignores mic/brightness/hover config).
- **Session/power menu**: keep the bottom five-card drawer (Lock + the four
  configurable Caelestia actions) with `SessionManager`, keys, drag and GIF
  (chosen by user) vs adopt Caelestia's vertical four-button right panel
  (rejected: loses frame drawer consistency) vs hardcoded actions (rejected:
  ignores `session.*`).
- **Media beat/GIF**: pure-QML BPM estimate from Cava energy plus real Cava
  bars and optional GIFs (chosen by user) vs real bars + fixed-speed GIFs
  (rejected: no beat tracking) vs no GIF support (rejected: missing parity).
- **Dashboard gestures**: extend the existing DrawerHost edge sensors with a
  hover-origin flag and pointer-leave auto-close (chosen) vs port Caelestia's
  full-screen interaction overlay (rejected: heavy and duplicates existing
  drawer state/masks).
- **Notifications**: keep raw Quickshell tracked notifications and add pure
  helper rules for popup suppression/expiry plus rich text (chosen) vs port
  Caelestia's custom NotifData object and disk persistence now (rejected for
  this slice: persistence/grouped dock belongs with the sidebar slice).
- **Control center**: keep its existing structure and only align notification
  row rendering (chosen) vs redesign it around Caelestia's sidebar (rejected:
  sidebar is a separate extension/slice).

## Design

### 1. Dashboard opening, hover, drag and enabled guards

- `Drawers.qml`: guard `dashboard` in `toggle`/`openOn` with
  `Config.dashboard.enabled` and close an open dashboard when disabled
  (`Connections` on `Config.dashboard.enabled`, like launcher). Add
  `openHover(name, screenName)` (or an equivalent hover-origin flag) that
  opens the dashboard and records that it was hover-opened; explicit
  `open`/`openOn`/`toggle` clears the flag; `close()` clears it. Opening any
  other drawer clears it.
- `DrawerHost.qml` / split edge-sensor component:
  - Effective hover condition:
    `Config.dashboard.enabled && Config.dashboard.openOnHover && Config.dashboard.showOnHover && Config.bar.edge !== "top"`.
  - Hovering the top frame strip opens the dashboard after
    `Config.drawers.hoverDelayMs` when no drawer is open, via the hover-origin
    call.
  - Auto-close while hover-opened: a HoverHandler on the top edge sensor and
    one on the open dashboard area track pointer presence; a short grace timer
    (~200 ms) closes the dashboard when the pointer leaves both and the
    hover-origin flag is still set. Explicitly opened dashboards never
    auto-close this way; outside click / Escape still close via focus grab.
  - Drag gesture: a MouseArea on the top frame strip (enabled when dashboard is
    enabled and the bar is not on top) opens the dashboard on downward drag
    ≥ `dashboard.dragThreshold` when no drawer is open and closes an open
    dashboard on upward drag ≥ threshold. It only covers the frame strip, not
    dashboard content, and coexists with hover.
  - When the bar is on the top edge the hover/drag sensor is disabled; the bar
    clock click and IPC still toggle.
  - Split the edge sensors (dashboard, launcher, OSD) into a focused
    `DrawerEdgeSensors.qml` (or similar) so `DrawerHost.qml` stays near the
    ~300-line guideline; update the launcher static test to read the sensor
    file as well.
- Small dashboard parity polish:
  - `UserCard`: close the dashboard before opening its FilePicker, matching
    Caelestia.
  - `CalendarCard`: middle-click resets the view to today.
  - Keep existing tab/service gating (`syncServices`) so polling runs only
    while the dashboard is active.

### 2. Media tab: real Cava visualiser, beat estimate, GIFs, ticks

- **CoverVisualiser**: draw bars from real `Audio.cava.values[i]` when Cava is
  available; acquire Cava with owner `"dashboard-visualiser"` while the Media
  tab is active and release when inactive/destroyed. Keep the existing Canvas
  renderer (60 bars, `Config.services.visualiserBars`) and repaint on
  `Audio.cava.valuesChanged`; if Cava is missing/unavailable, fall back to the
  existing procedural animation so the UI never looks dead. Cover rotation and
  palette behaviour stay.
- **Beat estimate**: new pure helper `services/BeatEstimate.js` (`.pragma
  library`) plus singleton `services/BeatTracker.qml`, exposed as
  `Audio.beatTracker`. It consumes Cava values while running, computes an
  energy/onset history (low/mid bands + total energy), detects rising onsets
  and estimates BPM from recent inter-onset intervals (median + smoothing,
  clamp 60–200, default 120), resetting after ~2 s of silence. Node tests cover
  default, synthetic 120 BPM pulses, silence reset, zero/malformed input.
  - **Ownership/lifecycle**: `BeatTracker.active` is set by `Dashboard`'s
    `syncServices`/tab-change handling to true only while the dashboard is
    open, the main Dashboard tab is active, and `paths.mediaGif` resolves to a
    non-empty existing path. While active it calls
    `Audio.cava.acquire("dashboard-beat")` (so Cava runs on the main tab where
    the GIF lives, not only on the Media tab); when inactive/destroyed it calls
    `Audio.cava.release("dashboard-beat")` and resets the estimate to 120 BPM.
    If the Media tab is active instead, `CoverVisualiser` owns
    `"dashboard-visualiser"`; only one owner is active at a time, and Cava
    stops when the dashboard closes. When Cava is unavailable/no frames arrive,
    BPM stays at 120.
- **Optional GIFs**: resolve `Config.paths.mediaGif` / `sessionGif`; empty or
  unreadable paths hide the slot (no warnings). Expand `~/` and accept
  absolute/`file://` paths.
  - `MediaMiniCard` (main tab): optional `AnimatedImage` in the existing lower
    area below controls, `playing: Player.playing`, `speed:
    Audio.beatTracker.bpm / max(1, Config.general.mediaGifSpeedAdjustment)`
    (Caelestia formula), `asynchronous: true`,
    `fillMode: PreserveAspectFit`.
  - `PowerMenu`: optional GIF tile inserted between Log out and Reboot, playing
    while the drawer is active with `speed: Config.general.sessionGifSpeed`.
- **Media tick**: add `Player.refreshPosition()` (calls
  `positionChanged()` and bumps `tick`); `MediaDetails` runs a timer while the
  pane is active and playing with interval
  `max(100, Config.dashboard.mediaUpdateInterval || 500)` calling it. Keep
  Player's global 1 s timer for other views.
- Existing Media/Performance/Weather widgets stay as they are otherwise (their
  layouts/controls already match the reference).

### 3. OSD

- **State (`OsdState.qml`)**: replace the single `kind/value` model with live
  channel state:
  - `active`, `hovered`, progress animation; latest `volume`/`muted`,
    `sourceVolume`/`sourceMuted`, `brightness` values snapshotted from
    `Audio` and `Brightness`.
  - Watch Audio volume/mute/source volume/source mute and Brightness percent
    (after the existing 1.5 s arming delay), show the OSD when
    `Config.osd.enabled` and not blocked by an open control center/audio
    drawer, and restart the hide timer with
    `max(100, Config.osd.hideDelay || 2000)`.
  - `setHovered(bool)`: hovering the OSD/edge keeps it visible and cancels the
    hide timer; leaving restarts it. Hide timer only hides when not hovered.
  - Suppress/dismiss the OSD while any drawer is open
    (`Drawers.current !== ""`, not just control center/audio) so the small
    edge drawer never overlaps an open launcher/dashboard/power/control center;
    when the last drawer closes the timer/arming rules resume.
  - Expose `rows`/visibility helpers (volume always, microphone when
    `enableMicrophone` and source available, brightness when `enableBrightness`
    and brightness monitor available).
- **Drawer (`Osd.qml`)**: keep the frame-attached surface/flare/mask geometry
  on the edge opposite the bar; make `fullHeight` dynamic for the visible
  slider rows (`24 + rows * 52 + (rows - 1) * 10`) and render a vertical stack
  of `M3Slider`s in a new `OsdPanel.qml`:
  - Volume: icon from `Audio.icon`, value `volume / maxVolume`
    (`Config.services.maxVolume`), moved sets `Audio.setVolume(value *
    maxVolume)`; wheel adjusts by `Config.services.audioIncrement`.
  - Microphone: icon from `Audio.micIcon`, value `sourceVolume`, moved sets
    `Audio.setSourceVolume`; wheel adjusts by `audioIncrement`.
  - Brightness: icon by level (`brightness_1..7` style), value
    `brightness/100`, moved calls focused/current monitor setter via
    `Brightness`; wheel adjusts by `Config.services.brightnessIncrement`.
  - Values shown as percentages; rows animate height/opacity when config
    visibility changes.
- **Hover-to-show**: add an `osdEdgeSensor` in the edge sensor component along
  the frame edge opposite the bar, covering the centered OSD band (300 px
  `fullWidth` on top/bottom edges, `fullHeight` on left/right edges) and the
  edge thickness; enabled when `Config.osd.enabled && Config.osd.showOnHover
  && Drawers.current === ""`. Hover calls `OsdState.setHovered(true)` (showing
  the OSD) and leaving restarts the hide timer. The OSD panel itself also feeds
  hover in/out to `OsdState`.
  - **Shared-edge precedence**: when the OSD edge equals the dashboard edge
    (bar on bottom) or launcher edge (bar on top), the OSD hover band wins inside
    that centered band: the dashboard/launcher hover handlers ignore pointers
    while inside the OSD band whenever the OSD sensor is enabled, so hovering
    the center shows only the OSD and does not arm the drawer hover timer.
    Outside the band the drawer hover handler works normally. Drag gestures on
    those strips remain active regardless of the band (opening a drawer
    dismisses the OSD); when the bar is left/right there is no shared edge.
- When `osd.enabled` is false, the OSD never shows and its mask stays zero.
- Split `Osd.qml` into geometry/background vs `OsdPanel.qml` to stay ≤300
  lines.

### 4. Notifications and toasts

- **Server (`Notifs.qml`)**:
  - Enable `bodyMarkupSupported`, `bodyHyperlinksSupported`,
    `bodyImagesSupported` (keep `keepOnReload: true`, actions/image support).
  - Fullscreen detection via `Hypr.focusedMonitor` +
    `Hypr.hasFullscreenWindow`; `shouldShowPopup` suppresses popups when DND
    or when `Config.notifications.fullscreen === "off"` and a fullscreen window
    is focused. Tracked notifications still go to the control-center list.
  - Add pure helper `services/NotifRules.js` (`.pragma library`) with tested
    functions for `shouldShowPopup(dnd, fullscreenMode, fullscreenActive)`,
    `expireDelayMs({appTimeoutMs, expire, fullscreenActive, timeoutMs,
    fullscreenExpireTimeout})` and `actionClickAction(actions, actionOnClick,
    button)`; `Notifs` uses these for toast creation/expiry.
  - Expiry rules: app `expireTimeout > 0` overrides config; otherwise use
    `fullscreenExpireTimeout` when fullscreen is active, else `timeoutMs`
    (existing default). If `expire` is false and no fullscreen window is
    active, the toast does not auto-dismiss (returns 0 / timer disabled);
    otherwise it dismisses after the delay. Keep hover-pause.
- **Toasts (`ToastCard.qml` / `ToastContent.qml`)**:
  - Use `Config.notifications.clearThreshold` for swipe dismiss and
    `expandThreshold` for vertical expand gesture. `clearThreshold` is a
    fraction of toast width, clamped to 0.05..1 (default 0.3);
    `expandThreshold` is a pixel distance, clamped to 1..200 px (default 20)
    and used as `Math.abs(diffY) > threshold`.
  - Initial expanded state from `Config.notifications.openExpanded`.
  - `actionOnClick`: left click on the toast invokes the single non-default
    action when enabled (child buttons/links take precedence); middle click
    closes.
  - Rich body: choose `Text.MarkdownText` when the body contains markdown/HTML
    markers (same heuristic as Caelestia), `Text.PlainText` otherwise; expanded
    body `onLinkActivated` opens externally and closes the toast; body preview
    keeps a single elided line. Keep urgency colouring, app/icon/image
    handling, actions and copy pill.
  - Keep isleap's four-corner `notifications.position`, frame-attached panel
    surface/flares and stacked card layout.
- **Control center notification rows**: render markdown-formatted body text
  and filter out the implicit `"default"` action from the action list (same as
  toasts). Grouped-by-app dock and persistence stay for the sidebar slice.

### 5. Power/session menu

- **Actions**: keep the bottom five-card drawer; cards are:
  1. Lock — fixed `lock` icon, calls `SessionManager.lock()`.
  2. Hibernate — icon `Config.session.icons.hibernate` (default
     `downloading`), command `Config.session.commands.hibernate` (default
     `["hibernate"]`), label "Hibernate" (replaces the old hardcoded Suspend
     slot so every Caelestia session key is used; users can configure it to
     suspend if desired).
  3. Log out — `session.icons.logout` / `session.commands.logout`.
  4. Reboot — `session.icons.reboot` / `session.commands.reboot`.
  5. Shut down — `session.icons.shutdown` / `session.commands.shutdown`.
  Execute via `SessionManager.exec(command)`, falling back to
  `Quickshell.execDetached(command)` when it returns false. Keep the
  second-click confirmation for destructive actions (isleap safety extension;
  Lock is immediate) and the 3.5 s confirm timeout.
- **Guards/drag**: `Drawers.toggle/openOn("power")` respects
  `Config.session.enabled`; close an open power drawer when disabled. A vertical
  drag down on the power drawer (root MouseArea/DragHandler, threshold
  `Config.session.dragThreshold`) closes it without breaking card clicks.
- **Keyboard**: when the drawer becomes active, focus the first card. Left/Right
  arrows and Tab/Shift+Tab move focus, Enter/Space activate, Escape closes via
  existing key catcher. With `Config.session.vimKeybinds` also map Ctrl+J/N to
  next and Ctrl+K/P to previous. Focused card uses the secondary-container
  highlight styling, similar to Caelestia's focused session button.
- **GIF**: optional `AnimatedImage` tile from `Config.paths.sessionGif` inserted
  between Log out and Reboot, speed `Config.general.sessionGifSpeed`, playing
  while active. Drawer width adapts to include the tile while clamped to the
  cutout.
- Split cards into `PowerActionCard.qml` if `PowerMenu.qml` would exceed ~300
  lines.

### 6. Files and interfaces (indicative)

```
quickshell/services/Drawers.qml                  dashboard guard, openHover/flag
quickshell/services/OsdState.qml                 multi-channel OSD state, hover/hide
quickshell/services/BeatEstimate.js              pure BPM estimator
quickshell/services/BeatTracker.qml              Cava -> BPM service
quickshell/services/NotifRules.js                pure notification rules
quickshell/services/Notifs.qml                   rich server, fullscreen/expiry rules
quickshell/services/Player.qml                   refreshPosition()
quickshell/services/Audio.qml                    Audio.beatTracker exposure
quickshell/modules/drawers/DrawerHost.qml        drawer host (smaller after sensor split)
quickshell/modules/drawers/DrawerEdgeSensors.qml dashboard/launcher/OSD hover+drag sensors
quickshell/modules/drawers/Dashboard.qml         minor wiring if needed
quickshell/modules/drawers/dashboard/widgets/CoverVisualiser.qml   real Cava bars + fallback
quickshell/modules/drawers/dashboard/widgets/MediaMiniCard.qml     optional media GIF
quickshell/modules/drawers/dashboard/widgets/MediaDetails.qml      media tick timer
quickshell/modules/drawers/dashboard/widgets/UserCard.qml          close dashboard before picker
quickshell/modules/drawers/dashboard/widgets/CalendarCard.qml      middle-click today
quickshell/modules/drawers/Osd.qml               frame drawer geometry/background
quickshell/modules/drawers/OsdPanel.qml          stacked slider panel
quickshell/modules/drawers/ToastCard.qml         thresholds/expanded/action click/expiry
quickshell/modules/drawers/ToastContent.qml      markdown/links/actionOnClick
quickshell/modules/drawers/ControlCenterNotification.qml  markdown/actions filter
quickshell/modules/drawers/PowerMenu.qml         configurable actions/keys/drag/GIF
quickshell/modules/drawers/PowerActionCard.qml   optional card component
```

No `Config.qml` key changes are needed; all keys above already exist.

### 7. Tests and verification

Pure JS Node tests (`tests/js/`):
- `beat-estimate.test.mjs`: default 120, synthetic onset pulses converge near
  the pulse BPM clamped 60–200, silence resets, empty/zero/malformed frames
  don't throw.
- `notif-rules.test.mjs`: DND/fullscreen suppression, expiry delay matrix
  (app override, fullscreen active with on/off mode, expire false in/out of
  fullscreen, default timeout fallback), action-on-click single-action rule.
- `drawer-rules.test.mjs` (or helper functions in an existing helper): drag
  open/close thresholds for dashboard/power, hover-effective conjunction,
  expire/visible row rules if extracted as pure functions.
Shell verification:
- Keep existing `qml-smoke.sh`, `launcher-smoke.sh`, `popouts-smoke.sh` clean.
- New `tests/drawers-smoke.sh` using `tests/run-shell.sh`: verify `drawers list`,
  open/close dashboard, switch tabs via `dashboard tab weather` and
  `dashboard current`, open/close power and control center, and clean logs.
- Update `tests/js/file-size.test.mjs` to include new service/helper/component
  files (and split DrawerHost/Osd/PowerMenu as needed to stay ≤300).
- Manual checks on the live shell: hover + drag dashboard open/close and
  pointer-leave auto-close; explicit bar-clock open stays pinned; Cava bars
  react to audio and beat estimate tracks music; optional GIFs show/hide;
  OSD volume/mic/brightness stacks and hover/wheel/hide delay; notification
  swipe/expand/markdown/links/actionOnClick/expire/fullscreen/DND; power
  actions/icons/config commands, vim keys, drag close, GIF; control center
  notification rows; clean logs with missing cava/GIF paths.

## Builder latitude / settled calls

- User chose: frame-attached stacked OSD, bottom five-card power drawer with
  Caelestia's configurable actions + Lock extra, and a pure-QML BPM estimate
  from Cava energy with real Cava bars and optional GIFs.
- Keep four-corner `notifications.position`; keep dashboard hover requiring
  both `openOnHover` and `showOnHover` so the user's current config stays off.
- Use Caelestia's four configured session commands plus the fixed Lock card
  (Hibernate replaces the old hardcoded Suspend slot to use every
  `session.icons/commands` key); keep second-click confirmation.
- `BeatTracker` owns its own Cava lease (`"dashboard-beat"`) only while the
  main dashboard tab is active and a media GIF path is configured; otherwise
  Cava is released and BPM returns to 120. `CoverVisualiser` owns
  `"dashboard-visualiser"` on the Media tab.
- On a shared edge, the centered OSD hover band takes precedence over drawer
  hover inside that band; drag gestures stay active and any drawer open
  dismisses/suppresses the OSD.
- `notifications.clearThreshold` is a 0.05..1 width fraction;
  `notifications.expandThreshold` remains a 1..200 px drag distance.
- Exact BPM smoothing constants, filename choices for split components and
  helper signatures are left to the builder; keep pure logic testable.
- Sidebar notification dock, notification persistence and settings UI controls
  remain for later slices.
