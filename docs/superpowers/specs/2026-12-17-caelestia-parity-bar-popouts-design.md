# Caelestia parity — bar & popouts (slice 2) design

Date: 2026-12-17
Status: proposed
Reference: caelestia-shell v2.6.0 (unpacked at `/tmp/opencode/caelestia`)
Depends on: slice 1 foundations (`docs/superpowers/specs/2026-12-17-caelestia-parity-foundations-design.md`)

## Intent and why

This slice makes the bar match Caelestia v2.6.0: its modules, workspace
extras, tray behaviour and the full set of hover-driven bar popouts plus the
active-window / window-info surface.

The user chose the **floating Caelestia-style popout** presentation over
extending isleap's frame-attached `SectionPopup`: one floating card at a
time, anchored next to the bar edge, with Caelestia's content and
hover/click/keyboard behaviour. The launcher, dashboard, control centre and
power menu remain frame drawers; only the small bar popouts change.

## Goals

- Replace the frame-attached `SectionPopup` (audio/network/bluetooth/battery)
  and the frame-attached tray menu with one floating popout host per screen.
- Ship every Caelestia bar popout: active window (live preview), audio
  (output + input + volume), network (wireless + ethernet + rescan),
  wireless password dialog, Bluetooth, battery (power profiles), keyboard
  layouts, lock status, tray menus, and the detached window-info view.
- Work on all four bar edges (`left`, `top`, `right`, `bottom`), with
  placement clamped inside the frame cutout.
- Bar parity:
  - logo module (configured image or Arch/distro mark, click toggles launcher)
  - workspace extras: special-workspace view, labels + capitalisation,
    `displayType` / `specialDisplayType` (shapes/text/icons), custom
    workspace/special/window icon rules, ignored tags, gap markers,
    `showWindowsOnSpecialWorkspaces`, click-active-workspace toggles special
  - tray icon substitutions, hidden icons, passive filtering
  - status icons wired to the new popouts, gated by `bar.popouts.*`
  - active-window popout: hover when `activeWindow.showOnHover`, click otherwise
  - all new config keys already exist from slice 1; use them live
- Keep `qs -p quickshell` clean (no new errors/warnings), files ~≤300 lines,
  pure JS helpers covered by `node --test tests/js`.

## Non-goals

- Settings/Nexus pages for the new keys (the later Settings slice). Existing
  `BarPage` keeps working; add `"logo"` to its module list so reset/ordering
  does not drop it. No new settings UI this slice.
- Nexus detach views: "Open settings" buttons in audio/Bluetooth popouts call
  `Settings.show()` to the existing `services` page (placeholder target until
  the Settings slice); the popout closes.
- No launcher/dashboard/control-centre/power-menu redesigns.
- No new packages (do not require `xmllint`; parse
  `/usr/share/X11/xkb/rules/base.lst` directly, fallback `evdev.lst`).
- No new compiled QML plugin/C++; no i18n framework.
- Translation/tr strings stay plain English like the rest of isleap.
- No changes to user files outside this repo; do not touch `AGENTS.md` /
  `PROMPTS.md`.

## Constraints

- Follow `AGENTS.md`: fresh code (Caelestia is GPL-3.0 inspiration only),
  verify Quickshell 0.3.2 APIs present in its `.qmltypes`, one concern per
  file ~≤300 lines, `tests/js/file-size.test.mjs` extended with new service
  and popout files that risk growth, commit each working step.
- `Nmcli.qml` is already 294 lines: split before adding. `Hypr.qml` is 254
  lines: extract dispatch-string builders to `HyprDispatch.js`.
- Verified APIs on this machine:
  - `Quickshell.Services.UPower`: `PowerProfiles.profile` (writable),
    `hasPerformanceProfile`, `degradationReason`, `PowerProfile` enum
    (`PowerSaver`, `Balanced`, `Performance`),
    `PerformanceDegradationReason` enum (`None`, `LapDetected`,
    `HighTemperature`).
  - `Quickshell.Wayland.ScreencopyView`: `captureSource`, `live`,
    `constraintSize`, `sourceSize`, `hasContent`.
  - `Quickshell.Hyprland.HyprlandToplevel`: `wayland`, `lastIpcObject`,
    `workspace`, `monitor`, `title`, `address`.
  - `Quickshell.Bluetooth`: `BluetoothAdapter.{enabled, discovering,
    devices}`, `BluetoothDevice.{name, deviceName, address, icon, state,
    connected, paired, pairing, batteryAvailable, battery, connect(),
    disconnect(), pair(), cancelPair(), forget()}`, `BluetoothDeviceState`.
  - `/usr/share/X11/xkb/rules/base.lst` exists and has `! layout` sections.
