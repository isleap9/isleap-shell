# Caelestia parity — sidebar, utilities & background (slice 5) design

Date: 2026-12-17
Status: proposed
Reference: caelestia-shell v2.6.0 (`/tmp/opencode/caelestia`)
Depends on: slice 1 foundations; integrates with slice 4 (dashboard & drawers,
in flight in another session)

## Intent and why

Slices 1–3 brought isleap up to Caelestia v2.6.0 parity for shared
foundations, the bar + popouts and the launcher. Slice 4 (dashboard & drawers)
is being built concurrently and deliberately leaves three Caelestia surfaces
for this slice: the notification sidebar, the utilities panel + shell status
toasts, and the background overlay (desktop clock + audio visualiser). The
slice-1 services (`Toaster`, `Recorder`, `IdleInhibit`, `Cava`, `Hypr`,
`Time`, `Units`, `Settings`) and all config keys already exist; this slice
wires them into working UI and behaviour, adds the missing notification
persistence/grouping model, and keeps isleap's frame-attached visual language
(every panel grows out of the frame with flares and live input masks).

## Goals

- **Notifications model**: persistent history across restarts, stable
  per-notification entries, pure grouping helpers (group by app, previews,
  group urgency, age/time labels, clear batching), and compatibility with the
  existing popup toasts and control-center notification list.
- **Sidebar drawer**: new right-edge full-height `sidebar` drawer (430 px
  content) with Caelestia's grouped notification dock: app-group cards,
  collapsed preview of `notifications.groupPreviewNum` rows, expand/collapse
  via right-click or vertical drag, middle-click/swipe clearing,
  clear-all sweep, expanded body/links/action pills/copy, empty state
  (optional `paths.noNotifsPic`), persisted expanded groups, hover/drag/IPC
  opening, `sidebar.*` keys honoured.
- **Utilities drawer + status toasts**: new bottom-right frame-corner
  `utilities` drawer (430 px) with three toggleable cards — Keep awake
  (`IdleInhibit`), Screen recorder (`Recorder` with four recording modes, live
  timer, recordings list, play/folder/delete with inline confirmation) and
  Quick toggles (`utilities.quickToggles` wired to real services) — plus an
  always-available stack of shell status toasts (`Toaster.toasts`) that honours
  `utilities.maxToasts` and `utilities.toasts.fullscreen`.
- **Background overlay**: new per-screen transparent, input-transparent
  bottom-layer window drawing the desktop clock (`background.desktopClock.*`,
  9 positions, scale, invert colours, plate, shadow) and the cava-driven audio
  visualiser (`background.visualiser.*`, mirrored rounded gradient bars,
  auto-hide policy, per-screen Cava ownership).
- Drawer names/IPC/CLI/keybind/docs/tests updated for `sidebar` and
  `utilities`; no new config keys or packages.

## Non-goals (this slice)

- No settings UI for the new keys; pages and settings search entries remain
  for the Settings/Nexus slice. (Keys are live from `config.json` and
  `Config` as soon as this slice lands.)
- No in-shell wallpaper rendering, wallpaper crossfade/transition shaders, or
  replacing awww/`WallpaperVideo`. `background.wallpaperEnabled` and
  `background.wallpaperTransition` therefore remain unwired and are documented
  as such in README.
- No backdrop blur behind the desktop clock plate or visualiser:
  `desktopClock.background.blur` and `visualiser.blur` are accepted config but
  cannot blur an external wallpaper from a transparent layer window; the clock
  plate uses `background.opacity` only. Documented in README.
- No lock-screen notifications, session controls, i18n, per-screen config
  overrides, or new bundled image/GIF assets.
- No changes to dashboard files owned by slice 4: `modules/drawers/Dashboard.qml`,
  `modules/drawers/dashboard/**`, `CoverVisualiser.qml`, `BeatEstimate.js`,
  `BeatTracker.qml`, `Osd*.qml`, `PowerMenu*.qml`.
- Do not duplicate or override slice 4's notification popup rules: if
  `NotifRules.js` (popup suppression, expiry delays, action-on-click) exists,
  it remains the single source of truth for popup policy; slice 5 never
  reimplements those rules and only layers persistence/grouping on top. Slice
  5 does not create `NotifRules.js`.

## Constraints

- Follow `AGENTS.md`: fresh code (Caelestia is GPL-3.0 behavioural reference
  only), verify every Quickshell 0.3.2 API against the installed types/docs,
  one concern per file ~≤300 lines, `qs -p quickshell` clean logs, commit each
  working step staging only the task's files.
- Never edit or stage `AGENTS.md` or `PROMPTS.md` (user edits) and never modify
  the user's `~/.config/isleap-shell/config.json` or state files during tests.