- Hyprland config is Lua (0.55+); dispatches use `hl.dsp.*` strings via
  `Hyprland.dispatch`, quoted with a Lua-string escaping helper.
- Animations use `Appearance.anim.*`, `Anim`, `CAnim`; respect
  `Config.appearance.animScale` (0 disables).
- Tooling: Node v26 (`node --test tests/js`), Quickshell 0.3.2, tests via
  `tests/run-shell.sh` and `tests/qml-smoke.sh`.

## Approaches considered

- **A — keep frame-attached popups, extend content**: one shared
  `SectionPopup` growing out of the frame with flares and cutout semantics,
  extended with new sections and window info. Rejected: differs from
  Caelestia's hover card chrome and couples popout sizing to the frame.
- **B — floating Caelestia-style popout host (chosen)**: one active popout
  per shell in a floating `surface_container` card placed just inside the
  cutout next to the bar item's anchor, with Caelestia content, hover/open
  behaviour, password flow, tray menus and a detached window-info overlay.
  Matches Caelestia's interaction model and keeps later slices aligned while
  leaving frame drawers untouched.
- **C — separate overlay PanelWindow per popout**: isolated layer windows per
  screen. Rejected: duplicates mask/focus plumbing already in `Frame`, adds
  another layer-shell surface per screen for no visible benefit.

## Design

### 1. Popout state and host

New singleton `quickshell/services/Popouts.qml` (state only; no UI):

- `currentName: ""` — one of `activewindow`, `audio`, `network`,
  `wirelesspassword`, `bluetooth`, `battery`, `kblayout`, `lockstatus`,
  `traymenu` (plus `detachedMode: "" | "winfo"`).
- `screenName`, `anchorX`, `anchorY` (screen/window coordinates of the bar
  item centre), `pinned: false`, `keyboardActive: false`, `trayItem: null`
  (SystemTrayItem whose `.menu` is shown), `passwordNetwork: null`.
- `hasCurrent` derived from `currentName !== ""` or detached mode.
- Per-screen default anchors stored via `setBarAnchor(screenName, point)`
  (reported by each Bar's status capsule) so IPC/keybind `open(name)` works
  without a hover; IPC uses `Drawers.focusedScreenName()`-style selection.
- Functions: `show(name, screenName, anchorX, anchorY)` (hover/switch, not
  pinned), `togglePinned(name, screenName, anchorX, anchorY)` (bar click:
  close if same & pinned, else show + pin), `hoverEnter(name, screenName,
  anchorX, anchorY)` (ignored while any drawer is open or while a keyboard
  popout is active; shows/updates popout, cancels close timer),
  `hoverLeave()` / `cardHovered(bool)` (140 ms grace timer closes only if
  not pinned/keyboardActive/detached and pointer is not over the card),
  `close()`, `detach(mode)` (active window → `winfo`: keeps screen, hides
  floating card, pins + keyboard focus), `openPassword(network)` (from
  network popout), `backToNetwork()` (Esc/cancel in password), `refreshTray`
  etc. Opening a popout by click/keyboard closes any open frame drawer; a
  hover popout does not open while a drawer is open. Opening a frame drawer
  (`Drawers.open`) closes the popout.
- `needsKeyboard`: detached `winfo`, `wirelesspassword`, any pinned popout
  (click/IPC-pinned popouts need Esc), or a hover-opened tray menu at submenu
  depth > 1. Hover-opened non-keyboard popouts do not take keyboard focus.
  `needsFocusGrab`: `needsKeyboard` (pinned, keyboardActive, detached, or tray
  submenu depth > 1). `HyprlandFocusGrab` outside-click closes the popout.
- `IpcHandler target: "popouts"`: `open(name)`, `toggle(name)`, `close()`,
  `current()`, `list()`. IPC `open`/`toggle` behave like a bar click: they
  resolve the target screen (focused/main rule), use that screen's stored bar
  anchor (fallback: centre of the bar edge), open the popout **pinned** with
  keyboard focus so Esc/outside-click dismiss works. `open("traymenu")` is a
  no-op unless an active `trayItem` is set; `open("wirelesspassword")` with no
  `passwordNetwork` shows "Unknown network" with Connect disabled. Each bar
  module also reports its own live anchor on hover/click; the stored
  per-screen anchor is the status-capsule anchor for IPC/keybinds. (Legacy
  `drawers` sections are removed; `drawers` IPC keeps
  launcher/dashboard/controlcentre/power.)

Per-screen UI `quickshell/modules/popouts/PopoutHost.qml`, mounted in
`Frame.qml` beside `DrawerHost` at a higher `z`, visible only when
`Popouts.screenName === screenName` (or detached on that screen):

- Floating card: `StyledRect` in `Colors.surface_container`,
  radius `Appearance.radii.cardLarge` (28), padding 16, no gradient/shader.
  Content `Loader` per popout name with crossfade (fast/default effects);
  card width/height and x/y use `Anim` default/expressive spatial curves, so
  switching popouts animates size and position. Opening fades in and slides
  a few pixels from the bar edge (standard/expressive spatial; instant when
  `animScale = 0`).
- Placement is pure JS `quickshell/services/PopoutGeometry.js`:
  `place({width,height,edge,barThickness,frameThickness,cardWidth,cardHeight,anchorX,anchorY,margin})`
  → `{x,y,width,height}`. Cutout edges are `barThickness` on the bar edge and
  `frameThickness` elsewhere. The card sits `margin` (12 px) inside the
  cutout adjacent to the bar edge, centered along the edge on the anchor and
  clamped within the cutout minus margin. `WindowInfo` is centered via
  `centered({width,height,itemWidth,itemHeight})`.
- Hover grace: card has a `HoverHandler` reporting `Popouts.cardHovered`;
  bar cells report `Popouts.hoverEnter(...)` / `hoverLeave()`. The 140 ms
  timer bridges the gap between bar and card.
- Mask: `PopoutHost` exposes `maskX/maskY/maskWidth/maskHeight` (card bounds;
  detached = WindowInfo bounds). `Frame` adds this region to its `mask`.
- Focus: `Frame.WlrLayershell.keyboardFocus` becomes `OnDemand` when
  `Drawers` needs focus or `Popouts.needsKeyboard` on that screen. Popout
  `Esc`: WindowInfo closes; password returns to network; tray submenu pops,
  root closes; pinned or hover popouts close. `HyprlandFocusGrab` in `Frame`
  (shared or second grab, only one active owner because popout/drawer
  exclusivity is enforced) is active when `Popouts.needsFocusGrab &&
  Popouts.screenName === screen`; `onCleared` closes the popout. Clicking
  outside or switching focus closes. Keyboard input for password/window-info
  is handled by a focused `FocusScope` inside the host; password keys are
  captured explicitly.
- Auto-hide bar: while a popout is open on a screen (and for the brief grace
  timer), the bar stays revealed even when the pointer leaves the bar strip
  for the card; once the popout closes, the bar hides again if the pointer is
  not over the strip. Hover popouts stay usable with `bar.autoHide` +
  `bar.showOnHover`. If the bar is hidden for another reason (config change,
  screen removal), close its popout.
- Detached window info: host draws a full-screen scrim
  `Qt.alpha(Colors.scrim, 0.5)` (fade in/out, not in mask) and centers
  `WindowInfo` sized from screen height × 0.7; hidden while floating card is
  active. Esc/outside click closes all popout state. `WindowInfo` updates
  live with `Hypr.activeToplevel`.
- "Open settings" in audio/Bluetooth closes the popout and calls
  `Settings.page = "services"; Settings.show()` (placeholder until the
  Settings slice).
- Remove legacy plumbing: delete `modules/drawers/SectionPopup.qml`,
  `modules/drawers/sections/*`, `frame/bar/TrayMenu.qml`,
  `frame/bar/TrayMenuRow.qml`; drop section state/mask from `Drawers`,
  `DrawerHost`, `Frame`, `Bar`, `StatusCapsule`; remove `statusAnchor`
  special-case from `Bar` in favour of `Popouts.setBarAnchor`.

### 2. Popout contents

All popouts live under `quickshell/modules/popouts/`, reuse isleap components
(`MaterialIcon`, `StyledRect`, `M3Switch`, `M3Slider`, `PillButton`,
`IconButton`, `DashState`/`StateLayer`, `Anim`, `CAnim`), and keep each file
≤300 lines (split large ones, e.g. wireless/ethernet lists, bluetooth device
row). Shared small controls live in `modules/popouts/common/`
(`PopoutHeading.qml`, `PopoutRow.qml` radio/action row,
`PopoutToggle.qml`, `PopoutActionButton.qml`, `CircularSpinner.qml`).

- **ActiveWindowPopout** (`activewindow`, content width 400): app icon
  (heuristic lookup by class, fallback `image-missing`) + title + class
  (elided) + chevron button that calls `Popouts.detach("winfo")`; below, live
  `ScreencopyView { captureSource: Hypr.activeToplevel?.wayland; live:
  visible; constraintSize: Qt.size(400, 400) }` clipped to radius 16. No
  active toplevel → compact "No active window" placeholder. Popout closes
  when active toplevel disappears while not detached? Keep showing placeholder.
- **AudioPopout** (`audio`, width 320): "Output device" heading + radio rows
  from `Audio.sinks` (click `Audio.setAudioSink`), "Input device" heading +
  rows from `Audio.sources` (click `Audio.setAudioSource`), volume label
  "Volume (N%)" / "Volume (muted)", slider row (`M3Slider` 52 px) with mouse
  wheel increment/decrement, and "Open settings" action button. Graceful
  "No audio output available" when `!Audio.available`.
- **NetworkPopout** (`network`, width 320): initial view is `ethernet` when
  `Nmcli.activeEthernet` exists, else `wireless`. Wireless section: heading
  "Wireless", Enabled toggle (`Nmcli.setWifiEnabled`), available count,
  top 8 networks sorted active-first then signal descending (via pure helper)
  with signal/lock icon, SSID (primary/medium when active), connect /
  disconnect button with spinner while `net.connecting`; click active →
  `Nmcli.disconnect()`; open/secured saved → `Nmcli.connect(ssid, "")`;
  open/secured needs password → `Popouts.openPassword(net)` directly or
  reacts to `Nmcli.passwordRequired`. Rescan pill button
  (primaryContainer, `wifi_find`, spinner while `Nmcli.scanning`, calls
  `Nmcli.rescanWifi()`). Ethernet section: heading "Ethernet", device count,
  rows using `Nmcli.ethernetDevices` sorted connected-first (cable icon,
  `device.name`, connect/disconnect button calling
  `Nmcli.connectEthernet(connection, name, cb)` /
  `Nmcli.disconnectEthernet(connection, cb)`). Unavailable/tool-missing state
  shows "NetworkManager unavailable". No ethernet devices → list hidden with
  count 0.
- **WirelessPasswordPopout** (`wirelesspassword`, width 400): lock icon,
  "Enter password", "Network: <ssid>", status text ("Connecting..." or
  "Connection failed. Please check your password and try again." in error
  color), masked password field (focus scope showing one dot per char,
  placeholder "Password", error border); key handling: printable chars
  append, Backspace removes last, Ctrl+Backspace clears, Enter connects,
  Esc returns to network popout, Tab ignored; clicks focus field. Cancel /
  Connect pill buttons; Connect enabled when buffer non-empty and not
  connecting. On connect: call `Nmcli.connect(ssid, password)`, enter
  connecting; on `Nmcli` active becoming this SSID → back to network popout
  (and network popout closes/handles success); on `Nmcli.connectionFailed
  (ssid)` for this network → error state, clear buffer, `Nmcli.forget(ssid)`,
  re-enable. Buffer editing and validation are pure functions in
  `PopoutHelpers.js` (tested).
- **BluetoothPopout** (`bluetooth`, width 300): heading "Bluetooth",
  Enabled toggle (`adapter.enabled = checked`), Discovering toggle
  (`adapter.discovering = checked`), text "N devices available (M
  connected)" (singular-aware), top 5 devices sorted connected → paired →
  named (use `Bluetooth.devices` order, already sorted; ensure existing
  sorting puts paired before unpaired/named): icon (icon rule), name,
  battery icon when connected (`battery_available ? batteryIcon(battery,
  false) : battery_alert`, error when <20%), connect/disconnect circular
  button (primary background when connected, link_off/link, spinner and
  hidden icon while state is Connecting/Disconnecting, click flips
  `connected`), paired device forget button (`delete`, click `forget()`),
  "Open settings" action button. Unavailable adapter → disabled toggles and
  "Bluetooth unavailable".