- Shared working tree: slice 4 is being implemented concurrently by another
  session. Slice 5 implements against the current tree without waiting for
  slice 4 and does not create slice-4-only pieces (`NotifRules.js`,
  `DrawerEdgeSensors.qml`, `Drawers.openHover`, `BeatTracker.qml`, OSD/power
  changes). If those exist when a step needs them, build on them; otherwise
  keep today's behaviour and leave slice-4 features to slice 4. Do not revert
  their commits/edits; touch shared files additively. Work order: background
  first (new files, only `shell.qml` shared), then utilities, then the
  sidebar/notification integration last, so later slice-4 commits can be
  picked up/merged before shared files are edited. If a shared file changes
  under us, re-read before editing and integrate rather than overwrite.
- Tests: `node --test tests/js` (0600 ESM, pure helpers via `loadQmlLibrary`),
  `tests/run-shell.sh` shell checks, `tests/qml-smoke.sh`,
  `tests/launcher-smoke.sh`, `tests/popouts-smoke.sh` stay clean. Baseline
  tolerated log lines unchanged.
- UI strings English; use `Colors.*`, `Appearance.*`, `MaterialIcon`,
  `StyledRect`, `StateLayer`, `Anim`/`CAnim`, `M3Switch`, existing components.

## Approaches considered