- **BatteryPopout** (`battery`, width 250): "Remaining: N%" or "No battery
  detected"; time line using `formatDuration`: on battery → "Time remaining:
  …" or "Calculating remaining battery life...", charging → "Time until
  charged: …", full → "Fully charged!", no battery → "Power profile: <name>";
  performance-degradation card when `PowerProfiles.degradationReason !==
  PerformanceDegradationReason.None` (error background, warning icons,
  "Performance degraded", reason text "The device is too hot" / "The device
  is on a lap" / "Unknown reason"); three-profile pill switcher
  (energy_savings_leaf, balance, rocket_launch) with animated primary
  indicator on surface_container background, click sets
  `PowerProfiles.profile`. Hide switcher if no PowerProfiles support? Keep
  visible but ignore failures (UPower proxy is a singleton); rendering must
  not error on desktops without a battery.
- **KbLayoutPopout** (`kblayout`, width 320): heading "Keyboard layouts";
  list rows for layouts other than active (`Keyboard.layouts.filter(index !==
  activeIndex)`), label from base.lst ("US - English (US)"), click switches
  (`Keyboard.switchToLayout(index)`), disabled for index > 3 with tooltip
  "XKB limitation: maximum 4 layouts allowed"; divider then active row with
  primary keyboard icon + active label; pop animation on active change. Open
  refreshes layout data; if >4 layouts and `Config.utilities.toasts.kbLimit`
  is true, show one Toaster warning on refresh (as Caelestia). Unavailable
  hyprctl → "Keyboard layouts unavailable".
- **LockStatusPopout** (`lockstatus`, auto width ~220): two text rows "Caps
  lock enabled/disabled" and "Num lock enabled/disabled" from Keyboard.
- **TrayMenuPopout** (`traymenu`, width 300): renders `Popouts.trayItem.menu`
  with `QsMenuOpener` as a stack (current handle); rows: separators (1 px
  outlineVariant), enabled/disabled colors, optional icon (`IconImage`),
  label elided, chevron for children; clicking a leaf triggers
  `entry.triggered()` and closes; clicking a submenu pushes it (sets
  `Popouts.trayDepth`), Back row pops; opacity/scale transition on
  push/pop; Backspace pops, Esc pops/closes. Empty menu → do not open.
- **WindowInfo** (`detachedMode === "winfo"`, under
  `modules/popouts/windowinfo/`): height `screen.height * 0.7`; RowLayout:
  left preview pane (rounded clip, `ScreencopyView` live constrained to
  preview area maintaining screen/window aspect; placeholder `web_asset_off`
  + "No active client" / "Try switching to a window" when none; bottom
  caption "`<title>` on monitor `<name>` at `<x>`, `<y>`"), right column
  (width 500): details card `surface_container` radius 24 with title
  (large/medium, centered), class (tertiary), divider, then detail rows:
  Address (`0x<address>`), Position, Size, Workspace, Monitor (name/id/pos),
  Initial title, Initial class, PID, Floating, Xwayland, Pinned, Fullscreen
  state (off/maximised/on/unknown) — icons and primary/secondary/tertiary
  accents; actions card `surface_container` radius 24: "Move to workspace"
  row with expand toggle, 10-workspace grid (five columns; workspace numbers
  based on current decade `floor((max(1, activeWsNumber)-1)/10)*10+1..+10`,
  current disabled), buttons Float/Tile, Pin/Unpin (only when floating),
  Kill (errorContainer); each dispatches via Hypr helpers using normalized
  window address.

### 3. Service and helper changes

New pure JS helpers in `quickshell/services/` (each `.pragma library`,
covered by Node tests):

- `PopoutGeometry.js` — edge placement/clamping + centered rect.
- `PopoutHelpers.js` — policy: `statusPopoutName(id, config)` (maps
  lockStatus→lockstatus, kbLayout→kblayout, microphone→audio, etc.; returns
  `""` when `bar.popouts.statusIcons` false or unknown); active-window trigger
  `activeWindowPopoutMode(config)` → `"hover"` (popouts.activeWindow &&
  showOnHover), `"click"` (popouts.activeWindow && !showOnHover), `"off"`;
  tray filter/sort index helper over tray items with `hiddenIcons` and
  `Passive` status; tray icon substitution resolution
  (`resolveTrayIcon(id, icon, subs)`); password buffer reducer
  (`editPassword(buffer, key)` actions: append, backspace, clear; connect
  enabled when non-empty); `formatDuration(seconds)`; network list sort and
  unique helpers for the popout.
- `WorkspaceFormat.js` — `resolveDisplayType(displayType, legacyStyle)`:
  `icons`/`text` win when displayType set to those, otherwise legacy
  `bar.workspaceStyle` (`shapes|pills→shapes`, `dots→dots`,
  `numbers→text`); `formatLabel({address, name, focused, occupied, labels,
  capitalisation})` (priority activeLabel→occupiedLabel→label→numeric
  address or first char of trimmed `special:`/named workspace; capitalisation
  preserve/upper/lower); `matchIconRule(name, rule)` / `matchIconRuleList`
  (name or regex/flags/icon; tolerate objects/arrays); `workspaceWindows`
  helpers and `isIgnoredToplevel(ipc, ignoredTags)` (requires class+mapped,
  ignores `ipc.tags` entries with trailing `*` stripped matching ignoredTags).
- `KbLayoutParse.js` — parse `hyprctl -j devices` main keyboard into layout
  token list + active index + active short code; parse `base.lst`/`evdev.lst`
  layout section into code→name map; `prettyLabel(token, map)` → "US -
  English (US)" style (Caelestia `_short`: "Language (CC)" from
  "Language (Region)"; fallback code).
- `IconRules.js` — matchIconRule/List, custom app category icon lookup (given
  categories + configured windowIcons rules), bluetooth icon rules, network
  signal icon (0..4 + `_locked`), battery icon levels (charged/discharging
  variants as Caelestia), luaString/window dispatch helpers can live in
  `HyprDispatch.js`.
- `HyprDispatch.js` — `luaString`, `focusWorkspace`, `toggleSpecial`,
  `moveWindow`, `toggleFloat`, `togglePin`, `killWindow` string builders with
  normalized addresses; used by `Hypr.qml`.

Service changes:

- `Hypr.qml`: expose `toplevels`/`toplevelsForWs(address, ignoredTags)` (filter
  mapped + class + ignored tags), `isSpecialWorkspace(ws)` (`lastIpcObject.type
  === "special"`), `specialWorkspaceFor(monitor)` existing, `trimWsName`,
  `activeWsNumber` (`Number(focusedWorkspace.address) || 0`),
  `toggleSpecial(name)` (`hl.dsp.workspace.toggle_special(...)`),
  window move/float/pin/kill wrappers; `appCategoryIcon` consults
  `bar.workspaces.windowIcons` rules first; normalize address helper reused.
  Keep existing binding names (`activeAppId`, `activeToplevel`, etc.) intact.