- **Sidebar**: add a new right-edge drawer (chosen) vs fold grouped
  notifications into the existing control center (rejected: leaves
  `sidebar.*` keys and Caelestia's SUPER+N behaviour homeless and changes
  isleap's own panel) vs port Caelestia's floating right wrapper (rejected:
  breaks the frame model). Chosen by user.
- **Utilities**: bottom-right frame-corner drawer with a separate always-on
  status-toast stack (chosen) vs floating bottom-right card column like
  Caelestia (rejected: floating cards break the frame concept) vs adding the
  cards to the control center (rejected: loses hover corner, `utilities.*`
  keys and Caelestia's two-panel layout).
- **Background**: transparent `WlrLayer.Bottom` overlay per screen drawing
  clock + visualiser while awww/`WallpaperVideo` keep owning the wallpaper
  (chosen) vs render wallpapers in-shell with transitions and real backdrop
  blur (deferred: large pipeline change, GPU cost on the NVIDIA daily driver,
  collides with awww/CLI wallpaper workflow). Chosen by user.
- **Notifications model**: persistent `NotifEntry` objects + pure grouping
  helper (chosen; independent of slice 4, reusing slice-4 `NotifRules.js` only
  if it exists at wiring time) vs keep raw tracked notifications only
  (rejected: cannot persist or restore history and leaks Quickshell
  notification lifetimes into UI) vs a sidebar-only parallel list (rejected:
  two sources of truth for toasts/list/sidebar).

## Config key mapping (all keys already exist in `Config.qml`)

Notifications:
- `notifications.groupPreviewNum` — rows shown per collapsed app group.
- `notifications.expandThreshold` — vertical drag distance (px) to toggle a
  sidebar group/row expansion (popup usage is slice 4's).
- `notifications.clearThreshold` — fraction of width a sidebar horizontal
  swipe must pass to clear (popup usage is slice 4's).
- `notifications.openExpanded` — initial expansion of notification popups
  (slice 4 owns popup rendering; sidebar groups use persisted per-app state).
- `notifications.expire`, `fullscreen`, `fullscreenExpireTimeout`,
  `actionOnClick` — popup-toast policy owned by slice 4 (`NotifRules.js`);
  slice 5 does not implement or duplicate these rules. The entry wrapper
  preserves whatever popup behaviour exists when it is wired and reuses
  `NotifRules.js` if slice 4 has landed. `notifications.timeoutMs`/
  `doNotDisturb`/`position` stay as today.
- `paths.noNotifsPic` — optional empty-state image in the sidebar.

Sidebar:
- `sidebar.enabled` — gates open/IPC/keybind/hover/drag; closes an open
  sidebar when flipped to false.
- `sidebar.showOnHover` — right frame-edge hover opens after
  `drawers.hoverDelayMs`; when off, a drag gesture on the right edge opens.
- `sidebar.minHoverThreshold` — vertical size (px from top of cutout right
  edge, clamped to cutout height) of the hover trigger strip.
- `sidebar.dragThreshold` — drag-left distance to open / drag-right to close.

Utilities:
- `utilities.enabled` — gates the utilities drawer (hover/IPC/keybind/cards);
  status toasts remain available.
- `utilities.showOnHover` — bottom-right frame corner hover opens after
  `drawers.hoverDelayMs`.
- `utilities.maxToasts` — maximum active status toast cards rendered at once.
- `utilities.cards.keepAwake` / `recorder` / `quickToggles` — show each card.
- `utilities.quickToggles` — `{ id, enabled }` list; enabled entries in
  configured order, deduplicated; `vpn` only when a provider is selected.
- `utilities.toasts.*` — event flags consumed by services (audit that each
  has a consumer); `toasts.fullscreen` = `off | important | all` filters status
  toasts while a fullscreen window is focused.
- `utilities.vpn.*` / `utilities.gameMode.options` — already consumed by `Vpn`
  and `GameMode`; toggles use those services.

Background:
- `background.enabled` — master gate for the overlay window.
- `background.desktopClock`: `enabled`, `scale`, `position` (9 values:
  `top|middle|bottom` × `left|center|right`, unknown falls back to
  `bottom-right`), `invertColors`, `background.{enabled,opacity,blur}`,
  `shadow.{enabled,opacity,blur}`.
- `background.visualiser`: `enabled`, `autoHide`, `blur`, `rounding`,
  `spacing`, `centerGap`.
- `background.wallpaperEnabled`, `background.wallpaperTransition` — unused
  this slice (documented).

## Design

### 1. Notification history and grouping model

New files:
- `quickshell/services/NotifEntry.qml` — `QtObject` component created per
  notification (live) or restored from disk. Fields mirror the Quickshell
  `Notification` surface used by existing UI (`id`, `summary`, `body`,
  `appIcon`, `appName`, `image`, `hints`, `urgency`, `resident`,
  `hasActionIcons`, `expireTimeout`, `desktopEntry`) plus `time` (ms),
  `popup`, `closed`, `actions` (array of `{ identifier, text, invoke }`;
  restored entries have actions without a live `invoke`), `ageMins`/`timeStr`
  (recomputed on a timer like Caelestia `NotifData`), and methods
  `dismiss()`/`close()`, `expire()`, `lock(item)` / `unlock(item)` (reference
  counted so closing can animate before removal), `invokeAction(action)`.
  Live entries connect to their `notification` for field updates and
  `closed`; they route `dismiss`/`expire`/`invoke` to the live object when
  present and degrade silently for restored entries.
- `quickshell/services/NotifGrouping.js` — `.pragma library` pure helpers with
  Node tests: `groupByApp(entries)` (preserves newest-first group order),
  `activeNotifs(entries, appName)`, `groupUrgency(notifs)` (Critical >
  Normal > Low), `previewSlice(notifs, expanded, previewNum)`,
  `formatAge(ageMins)`, `formatTime(timestamp, twelveHour)`,
  `clearTargets(entries, appName, closedFn, limit)` and
  `shouldShowToasterToast({ type, fullscreenActive, mode })`
  (`off|important|all`; important = warning/error). Does not duplicate
  `NotifRules.js`.
- `quickshell/services/SidebarState.qml` — singleton wrapping Quickshell
  `PersistentProperties` (`reloadableId: "sidebar"`, like `Recorder.qml`) with
  `expandedNotifs: list<string>` (app names whose group is expanded).
- `quickshell/services/WallpaperPlayback.qml` (or equivalent small singleton)
  — `PersistentProperties` (`reloadableId: "background"`/`wallpaper`) holding
  `playing: true`, consumed by `WallpaperVideo.qml` and the quick toggle.

`Notifs.qml` becomes the coordinator (kept ≤300 lines by moving entry logic
into `NotifEntry.qml` and pure helpers into JS):
- Creates a `NotifEntry` for every incoming notification, prepends it to the
  entry list (newest first), sets `tracked = true` on the Quickshell
  notification, and decides `popup` using the existing DND rule plus "sidebar
  drawer open" suppression. (Popup-policy keys `expire`/`fullscreen`/
  `fullscreenExpireTimeout`/`actionOnClick` stay slice 4's; if slice-4
  `NotifRules.js` exists at wiring time, route through it instead of
  reimplementing, otherwise keep today's popup behaviour.) Popup entries feed
  the existing four-corner `Toasts.qml` stack/`ToastCard`/`ToastContent`
  (entry exposes the fields those components read; any slice-4
  markdown/threshold changes in those components are preserved and stay
  compatible).
- Persists non-closed entries (debounced ~1 s) to
  `~/.local/state/isleap-shell/notifs.json`: `time`, `id`, `summary`, `body`,
  `appIcon`, `appName`, `image`, `expireTimeout`, `urgency`, `resident`,
  `hasActionIcons`, serialized `actions` (`identifier`, `text`). Loads on
  startup (missing file → empty and write `[]`; malformed JSON ignored without
  warnings), oldest removed beyond a sane cap (e.g. 200). Restored entries
  have no live `notification`; dismiss/clear still works and persists removal.
- Public API kept compatible with existing consumers and slice 4:
  `items` (active entries for the control center list), `toasts` (entries with
  `popup`), `count`, `tracked`-like access if needed, `dismiss(entry|raw)`,
  `expire(...)`, `clearAll()`, `toggleDoNotDisturb()`, `timeoutSeconds(...)`,
  `urlForPath/iconSource/desktopEntryFor/appIconSource/imageSource` (used by
  `NotificationIcon`), plus new `entries` (all incl. closed-awaiting-removal)
  and `activeEntries`. IPC `notifs count|list|clear|isDnd|toggleDnd` unchanged
  in contract (`list` prints summaries).
- Expiry/fullscreen/action-on-click popup policy belongs to slice 4; slice 5
  does not define or add `NotifRules.js`. If slice 4 has landed by the time
  the sidebar notification model is wired, call `NotifRules.js` from the
  entry/coordinator; otherwise leave popup-policy behaviour as-is. Entry
  `lock/unlock` lets the UI pause removal during close animations.

### 2. Sidebar drawer (right edge, full height, 430 px)

Drawer plumbing:
- `Drawers.names` becomes
  `["launcher", "dashboard", "controlcenter", "power", "sidebar", "utilities"]`;
  `Drawers.qml` gains `sidebarProgress` / `utilitiesProgress` (Behaviors using
  the existing `defaultSpatial` pattern), `sidebarOpen` / `utilitiesOpen`,
  enabled guards (`Config.sidebar.enabled`, `Config.utilities.enabled` in
  `toggle`/`open`/`openOn`, close when disabled via `Connections`). Update
  `scripts/isleap_lib/core.py` `DRAWERS` and `legacy-cleanup` test
  expectations. If slice 4 adds `openHover`/hover-origin state, reuse it for
  hover-opened sidebar/utilities auto-close on pointer leave (grace timer
  ~200 ms); explicit IPC/keybind/bar opens stay pinned until outside
  click/Esc.
- Geometry: full-height right drawer uses the frame surface itself (like the
  control center): `Frame.qml` and `DrawerHost.qml` generalize the right inset
  so either `controlcenter` (`drawers.controlCenterWidth`) or `sidebar`
  (430 px) shrinks the cutout by `width * progress`; content is a
  `surface_container` card (radius 24) with 12 px padding, filling the cutout
  height. Only one drawer is open at a time, so the inset is whichever
  drawer is active.
- `DrawerHost.qml`: a sidebar clip/content block analogous to the control
  center; sidebar width constant 430 (Caelestia token). Any edge-sensor code
  added by slice 4 lives in `DrawerEdgeSensors.qml`; if present, add the
  sidebar/utilities sensors there, otherwise add them in `DrawerHost.qml`.
- Opening:
  - IPC/keybind `drawers toggle|open sidebar`.
  - Hover: right frame-edge strip near the top (`x: cutoutRight`, width
    `edgeRight`, height `min(cutoutHeight, max(sidebar.minHoverThreshold,
    200))`) when `sidebar.enabled && sidebar.showOnHover && bar.edge !== "right"`;
    opens after `drawers.hoverDelayMs` when no drawer is open.
  - Drag: on the same right-edge strip when `sidebar.enabled` and hover is
    off (`bar.edge !== "right"`): drag left ≥ `sidebar.dragThreshold` opens
    when nothing is open; drag right ≥ threshold closes an open sidebar.
  - Disabled when bar occupies the right edge; works on all bar edges via
    cutout geometry.

Content (`quickshell/modules/drawers/sidebar/`):
- `Sidebar.qml` — orchestrator (fills the card, `active` prop gates timers and
  list interactions): header count + "Notifications" label (count hides when 0
  with animated margin), empty state (`paths.noNotifsPic` resolved image tinted
  `outline_variant` if loadable, else `notifications_none` MaterialIcon, plus
  "All up to date!"), scrollable list of app groups, floating clear-all
  button bottom-right (only when active count > 0) with sweep timer clearing
  app groups in batches (30 per 15 ms, interval adapted to list size like
  Caelestia).
- `NotifGroupCard.qml` — one app group: rounded tonal container
  (`surface_container_high` / secondary-container for critical urgency),
  circular `NotificationIcon` (latest active entry's image/app icon in tonal
  tile with badge), app name + latest `timeStr`, count pill with rotating
  `expand_more` chevron; collapsed shows up to `groupPreviewNum` active rows,
  expanded shows all (including closed rows animating out). Per-app expanded
  state read/written through `SidebarState.expandedNotifs` (clean up app names
  with no remaining notifications). Interactions on the group: right-click
  toggles expand; vertical drag past `expandThreshold` toggles; middle-click
  clears app group (batch close); horizontal drag with swipe; release
  |x| < width * `clearThreshold` snaps back else clears app group.
- `NotifRow.qml` — one notification row: collapsed summary line + inline body
  preview (single-line, dim outline); expanded wraps full body (markdown
  heuristic like slice 4, links call `Qt.openUrlExternally` and close the
  sidebar), shows `timeStr`, and an action row: close icon, notification
  actions (invoke; close unless resident; hide `default` action), copy-body
  icon (`Quickshell.clipboardText` with brief confirmation icon). Rows lock
  their entry while mounted so close animations complete.
- `NotifActionRow.qml` (if split needed) — action pills with state layers.
- ListView add/remove/move/displaced transitions with `Anim` tokens; scrollbar
  via existing `ScrollBar.qml`; empty state fades.

### 3. Utilities drawer and status toasts

Drawer plumbing:
- Bottom-right frame-corner partial drawer. Geometry in `DrawerHost.qml`:
  width `min(430, cutoutWidth)`, height = content `implicitHeight` (clamped
  to cutout height), anchored to `cutoutRight`/`cutoutBottom`; background shape
  like the existing corner toast panel (free top-left corner radius 36,
  square edges merging into the bottom/right frame) plus two concave
  `Flare`s (bottom-left junction on the bottom frame, top-right junction on
  the right frame) scaling with `utilitiesProgress`; content clipped and
  bottom/right aligned so it rises/reveals as height animates; input mask
  includes utilities area.
- Hover sensor on the bottom frame strip's right segment
  (`width: min(430, cutoutWidth)`, height `edgeBottom`), enabled when
  `utilities.enabled && utilities.showOnHover && bar.edge !== "bottom"`; opens
  after `drawers.hoverDelayMs` when no drawer is open. IPC/keybind `drawers
  toggle|open utilities`.
- Bottom-strip ownership: while the utilities hover sensor is active,
  the rightmost `min(430, cutoutWidth)` of the bottom frame strip belongs to
  utilities; the launcher's bottom-edge hover/drag sensor excludes that
  segment (its width becomes `cutoutWidth - cornerWidth`, `cornerWidth =
  min(430, cutoutWidth)` when the utilities sensor is active, else 0). When
  utilities hover is off/disabled, launcher keeps the whole bottom strip.
- Hover-opened panel auto-closes on pointer leave via slice-4 hover-origin
  mechanism (or the same local grace timer if slice 4 has not landed).
- Content (`quickshell/modules/drawers/utilities/`):
  - `Utilities.qml` — width 430, padding 12, card stack `ColumnLayout` on
    `surface_container` cards (radius 24) with 12 px spacing; loads each card
    per `utilities.cards.*`; empty message if every card is disabled.
  - `KeepAwakeCard.qml` — coffee icon tile (secondary when active,
    secondary-container otherwise), "Keep awake", subtitle "Preventing sleep
    mode"/"Normal power management", `M3Switch` bound to
    `IdleInhibit.inhibitIdle` (daemons singleton exposes `active`,
    `inhibitIdle`, `toggle()`, `inhibitingSince`), and an "Active since
    HH:mm" primary chip that expands in/out with height/opacity animation
    when active (format with `Units.twelveHourClock`: `HH:mm` or `hh:mm a`).
  - `RecorderCard.qml` — screen_record icon tile (secondary when running,
    secondary-container otherwise), title "Screen recorder", status text
    Ready / Running… / Paused, mode selector (pill menu with Fullscreen,
    Region, Fullscreen with sound, Region with sound mapping to
    `Recorder.start([])`, `["-r"]`, `["-s"]`, `["-sr"]`), disabled while
    running. While stopped: collapsible "Recordings" list (3 rows collapsed /
    10 expanded, newest first) backed by `~/Videos/Recordings/recording_*.mp4`,
    refreshed by a `find`/`ls` process when the utilities drawer opens, after a
    recording stops, and when expanding; rows show date/time parsed from
    `recording_YYYYMMDD_HH-MM-SS.mp4` with play (`Config.general.apps.playback`
    + path), folder (`Config.general.apps.explorer` + directory) and delete
    buttons; delete sets a pending path and shows inline Cancel/Delete
    confirmation (4 s auto-reset) instead of a floating modal; `rm -f` via
    Process then refresh; empty state "No recordings found". While running:
    pulsing REC / PAUSED badge (error / tertiary), "Recording for m:ss" or
    `h:mm:ss` from `Recorder.elapsed`, pause/play and stop buttons
    (`Recorder.togglePause()`, `Recorder.stop()`). Recording parsing/format
    helpers live in `quickshell/services/RecorderFormat.js` with Node tests.
  - `QuickTogglesCard.qml` — title "Quick toggles", filtered toggle list
    (enabled entries, dedupe ids, skip unknown ids, hide `vpn` unless
    `Vpn.selectedProvider.length > 0`), split into two rows of round tonal
    icon buttons (extra row when >6 entries) using `IconButton`-like morph +
    state layer: `wifi` (`Nmcli.wifiEnabled`/`toggleWifi()`), `bluetooth`
    (`Bluetooth.defaultAdapter?.enabled`), `mic` (`Audio.sourceAvailable &&
    !Audio.sourceMuted`, toggles `source.audio.muted`), `settings`
    (non-toggle, closes utilities and calls `Settings.show()`), `gameMode`
    (`GameMode.enabled`, `GameMode.toggle()`), `wallpaperPlaying`
    (`WallpaperPlayback.playing`, persisted; feeds `WallpaperVideo` play
    state), `dnd` (`Config.notifications.doNotDisturb`), `vpn`
    (`Vpn.connected && !needs-auth/error`, disabled while
    connecting/disconnecting, calls `Vpn.toggle()`). Unknown/missing service
    states degrade to off/disabled without warnings.

Status toasts (`Toaster.toasts` UI):
- `quickshell/modules/drawers/StatusToasts.qml` rendered by `DrawerHost.qml`
  inside the cutout, always available independent of drawers:
  - Screen rule: rendered and mask-exposed only on the focused screen
    (`DrawerHost.screenFocused`; single global stack, never duplicated on every
    monitor). Fullscreen filtering uses the focused monitor
    (`Hypr.hasFullscreenWindow(Hypr.focusedMonitor)`).
  - Geometry: bottom-right of the current cutout (`cutoutRight` already
    excludes full-height right drawers -> stack sits left of an open sidebar
    or control center); 12 px edge margins; card width
    `min(406, cutoutWidth - 24)`; older toasts stack upward (Toaster prepends
    newest). Bottom-anchored stacking in the bottom-right corner, from bottom
    up: utilities drawer, then bottom-right notification popups (when
    `notifications.position === "bottom-right"` and that stack is visible),
    then status toasts. Concretely status-toast bottom offset =
    `12 + utilitiesVisibleHeight + bottomRightNotifStackHeight`, and the
    notification `Toasts` panel itself is lifted by `utilitiesVisibleHeight`
    when positioned bottom-right so it never overlaps the utilities drawer.
    Top/bottom-left notification positions need no offset. Mask region tracks
    the actual stack bounding box and is exposed to `Frame.qml` so cards are
    clickable; zero-sized when no visible toast.
  - Filtering/limits: honour `utilities.maxToasts` for non-closed entries
    (older preview cards hidden/faded), and while a fullscreen window is
    focused apply `NotifGrouping.shouldShowToasterToast` with
    `utilities.toasts.fullscreen` (`off` hides all, `important` shows
    warning/error only, `all` shows all).
  - Card (`StatusToastCard.qml`): icon tile + title + message, tonal container
    per type (success: tertiary container/on-tertiary-container; warning:
    secondary container; error: error container; info:
    surface_container_high with outline_variant border), state layer; click
    closes (`entry.close()`); hover locks/unlocks the Toaster entry so its
    timer pauses (`entry.lock`/`unlock`), leaving resumes. Entrance/exit/move
    animations with `Anim` tokens; toast timer in `Toaster.qml` already
    handles remaining/deadline/locks.
  - `Toaster.qml` stays the source of truth; audit `Config.utilities.toasts.*`
    event flags have consumers in services (slice 1 already wired most; fix
    gaps only if a flag is clearly unused where the event exists).

### 4. Background overlay (desktop clock + visualiser)

New files:
- `quickshell/modules/background/Background.qml` — instanced per screen in
  `shell.qml` via a `Variants` over `Quickshell.screens` (like
  `WallpaperVideo`). `PanelWindow`: anchors all four edges, `screen:
  modelData`, `color: "transparent"`, `exclusionMode: ExclusionMode.Ignore`,
  `WlrLayershell.layer: WlrLayer.Bottom`, namespace `"isleap-background"`,
  `mask: Region {}` (fully input-transparent, click-through), visible when
  `Config.background.enabled && (desktopClock.enabled || visualiser.enabled)`.
  Verify at implementation that the frame window is on a higher layer so the
  overlay shows only through the cutout (and sits above awww/wallpaper layer
  but behind normal windows); if Frame's default layer differs, set the
  background window's layer accordingly.
- `quickshell/services/BackgroundLayout.js` — pure helpers with Node tests:
  `cutoutGeometry(screenWidth, screenHeight, config, screenName)` (same frame
  thickness / bar edge/bar thickness / `monitors.barHidden` logic as Frame,
  returning left/top/right/bottom/width/height), `clockAnchor(position,
  cutout, itemWidth, itemHeight, margin)` (9 positions, `center` maps to
  horizontal/vertical center; unknown falls back to bottom-right), and
  `visualiserShouldShow(enabled, autoHide, workspace)` (autoHide shows only
  when monitor workspace is absent or every toplevel is floating).
- `quickshell/modules/background/DesktopClock.qml` — layout fresh QML matching
  Caelestia: hours and minutes in large bold UI font (`Appearance.fonts.ui`,
  ~96 px × `scale`, weight Bold), colon in `tertiary` at 0.8 opacity lifted
  toward the top, optional AM/PM when `Units.twelveHourClock`, vertical 4 px
  primary divider (0.8 opacity), date column with uppercase month
  (letter-spaced 4), day number, weekday. Colours: `primary`/`secondary`/
  `tertiary`; when `invertColors` is true (flip the light/dark set relative to
  current `Colors` mode) use `primary_container`/`secondary_container`/
  `tertiary_container`. Optional plate behind (`desktopClock.background.enabled`):
  rounded surface rectangle with `opacity` and padding (blur flag ignored as
  documented); shadow via `MultiEffect` (verify QtQuick.Effects shadow
  availability) with `shadow.opacity`/`blur` when `shadow.enabled`. Anchored
  using `BackgroundLayout.clockAnchor` inside the cutout with a 24 px margin,
  updating via `Time` singleton; scale changes animate via `Anim`.
- `quickshell/modules/background/VisualiserBars.qml` — fresh pure-QML Canvas
  renderer mirroring Caelestia's `VisualiserBars` behaviour: inputs `values`
  (targets), `primaryColor`/`secondaryColor`, `rounding`, `spacing`,
  `centerGap`, `animationDuration`; holds display values with exponential
  smoothing (`alpha = 1 - exp(-dtMs / (duration/3))`), `advance(dt)` called by
  a `FrameAnimation` running while active and `!settled`; geometry: two
  mirrored sides split by `centerGap` fraction of width, per side
  `count = values.length` slots, `barWidth = slotWidth - spacing`, bars rise
  from the bottom up to `0.4 * height`, rounded top corners radius
  `min(rounding, barWidth/2, barHeight)`, right side uses `values[i]`, left
  side uses mirrored index; vertical gradient top `primaryColor` → bottom
  `secondaryColor` (renderer receives `Qt.alpha(Colors.primary, 0.7)` and
  `Qt.alpha(Colors.inverse_primary, 0.7)`). Canvas repaints on display changes
  and resize; zero/invalid values skip bars.
- `quickshell/modules/background/Visualiser.qml` — places
  `VisualiserBars` over the cutout (left margin = cutout left + 4 × spacing,
  bottom anchored to cutout bottom, height ~ cutout height), reads
  `Config.background.visualiser`: `rounding = Appearance.radii.medium *
  visualiser.rounding`, `spacing = 4 * visualiser.spacing`, `centerGap`;
  acquires `Cava.acquire("background:" + screen.name)` only while enabled and
  `shouldBeActive` (`BackgroundLayout.visualiserShouldShow` with
  `Hypr.monitorFor(screen)?.activeWorkspace`), releases when hidden/disabled/
  destroyed; hides with opacity/offset animation (offset = 20% of cutout
  height downward, `Anim` tokens); handles `Cava.available === false`/zero
  values silently. Blur flag ignored/documented. Cava owner ids are distinct
  from slice 4's `"dashboard-visualiser"` so both can coexist.

### 5. Integration points

- `shell.qml`: add the background `Variants` (own commit; shared file — if
  slice 4 changed it for `BeatTracker`, re-read and add additively).
- `Drawers.qml` / `Frame.qml` / `DrawerHost.qml` / `DrawerEdgeSensors.qml`:
  names, progress/behaviors, guards, right-inset generalization, utilities
  corner drawer, sidebar/utilities hover+drag sensors, status toast mask
  region. Re-read before editing if slice 4 landed changes.
- `Keybinds.qml` / README / CLI:
  - Repurpose existing action id `"sidebar"` to "Notifications sidebar",
    `args: "shell drawers toggle sidebar"`, default `SUPER + N` (matches
    Caelestia and the user's dotfiles); `"showall"` (`SUPER + K`) remains the
    control-center shortcut. Add new action id `"utilities"` ("Utilities",
    `args: "shell drawers toggle utilities"`, default key empty so users bind
    it in Settings → Keybinds). Document in README keybind snippets and IPC
    docs (`drawers` names, new toast/background behaviour, limitations above).
  - `scripts/isleap_lib/core.py` `DRAWERS` += `"sidebar", "utilities"`;
    `isleap shell drawers list/toggle/open/isOpen` works unchanged.
- Tests:
  - New Node tests: `notif-grouping.test.mjs` (grouping order, urgency,
    preview slice, age/time formatting, clear targets, fullscreen toast
    filtering), `background-layout.test.mjs` (cutout geometry for bar edges/
    hidden bar, 9 clock anchors + fallback, visualiser autoHide),
    `recorder-format.test.mjs` (filename parse/sort/date labels, mode args),
    `sidebar-components.test.mjs`, `utilities-components.test.mjs`,
    `background-components.test.mjs` (static contract checks: keys used,
    Cava acquire/release owners, hover/drag thresholds, toaster max/fullscreen,
    record modes and quick toggle wiring, no legacy leftovers).
  - Update `legacy-cleanup.test.mjs` drawer names expectation and
    `file-size.test.mjs` to include new services/helpers/drawer dirs
    (`modules/drawers/sidebar`, `modules/drawers/utilities`,
    `modules/background`, new service QML/JS files) ≤300 lines each.
  - New/extended shell smoke test using `tests/run-shell.sh`:
    `drawers list` contains sidebar/utilities; toggle/open/isOpen/close each
    and verify clean logs; trigger a `toaster info` toast and check
    `toaster count`; background window starts clean with defaults (disabled
    overlay) and enabled config is covered by static/manual checks without
    editing the user's config.
  - Keep `qml-smoke.sh`, `launcher-smoke.sh`, `popouts-smoke.sh` green;
    `git diff --check`; stage only task files each commit.
- README: document sidebar/utilities/background features and keys, status
  toasts, new drawer names/IPC/CLI, updated keybind snippets, and the
  documented limitations (wallpaperEnabled/transition and blur flags).

## Edge cases and failure handling

- **Missing tools/services**: no `cava` → visualiser stays hidden/zero without
  warnings and releases cleanly; missing `gpu-screen-recorder`/recordings dir →
  recorder card still renders, start failure relies on existing Recorder
  behavior, empty list shows message; missing `nmcli`/Bluetooth/VPN provider/
  audio source → toggles disabled/off, no warnings.
- **Malformed state**: corrupt `notifs.json` ignored; unknown app names in
  `expandedNotifs` harmless; invalid clock position falls back to
  bottom-right; nonnumeric/missing monitor workspace → autoHide treats as
  visible; missing `paths.noNotifsPic`/unreadable image falls back to icon.
- **Fullscreen / DND**: popups suppressed by DND, by any slice-4 fullscreen
  rules when present, and while the sidebar is open; status toasts filtered by
  `utilities.toasts.fullscreen` using the focused monitor; DND does not hide
  shell status toasts.
- **Hover/mask safety**: every drawer/toast mask region returns 0 when hidden;
  closing/resizing animates mask in sync; background window has empty mask;
  disabling a drawer while open closes it and updates masks; external config
  changes apply live.
- **Concurrency with slice 4**: never overwrite their files; if slice 4 has
  landed, reuse `NotifRules.js`/its tests and keep them intact behind the
  entry facade; if `DrawerHost` was split, add sensors to
  `DrawerEdgeSensors.qml` and keep their hover-origin semantics.
- **Resource use**: Cava runs only while a consumer owns it; background
  `FrameAnimation` stops when bars settle or hidden; Toaster timer only runs
  while toasts exist; recorder/recordings listing polls only while utilities
  is open/after stops; notification timers stop when closed/destroyed.

## What's left to the builder / builder latitude

- Exact file splits to stay ≤300 lines (e.g. split sidebar row/actions,
  utilities cards, toaster card, clock sub-parts) and helper function names.
- Exact multipliers for clock font sizes/padding and visualiser bar timing
  (`animationDuration` from appearance tokens), as long as layout and motion
  match Caelestia's proportions described above.
- Exact tint mechanism for `paths.noNotifsPic` (MultiEffect colourisation if
  verified, otherwise acceptable dimmed image with icon fallback).
- Recording mode persistence location (local state or persistent property) and
  inline delete-confirm layout; exact recordings list refresh command.
- How hover-origin auto-close is shared with slice 4's implementation once it
  lands; rebuild/rebase order if shared files changed.
- Exact tests assertions beyond the listed contracts; any extra edge-case
  tests that keep pure logic honest.
- User-facing text tweaks within the English strings specified.

## Settled calls from the conversation

- Scope baseline: build against today's tree without waiting for slice 4;
  slice-4-only pieces (`NotifRules.js`, `DrawerEdgeSensors.qml`,
  `openHover`, `BeatTracker`, OSD/power changes) are not created here and are
  reused only if present when needed. Work order is background → utilities →
  sidebar notifications last (see Constraints).
- Bottom-right corner hover belongs to utilities while its hover sensor is
  active; the launcher bottom-edge sensor excludes that segment.
- Status toasts render only on the focused screen, filter fullscreen by the
  focused monitor, and stack above the utilities drawer and any bottom-right
  notification popup stack (notification toasts lift above utilities too).
- New right-edge full-height `sidebar` drawer for grouped notifications
  (control center stays isleap's own panel; its notification list continues to
  work through the same `Notifs` service). `SUPER + N` now toggles the sidebar;
  `SUPER + K` keeps control center.
- `utilities` is a bottom-right frame-corner drawer with the three Caelestia
  cards and a separate always-on status-toast stack; drawers remain one at a
  time; sidebar and utilities are mutually exclusive with other drawers.
- Background is a transparent bottom-layer overlay for clock + visualiser;
  awww and `WallpaperVideo` keep owning the wallpaper;
  `background.wallpaperEnabled`/`wallpaperTransition` and backdrop-blur flags
  stay unwired and documented in this slice.
- No settings pages/UI for the new keys yet (Settings/Nexus slice).