- `Keyboard.qml`: keep lock keys + `layout` short code; add `layouts`
  (`[{layoutIndex, token, label}]`), `activeLayoutIndex`,
  `activeLayoutLabel`; load XKB label map via `FileView` of base.lst/evdev.lst
  (parse lazy on completion); parse devices via `KbLayoutParse.js`;
  `switchToLayout(index)` runs `hyprctl switchxkblayout all <index>` then
  refresh; `refreshLayouts()` forces a poll; existing toasts preserved.
- `Nmcli.qml` (must stay ≤300 lines): add `connectingSsid` read-only
  (`_connectingSsid`), `rescanWifi()` alias → `scan()`,
  `disconnectFromNetwork()` alias → `disconnect()`, ethernet operations via
  new `NmcliEthernet.qml` component (connect/disconnect `nmcli connection
  up/down` or `device connect` based on fields; callback on completion;
  refresh device state; emits/changes Nmcli state). Add
  `signal passwordRequired(var network)` emitted from connect result when
  failure output matches `detectPasswordRequired` and no password was
  supplied; `connectionFailed(ssid)` for real failures (incl. wrong password).
  Split saved-SSID resolution into `NmcliSaved.qml` to stay under line cap.
  Keep existing state/fields used by `Network.qml`, `NetworkSection` (removed)
  and dashboard/control center.
- `Bluetooth.qml`: add helper `setEnabled(value)`, `setDiscovering(value)`
  wrappers over adapter (safe when unavailable); keep existing `devices`
  ordering (connected → paired → named).
- `Battery.qml` unchanged in shape; power-profile popout uses UPower
  directly; helper formatting lives in `PopoutHelpers.js`.

### 4. Bar parity

- **Logo module**: add `"logo"` to Bar's known modules and BarPage
  `knownModules`/metadata. New `bar/OsIcon.qml`: if `Config.general.logo` is a
  non-empty path render it via `Image` (preserve aspect, rounded), else
  `ArchIcon` when `SystemInfo.isArch`, else Material icon `computer`.
  Clicking toggles launcher (existing `launcherRequested`). Size fits bar
  capsule (~24–28 px).
- **Workspaces** (`Workspaces.qml`, `workspaces/*`): keep isleap capsule,
  shape morph, active trail/indicator, occupied background; add:
  - special workspace overlay: when `Hypr.specialWorkspaceFor(monitor)` is
    active, normal list scales to 0.8 / fades to 0.5 (no blur shader on
    NVIDIA) and shows special list (all special workspaces on that monitor or
    all monitors when `!perMonitor`), display per `specialDisplayType` +
    `specialWorkspaceIcons` + `showWindowsOnSpecialWorkspaces`; clicking a
    special cell focuses/toggles that special workspace, clicking empty area
    toggles `"special"`.
  - cells keyed by workspace address (numeric addresses "1".. for unoccupied
    group; named/special addresses otherwise), labels via
    `WorkspaceFormat.formatLabel` (config `label`, `occupiedLabel`,
    `activeLabel`, `capitalisation`), icon-rule display mode for shapes/text/
    icons (`displayType`; legacy `workspaceStyle` compatibility per helper),
    `windowIcons` custom rules in window icon symbols, ignored tags filter,
    `hasWindows = occupied && showWindows && maxWindowIcons > 0`, gap markers
    component when `!showUnoccupied` (1 px outline separators for skipped
    workspace numbers), active click toggles special when already focused.
  - window list helpers move to `Hypr.toplevelsForWs(address, ignoredTags)`.
- **Tray** (`bar/Tray.qml`): display filtered items (skip Passive and
  `hiddenIcons`), icon source resolved via `resolveTrayIcon` (iconSubs
  `{id, icon, image}` or `?path=` theme fix), keep recolour/compact/background;
  each cell exposes hover/open popout caller and right-click menu open; tray
  count/indices consistent with filtered items. Semantics: hover over an item
  with a menu opens the tray-menu popout unpinned when `bar.popouts.tray` is
  true and its cell anchor is reported; left click activates; middle click
  secondaryActivate; right click opens the tray-menu popout **pinned**
  (keyboard focus/Esc) when `bar.popouts.tray` is true and the item has a
  menu, otherwise `secondaryActivate()`. Items with `onlyMenu` follow the
  same menu rules (fallback `activate()` if no popout). When
  `bar.popouts.tray` is false, no tray popout opens (right click falls back to
  `secondaryActivate()`). Tray menu popout replaces old `TrayMenu.qml`.
- **Status capsule** (`StatusCapsule.qml`): each interactive cell emits
  `popoutHovered(name, anchorPoint, entered)` / `popoutRequested(name,
  anchorPoint)` with anchor mapped to bar/window coords; names from
  `PopoutHelpers.statusPopoutName`; lock status cell interactive only when
  shown; kbLayout interactive; network icon uses Nmcli active ethernet/strength
  (fallback `Network.icon`); existing icon order/disabled/colors preserved.
- **Active window** (`bar/ActiveWindow.qml`): emit hover/click popout signals
  using `activeWindowPopoutMode`: hover mode opens on hover (title behavior
  unchanged); click mode toggles pinned popout on click; anchor is module
  centre.
- **Bar** (`Bar.qml`, `Frame.qml`): wire module signals to `Popouts` with
  screen name; map anchors in Bar coords (= Frame coords); call
  `Popouts.setBarAnchor` from status capsule geometry; open drawers closes
  popouts; hover drawers while popout open ignore? (only one owner: opening
  drawer closes popout); close popout when bar auto-hides; scroll actions and
  workspace scrolling remain (`Hypr.cycleWorkspace`/`focusWorkspace`).
  Remove `sectionRequested/sectionHovered` signals and hover timer.

### 5. Files (indicative)

New:
```
quickshell/services/Popouts.qml
quickshell/services/PopoutGeometry.js
quickshell/services/PopoutHelpers.js
quickshell/services/WorkspaceFormat.js
quickshell/services/KbLayoutParse.js
quickshell/services/IconRules.js
quickshell/services/HyprDispatch.js
quickshell/modules/popouts/PopoutHost.qml
quickshell/modules/popouts/PopoutContent.qml (if splitting loader)
quickshell/modules/popouts/common/*.qml
quickshell/modules/popouts/ActiveWindowPopout.qml
quickshell/modules/popouts/AudioPopout.qml
quickshell/modules/popouts/NetworkPopout.qml
quickshell/modules/popouts/NetworkWirelessList.qml
quickshell/modules/popouts/NetworkEthernetList.qml
quickshell/modules/popouts/WirelessPasswordPopout.qml
quickshell/modules/popouts/BluetoothPopout.qml
quickshell/modules/popouts/BluetoothDeviceRow.qml
quickshell/modules/popouts/BatteryPopout.qml
quickshell/modules/popouts/KbLayoutPopout.qml
quickshell/modules/popouts/LockStatusPopout.qml
quickshell/modules/popouts/TrayMenuPopout.qml
quickshell/modules/popouts/windowinfo/WindowInfo.qml
quickshell/modules/popouts/windowinfo/WindowPreview.qml
quickshell/modules/popouts/windowinfo/WindowDetails.qml
quickshell/modules/popouts/windowinfo/WindowActions.qml
quickshell/modules/frame/bar/OsIcon.qml
quickshell/modules/frame/bar/GapMarkers.qml
quickshell/modules/frame/bar/SpecialWorkspaces.qml
quickshell/services/NmcliEthernet.qml
quickshell/services/NmcliSaved.qml
```
Modified: `Frame.qml`, `Bar.qml`, `bar/StatusCapsule.qml`, `bar/ActiveWindow.qml`,
`bar/Tray.qml`, `bar/Workspaces.qml`, `bar/workspaces/*`,
`DrawerHost.qml`, `Drawers.qml`, `Hypr.qml`, `Keyboard.qml`, `Nmcli.qml`,
`Bluetooth.qml`, `SettingsDefaults.js` (none needed), `BarPage.qml` (logo
module metadata), `README.md` (popout docs + IPC). Deleted: `SectionPopup.qml`,
`modules/drawers/sections/*`, `bar/TrayMenu.qml`, `bar/TrayMenuRow.qml`.

### 6. Tests and verification

Pure JS tests added to `tests/js/` using existing `tests/lib/qml-library.mjs`:
- `popout-geometry.test.mjs` (four edges, clamping, small screens, centered)
- `popout-helpers.test.mjs` (status gating/mapping, active-window modes, tray
  filtering/index/subs, password reducer, duration formatting, network sort)
- `workspace-format.test.mjs` (labels, capitalisation, display-type compat,
  icon rules, ignored toplevel tags, special workspace selection)
- `kblayout-parse.test.mjs` (device parse, base.lst/evdev parse, pretty
  labels, visible/disabled index rules)
- `icon-rules.test.mjs` (bluetooth/network/battery/custom category + tray)
- `hypr-dispatch.test.mjs` (lua escaping and window/special dispatches)
- extend `file-size.test.mjs` with new service/popout files as needed.
- Extend QML smoke/IPC: `tests/run-shell.sh` script opening each popout via
  `qs ipc --pid "$PID" call popouts open <name>` (`activewindow`, `audio`,
  `network`, `bluetooth`, `battery`, `kblayout`, `lockstatus`, `traymenu`? if
  tray item available; `wirelesspassword` only if opened through state—guard
  skip), then close; assert `popouts current` empty; all with clean logs.
  Optionally add `tests/popouts-smoke.sh` wrapper; file-size and qml-smoke
  remain green.

Manual/verification checks (run shell, read logs): hover each status icon on
every bar edge, move pointer from bar into popout across the gap (stays
open), leave (closes after grace), click (pins; outside click/Esc closes),
active window hover/click + detach + window actions on a real window, network
password flow (if Wi-Fi present), bluetooth list if available, battery
profiles (UPower), keyboard layout switching, special workspace display,
workspace labels/icons/capitalisation from config, tray hidden/substitution,
logo module, `animScale = 0` instant transitions, no stuck mask regions.

## Builder latitude / settled calls

- Existing `Settings` window is used for "Open settings" (page `services`)
  until the Settings slice adds Nexus pages.
- Hover grace 140 ms; card margin 12 px; card radius 28; styling via isleap
  tokens.
- No active window shows a compact placeholder in the active-window popout
  instead of Caelestia's negative-width hidden state.
- `workspaces.displayType` vs legacy `bar.workspaceStyle`: icons/text from
  displayType when explicitly those; otherwise legacy `workspaceStyle`
  preserves current users' dots/numbers setup. Settings UI for the new keys
  stays for the Settings slice.
- Pinning a popout (bar click, right-click tray, IPC open) takes
  `OnDemand` keyboard focus and activates the focus grab so Esc and
  outside-click both dismiss it; hover-opened popouts stay focusless unless
  they are the password dialog or a tray submenu.
- IPC `open` pins; anchors default to the stored status-capsule anchor per
  screen; `traymenu` IPC needs a tray item; `wirelesspassword` IPC without a
  network renders the "Unknown network" fallback.
- Auto-hide keeps the bar revealed while its popout is open; tray hover opens
  unpinned, right-click opens pinned, and `bar.popouts.tray = false` disables
  tray popouts (`secondaryActivate` fallback).
