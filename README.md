# isleap-shell

A Material You desktop shell for Arch Linux + Hyprland, written in QML for
[Quickshell](https://quickshell.org). The screen is framed by a surface-colored
border; the bar lives in that frame, and drawers grow out of it with concave
flares instead of floating as separate windows.

The `isleap` CLI owns the colour scheme (Caelestia-style named schemes and
flavours plus a dynamic scheme generated from the current wallpaper via
Matugen), renders every app template and recolors the shell and, optionally,
Kitty, Starship, btop, GTK/Qt, KDE color schemes and Hyprland borders live.
Wallpapers are rendered in-shell per screen with pure-QML transitions when
`background.enabled` and `background.wallpaperEnabled` are on, with awww and
the legacy video window as fallback when in-shell rendering is disabled.

## Requirements

Install with pacman/yay (names can vary; verify with `yay -Ss`):

- Shell: `quickshell`, `qt6-multimedia`, `qt6-multimedia-ffmpeg`, `matugen`,
  `awww`, `jq`, `python`, `python-pillow`, `cava` (audio visualiser),
  `glib2` (`gdbus`, logind sleep/lock watching)
- Desktop integration: `hyprland`, `hyprlock`, `hyprsunset`, `brightnessctl`,
  `playerctl`, `cliphist`, `wl-clipboard`, `libnotify`, `grim`, `slurp`,
  `fuzzel`, `swappy`, `gpu-screen-recorder`, `ffmpeg`, `networkmanager`
  (`nmcli`, network/VPN management)
- Fonts: `ttf-rubik-vf`, `ttf-jetbrains-mono-nerd`, `ttf-material-symbols-variable`
- Optional: `qalc` (Qalculate CLI for the launcher calculator; falls back to
  the built-in parser), `ddcutil` or `asdbctl` (external monitor brightness;
  asdbctl for Apple Studio Display), `kitty` (monitor editor
  and "Open in terminal" from the file manager), `trash-cli` (Trash fallback
  for files on mounts where `gio trash` refuses), `nvidia-utils` (GPU card on
  the Performance tab; hidden if `nvidia-smi` is absent)

`scripts/install.sh` checks these, links `~/.config/quickshell` and
`~/.config/matugen` into this checkout (backing up conflicting paths), links
the `isleap` CLI into `~/.local/bin`, creates the state directories and never
installs packages or touches your Hyprland config.

## Setup

```bash
git clone https://github.com/isleap9/isleap-shell.git ~/Documents/GitHub/isleap-shell
cd ~/Documents/GitHub/isleap-shell
./install.sh
qs -n -d
```

State and user settings:

- `~/.config/isleap-shell/config.json` — written and watched by
  `quickshell/config/Config.qml`. Missing keys use defaults; edits from the
  settings window apply live.
- `~/.config/isleap-shell/tokens.json` — optional sparse overrides for the
  internal shell design tokens (see “Shell tokens” below).
- `~/.config/isleap-shell/monitors/<screen>/config.json` — optional sparse
  per-monitor config overrides (see “Per-monitor configuration” below).
- `~/.config/isleap-shell/monitors/<screen>/tokens.json` — optional sparse
  per-monitor token overrides for radii, spacing and fonts.
- `~/.config/isleap-shell/cli.json` — CLI-only settings (`toggles`,
  `resizer.rules`, `record.extraArgs`, `theme`/`wallpaper` postHooks).
- `~/.config/isleap-shell/templates/` — optional Caelestia-style user templates
  (`{{ primary.hex }}`, `{{ mode }}`) rendered to
  `~/.local/state/isleap-shell/theme/`.
- `~/.local/state/isleap-shell/colors.json` — generated palette consumed by
  `quickshell/services/Colors.qml`.
- `~/.local/state/isleap-shell/scheme.json` — current named/dynamic scheme
  (name, flavour, mode, variant, colours).
- `~/.local/state/isleap-shell/weather-cache.json` — last Open-Meteo response
  used when offline.
- `~/.local/state/isleap-shell/launcher.json` — application launch
  frequencies used for launcher result ordering.
- `~/.local/state/isleap-shell/notifs.json` — persistent notification history
  shared by the notification sidebar, control center list and toasts.

### Per-monitor configuration

Besides the global `config.json`, each connected screen (using its Hyprland
monitor name such as `DP-1`) can override any per-monitor setting in its own
sparse file:

`~/.config/isleap-shell/monitors/<screen>/config.json`

Only the keys you write need to be present; every other key inherits from the
global `config.json`, key by key. Files are watched and applied live, and
writes stay sparse, create the monitor directory on first write, and preserve
unrelated keys. The settings window writes these sparse overlays through the
`Config.forScreen(screen)` API when a monitor scope is selected (see “Settings
window” below). Malformed JSON or a non-object root is ignored (the screen
falls back to global values) and its writes are refused until fixed;
wrong-typed entries in a valid file are ignored per key and preserved on
unrelated writes. Empty `""` is the writable global root; invalid screen names
(for example ones containing `/`, `\` or `..`) resolve read-only to globals
and never touch files.

Per-monitor overrides are supported for every setting except these global-only
keys (matching Caelestia's global-only model):

- Entire sections: `monitors`, `fileManager`, `theming`, `keybinds`,
  `services`.
- `appearance`: `mode`, `schemeType`, `schemeName`, `schemeFlavour`,
  `contrast`, `wallpaper`, `wallpaperDir`, `avatar`, `customSeed`,
  `animScale`, `curvePreset`, `transparency.*`.
- `general`: `logo`, `language`, `apps.*`, `idle.*`, `battery.*`.
- `bar`: `workspaces.workspaceIcons`, `workspaces.specialWorkspaceIcons`,
  `workspaces.ignoredTags`, `workspaces.windowIcons`, `tray.iconSubs`,
  `tray.hiddenIcons`.
- `launcher`: `specialPrefix`, `enableDangerousActions`, `vimKeybinds`,
  `favouriteApps`, `hiddenApps`, `prefixes.*`, `useFuzzy.*`, `actions`,
  `wallpapers.dir`.
- `dashboard`: `weather.*`, `mediaUpdateInterval`, `resources.intervalMs`.
- `notifications`: `timeoutMs`, `doNotDisturb`, `expire`, `fullscreen`,
  `fullscreenExpireTimeout`, `actionOnClick`.
- `utilities`: `toasts.*`, `vpn.*`, `gameMode.*`.
- `lock`: `enabled`, `enableFprint`, `maxFprintTries`, `enableFaceAuth`,
  `faceAuthProvider`, `maxFaceAuthTries`, `triggerFaceAuthOnWake`,
  `enableSessionControls`.
- `nexus.networkRescanInterval`; `paths.lyricsDir`.

`osd`, `session`, `sidebar`, `drawers` and `background` have no global-only
keys. Global-only reads through a screen proxy return the global value and
overlay writes to them are ignored. The shell resolves per-window screen
config in pure QML (`QsWindow.window.screen.name`) — no compiled QML plugin or
build step is required.

Useful `Config` APIs: `Config.forScreen(screen)`,
`Config.screenError(screen)`, `Config.resetScreenOption(screen, "section.key")`
(removes one override so it inherits global again), `Config.resetScreen(screen)`
(clears the monitor file) and `Config.isGlobalOnly("section.key")`.

The settings window edits per-monitor settings through a **Global / monitor
scope selector** shown in the header of every per-screen page (Background,
Tokens, Bar, Drawers, Sidebar, Utilities, OSD, Notifications, Session,
Launcher, Dashboard). In Global scope controls write the global
`config.json`/`tokens.json` as before; selecting a monitor writes only that
screen's sparse `monitors/<screen>/config.json` (plus `tokens.json` for
tokens). Global-only rows are visibly locked in monitor scope instead of
writing an ignored overlay key. Rows whose value comes from a monitor override
show an override badge with a per-row reset action, and **Reset monitor**
clears both the selected screen's config and token overlays without touching
other monitors or the global files. A malformed overlay file surfaces an
error banner naming the file and disables editing for that monitor (writes
are refused) until it is fixed; Global scope keeps working. Global edits do
not remove existing per-monitor overrides.

### Shell tokens

Internal design tokens (radii, spacing, typography and motion) can be
overridden without editing QML. Global overrides live in
`~/.config/isleap-shell/tokens.json`; per-monitor overrides for radii,
spacing and fonts live in `monitors/<screen>/tokens.json`. Files are sparse
JSON objects, watched live, and validated per key (invalid/unknown values fall
back to the next layer or built-in default; malformed JSON/non-object root
sets `Appearance.loadError`/`Appearance.screenError(screen)` and refuses writes
rather than clobbering the file). All keys and built-in defaults:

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
      "emphasized": [0.05, 0, 0.13333333333333333, 0.06, 0.16666666666666666, 0.4, 0.20833333333333334, 0.82, 0.25, 1, 1, 1],
      "emphasizedAccel": [0.3, 0, 0.8, 0.15, 1, 1],
      "emphasizedDecel": [0.05, 0.7, 0.1, 1, 1, 1],
      "standard": [0.2, 0, 0, 1, 1, 1],
      "standardAccel": [0.3, 0, 1, 1, 1, 1],
      "standardDecel": [0, 0, 0, 1, 1, 1],
      "fastSpatial": [0.42, 1.67, 0.21, 0.9, 1, 1],
      "defaultSpatial": [0.38, 1.21, 0.22, 1, 1, 1],
      "slowSpatial": [0.39, 1.29, 0.35, 0.98, 1, 1],
      "fastEffects": [0.31, 0.94, 0.34, 1, 1, 1],
      "defaultEffects": [0.34, 0.8, 0.34, 1, 1, 1],
      "slowEffects": [0.34, 0.88, 0.34, 1, 1, 1]
    }
  }
}
```

- Curves are arrays of finite numbers of length ≥6 and a multiple of 6 (Qt
  `BezierSpline` segment layout); the 12 names above correspond to the
  `Appearance.anim.<name>Curve` properties. All `anim` keys (durations and
  curves) are global-only: entries under `anim` in a per-monitor token file are
  ignored.
- Precedence: built-in defaults < global `tokens.json` < per-monitor
  `tokens.json` (radii/spacing/fonts). `appearance.animScale` multiplies the
  duration tokens as before; choosing a non-`material` `appearance.curvePreset`
  (smooth/snappy/linear) still overrides the curve shape; `radii.frame` follows
  the per-screen `appearance.frameRadius`; `fonts.ui`/`fonts.mono` follow the
  per-screen `appearance.fontUi`/`fontMono`.
- APIs: `Appearance.forScreen(screen)`, `Appearance.screenError(screen)`,
  `Appearance.resetOption(screen, "radii.card")` and
  `Appearance.resetScreen(screen)` (`""` targets the global `tokens.json` and
  resets to built-in defaults), plus `Appearance.isGlobalOnly(path)`. Writes
  are sparse and validated.

Settings → Tokens edits these tokens with live previews: corner radii,
spacing, and typography (text sizes and weights plus the per-monitor
`appearance.fontUi`/`appearance.fontMono` font families) follow the Global /
monitor scope selector and write sparse overlays for the selected scope.
Motion duration and curve tokens are global-only, shown locked in monitor
scope, and edited in Global scope only; invalid curve text is rejected inline
and never saved. In Global scope a malformed `tokens.json` shows a load-error
note on the Tokens page; a malformed per-monitor token overlay uses the shared
monitor error banner and disables editing for that monitor. Animations →
Motion scale and Curve preset still apply on top of these raw tokens at
runtime.

The settings window is opened from the control center header or with
`qs ipc call settings toggle` (or `settings open`/`close`/`showPage <id>` over
raw IPC). Its sidebar groups pages under Appearance (Appearance, Wallpaper,
Background, Animations, Tokens), Shell (Bar, Monitors, Drawers, Sidebar,
Utilities, OSD, Notifications, Session), Features (Launcher, Dashboard, File
Manager, Apps) and System (Power, Language & Region, Services, Keybinds, CLI,
About), with cross-page search, a scrollbar, per-page reset in Global scope,
the Global/monitor scope selector with override badges and per-row reset,
Reset monitor, and the malformed-overlay error banner described above.
Appearance → Theme selects dynamic or named CLI schemes, flavours, modes,
Matugen variants and contrast; the CLI page edits the post-hooks and recorder
arguments stored in `cli.json`. The Background, Sidebar, Utilities, OSD,
Session, Apps, Power, Language & Region, Tokens and expanded
Bar/Dashboard/Launcher/Services/Notifications pages expose every live slice 1–6
setting, including focused list/map editors; Network, Bluetooth and Audio
management stay in the bar popouts, control center and `isleap` CLI (there are
no Nexus connectivity/management pages).

Unsupported or deliberately unexposed keys remain accepted in `config.json`
for compatibility but have no active controls in the settings window:
`appearance.transparency.*`, `appearance.customSeed`, `general.language`
(English only), `general.showOverFullscreen`, the backdrop blur flags
`background.desktopClock.background.blur` and `background.visualiser.blur`,
`nexus.wallpapersPerRow`, `nexus.maxNetworksShown`, `launcher.maxWallpapers`,
`services.smartScheme`, `services.sensorUnits`, `services.gpuType`, `lock.*`
(waiting for the Lock slice) and `paths.lockNoNotifsPic`. The clock shadow blur
(`background.desktopClock.shadow.blur`) is supported and is separate from the
ignored backdrop blur flags.

## Hyprland Lua setup

Quickshell needs small gaps and rounded window corners so windows sit inside
the frame cutout. Add to your Hyprland Lua config (for example in
`~/.config/hypr/modules/decoration.lua`):

```lua
hl.config({
    general = {
        gaps_out = 8,
        gaps_in = 4,
        border_size = 2,
        ["col.active_border"] = { colors = { "rgba(d0bcffff)", "rgba(efb8c8ff)" }, angle = 45 },
    },
    decoration = {
        rounding = 20,
    },
})
```

The shell reserves space with exclusive-zone layer windows on each edge (bar
thickness on the bar edge, frame thickness elsewhere), so Hyprland's own gaps
stay small. `gaps_out` should be at least a little larger than 0; the frame
thickness itself is configured in Settings → Bar (`frameThickness`, default 12)
or `appearance.frameThickness` in `config.json`.

### Keybind snippets

The shell early-loads `~/.config/hypr/modules/themes/isleap.lua` in the
existing setup for border colors. Add shell actions to your Hyprland Lua
keybinds, for example:

```lua
local isleap = os.getenv("HOME") .. "/.local/bin/isleap"

-- Drawers
hl.bind("SUPER + Space", hl.dsp.exec_cmd(isleap .. " shell drawers toggle launcher"))
hl.bind("SUPER + X",     hl.dsp.exec_cmd(isleap .. " shell drawers toggle dashboard"))
hl.bind("SUPER + N",     hl.dsp.exec_cmd(isleap .. " shell drawers toggle sidebar"))
hl.bind("SUPER + K",     hl.dsp.exec_cmd(isleap .. " shell drawers toggle controlcenter"))
hl.bind("SUPER + Escape", hl.dsp.exec_cmd(isleap .. " shell drawers toggle power"))
-- Optional utilities panel toggle:
hl.bind("SUPER + U", hl.dsp.exec_cmd(isleap .. " shell drawers toggle utilities"))

-- File manager (opens a new window every press)
hl.bind("SUPER + E",     hl.dsp.exec_cmd(isleap .. " shell files launch"))

-- Session / shell
hl.bind("SUPER + P", hl.dsp.exec_cmd(isleap .. " shell settings toggle"))
hl.bind("SUPER + L", hl.dsp.exec_cmd(isleap .. " lock"))

-- Screenshot / clipboard / recording
hl.bind("PRINT",          hl.dsp.exec_cmd(isleap .. " screenshot -r -f"))
hl.bind("SUPER + SHIFT + S", hl.dsp.exec_cmd(isleap .. " screenshot"))
hl.bind("SUPER + SHIFT + V", hl.dsp.exec_cmd(isleap .. " clipboard"))
hl.bind("SUPER + SHIFT + R", hl.dsp.exec_cmd(isleap .. " record"))

-- Media / brightness
hl.bind("XF86MonBrightnessUp",   hl.dsp.exec_cmd(isleap .. " brightness up"),   { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd(isleap .. " brightness down"), { locked = true, repeating = true })
hl.bind("XF86AudioPlay",         hl.dsp.exec_cmd(isleap .. " shell mpris playPause"), { locked = true })
hl.bind("XF86AudioNext",         hl.dsp.exec_cmd(isleap .. " shell mpris next"), { locked = true })
hl.bind("XF86AudioPrev",         hl.dsp.exec_cmd(isleap .. " shell mpris previous"), { locked = true })
```

The full path is used because Hyprland's `PATH` does not normally include
`~/.local/bin`; in fish, `isleap` is available directly once `~/.local/bin`
exists (or run `fish_add_path ~/.local/bin`).

Adjust the `hl.bind`/`hl.dsp` syntax to match your Hyprland 0.55+ Lua config.
The Keybinds page in settings shows and edits the generated
`~/.config/isleap-shell/keybinds.lua` file. You can rebind the shell actions or
add your own key chord and command pairs in the Custom keybinds card (written as
`hl.bind(key, hl.dsp.exec_cmd(command))`). Include the generated file from your
config if you want the shell's action keybinds:

```lua
require("modules/themes/isleap") -- border colors generated by Matugen
dofile(os.getenv("HOME") .. "/.config/isleap-shell/keybinds.lua")
```

The shell never edits your main Hyprland config.

## Features

- **Frame + bar** on any edge, switchable live, with deep customization in
  Settings → Bar. Modules: optional logo (configured image or distro mark),
  launcher, workspaces, active window, spacer, system tray, optional resource
  rings, status capsule, clock and power, reorderable and toggleable.
  Behaviour: persistent or auto-hide (reveal on hover or drag past a
  configurable threshold; the bar stays revealed while its popout is open).
  Workspaces: shapes (random Material shape when active, square when occupied,
  circle when empty), dots, text or icon-rule indicators, custom labels with
  capitalisation, active indicator and trail, occupied background, show
  unoccupied slots, per-monitor filtering, ignored window tags, gap markers,
  monochrome Material window icons (with custom icon rules) and a
  special-workspace view (click the active workspace to toggle it). Active
  window: optional title, show-on-hover, compact and inverted layouts, plus
  the floating active-window popout. Tray: background, recolour, compact
  expand-on-hover, hidden icons and icon substitutions. Clock: format, date,
  seconds, icon and pill background. Status capsule: reorderable icons (lock
  keys, keyboard layout, network, Bluetooth, speakers, microphone, battery),
  each opening its own popout. Scroll actions: workspaces, volume (first half
  of the bar) and brightness (second half).
- **Bar popouts**: Caelestia-style popouts that grow out of the bar edge on
  any edge (surface-colored extension joined to the frame with concave flares
  and an inset container card), one at a time: active window with live preview
  and a detached window-info view (details, move to workspace, float/tile,
  pin, kill), audio output/input devices and volume, network wireless/ethernet
  list with rescan and a focused Wi-Fi password dialog, Bluetooth devices,
  battery status and power profiles, keyboard layout switching, lock-status
  details and tray menus. Popouts open only by clicking (clicking the same bar
  item or tray menu again closes it; tray menus open with right-click or on
  only-menu items; hover never opens a popout). Esc or clicking outside closes
  it (password Esc returns to the network list). Toggle the feature areas with
  `bar.popouts.statusIcons`, `bar.popouts.activeWindow` and
  `bar.popouts.tray`; "Open settings" opens the Settings Services page.
- **Launcher** (bottom; bar button, `isleap shell drawers toggle launcher` or
  `qs ipc call drawers open launcher`): frame-attached drawer with 64 px rows,
  filter chips (All, Apps, Actions, Clipboard, Wallpapers), search pill and
  mode fade/scale transitions.
  - **Query grammar**: `>` actions (`>calc <expr>`, `>wallpaper <query>`,
    `>scheme <query>`, `>variant <query>`); `@i`/`@c`/`@d`/`@e`/`@w`/`@g`/`@k`
    app-field filters plus `@t` for terminal-only apps; legacy `=` calculator,
    `:` emoji and `:w` / `wall` wallpapers. Clicking a chip clears any active
    prefix first, while plain text carries over between chips.
  - **Apps**: `launcher.hiddenApps` and `launcher.favouriteApps` regex lists
    (`^...$` is used verbatim, anything else is escaped and anchored), launch
    frequency ordering from `~/.local/state/isleap-shell/launcher.json`,
    favourite star, per-category `launcher.useFuzzy.*` toggles, and
    `runInTerminal` apps launched through `general.apps.terminal` in the
    entry's working directory.
  - **Actions**: `launcher.actions` empty uses built-in defaults (Calculator,
    Scheme, Wallpaper, Variant, Random, Light, Dark, Shutdown, Reboot, Logout,
    Lock, Sleep, Settings, Control Center, Files, Reload Hyprland); a non-empty
    list replaces them with `{ name, icon, description, command, enabled,
    dangerous }` entries. Dangerous actions (shutdown/reboot/logout) are hidden
    unless `launcher.enableDangerousActions` is on. Commands are the source of
    truth: the settings editor's Autocomplete and Set mode dropdowns read and
    write `["autocomplete", "calc|scheme|variant|wallpaper"]` and
    `["setMode", "light|dark"]` command tokens, alongside session commands
    (`poweroff`, `reboot`, `logout`, `suspendThenHibernate`) through
    `SessionManager`, with detached execution as fallback.
  - **Calculator**: `qalc` async with 150 ms debounce and stale-result
    discard, falling back to the built-in recursive parser when `qalc` is
    missing. Enter/click copies the raw result; the hover-expanding "Open in
    calculator" pill launches interactive `qalc` in `general.apps.terminal`.
  - **Schemes/variants**: `>scheme` lists `isleap scheme list` entries with a
    surface/primary swatch and check on the active one; `>variant` lists the
    nine Material 3 variants. Applying runs `isleap scheme set -n <name> -f
    <flavour>` or `-v <variant>`.
  - **Clipboard**: the Clipboard chip loads `cliphist list`, filters previews,
    copies with `cliphist decode | wl-copy`, and deletes a row without closing.
    Without `cliphist`/`wl-copy` it shows "Clipboard history unavailable".
  - **Wallpapers**: `>wallpaper <query>`, `:w`, `wall` and the Wallpapers chip
    all open the same expanded drawer (1040 px) with the scrollable thumbnail
    grid (configurable columns/rows/aspect, default 4×2), 2D arrow navigation,
    Enter to apply, Random card and cached 4-color Matugen preview strip.
    Opening with an empty query selects the current wallpaper; `>wallpaper`
    requires the trailing space; filtering follows `launcher.useFuzzy.wallpapers`.
  - **Keys/opening**: Up/Down, Enter, Esc and Tab/Shift+Tab (chips by default).
    `launcher.vimKeybinds` maps Ctrl+J/N down, Ctrl+K/P up and Tab/Shift+Tab
    to result movement. `launcher.enabled` gates bar and IPC opening;
    `launcher.showOnHover` opens from the bottom frame edge after
    `drawers.hoverDelayMs` when the bar is not on the bottom. With hover off,
    dragging up/down on that bottom strip opens/closes the launcher using
    `launcher.dragThreshold`. Both the hover and drag sensors are disabled when
    the bar itself is on the bottom edge. All options remain under `launcher.*`
    in `config.json`.
- **Dashboard** (top edge; click the bar clock, or run
  `qs ipc call drawers toggle dashboard`): `dashboard.enabled` gates every
  entry point. With the bar not on top, hovering the top frame strip opens
  the dashboard after `drawers.hoverDelayMs` when both `dashboard.openOnHover`
  and `dashboard.showOnHover` are true; hover-opened dashboards auto-close
  when the pointer leaves, while explicit bar-clock/IPC opens stay pinned until
  outside click or Escape. Dragging down on the top strip opens it, and
  dragging up on the open dashboard closes it, both using
  `dashboard.dragThreshold`. The drawer is a swipeable, four-tab
  Material 3 dashboard (fresh QML and shared components; shape outlines derived
  from the Apache-2.0 qt6-m3shapes geometry); width and height follow the
  active tab and animate when switching:
  - **Dashboard** — Gem OS logo card with pill avatar, thought-bubble
    `Hyprland...` chip and ClamShell uptime badge; 275px weather card; 110px
    folding clock (optional seconds / 12h AM/PM); month calendar with
    Sun-shaped primary today highlight, animated month changes and
    middle-click reset to today; CPU / RAM / storage rings (6px
    secondaryContainer tracks, end dots, primary / tertiary / secondary fills,
    configurable); 200px media mini card with rotating Cookie12 cover, wavy
    half-circle progress arc, tonal/filled transport buttons and an optional
    `paths.mediaGif` below the controls.
  - **Media** (1000×320) — 14 drifting background shapes while playing, 300px
    cover visualiser (rotating Cookie9 cover, radial bars driven by real
    `cava` values with a procedural fallback when cava is unavailable), Now
    Playing column (22pt title, wavy pill seek slider with 36px handle, 48px
    shuffle/prev/play/next/loop controls; position ticks follow
    `dashboard.mediaUpdateInterval`), a pure-QML BPM estimate from Cava energy
    used for media GIF speed, and a 300px Lyrics column (fade-masked synced
    lyrics from LRCLIB, click to seek, loading / no-lyrics states, info panel
    and a tonal SplitButton showing the active MPRIS player; click it to cycle
    players).
  - **Performance** — 400px CPU/GPU hero cards (4px usage ring, usage
    percentage inside a cookie/sunny/soft-burst shape, thermometer + 8px
    temperature bar), 48px-radius storage card with 270° ring and disk
    SplitButton, 390×220 network card with borderless secondary/tertiary
    sparkline and binary KiB/MiB speeds, 12px-radius memory ring card, and a
    two-tone battery tank column on laptops.
  - **Weather** (840px) — Open-Meteo header with 28pt city and
    sunrise/sunset stats, 56px-radius hero card (108pt icon, 56pt
    temperature), three 60px detail cards (humidity, feels like, wind) and
    seven 16px-radius forecast cards with min / max (city geocoded once and
    stored as lat/lon; metric/imperial; cached offline).
  Tabs and Performance widgets can be toggled in Settings → Dashboard; switch
  tabs with `qs ipc call dashboard tab <dashboard|media|performance|weather>`
  or `qs ipc call dashboard current`. Resource, storage, network and uptime
  polling only runs while the dashboard is open (or the compact bar module is
  enabled for CPU/RAM). No bundled GIF assets ship with the shell; leave
  `paths.mediaGif` / `paths.sessionGif` empty to hide the optional slots, or
  point them at a file (`~/…` or absolute path). Media GIF speed uses
  `Audio.beatTracker.bpm / general.mediaGifSpeedAdjustment`; the pure-QML BPM
  estimate is approximate (not a C++ aubio beat tracker).
- **Native file picker** (`components/FilePicker.qml` + `components/filepicker/`):
  click the avatar on the dashboard user card (or in the control center, or
  Settings → Appearance → Choose icon) to open an in-shell Quickshell
  overlay — 230px places sidebar, breadcrumb header, thumbnail grid
  with keyboard/double-click navigation, filter/Select/Cancel footer and a
  selected-file pill. It is a layer-shell `PanelWindow` (no external dialog
  window or `QtQuick.Dialogs`), so no Hyprland window rule is needed. The same
  picker is used for choosing wallpapers and wallpaper folders.
- **File manager** (`SUPER + E`, `isleap shell files launch` or
  `qs ipc call files launch`): native Quickshell windows — every launch opens
  another independent window. Places sidebar (XDG folders, Trash, mounted
  volumes), clickable breadcrumb with inline path editing (click the current
  folder name, the edit button or press Ctrl+L to type/paste a path or copy
  it with Ctrl+C; right-click any segment copies the current path), recursive
  search, list view with sortable
  Name / Size / Modified columns and grid view with async image thumbnails,
  hidden-files toggle, details panel (image quick-look, text/code preview,
  type, size, modified, permissions, MIME type, link target) and a status bar
  with item and selection counts, selected size and free disk space.
  Selection: click, Ctrl/Shift-click, Ctrl+A, Ctrl+I invert, Space and
  rubber-band drag-selection from anywhere in the list or grid (hold Ctrl to
  add to the existing selection); the cursor highlight follows the selection
  and the view auto-scrolls near the edges. Scrollbars accept clicks, thumb
  drags and wheel scrolling. Keyboard: arrows / Home / End / PageUp /
  PageDown, Enter or double-click to open, Backspace up, Alt+Left/Right
  history, F2 rename, Ctrl+Shift+N new folder, Ctrl+L edit path inline,
  Ctrl+F or type-to-search, F5 refresh, Ctrl+H hidden files, Delete move to Trash
  (permanent inside Trash), Shift+Delete permanent delete, Ctrl+C/X/V
  copy/cut/paste, Ctrl+N new window, Ctrl+W / Esc close. Right-click items or
  empty space for the context menu: open, open in new window / terminal /
  containing folder, cut, copy, paste, paste or move into folder, rename, copy
  path, move to Trash, delete permanently, restore from Trash, extract
  archives, properties, new file / folder, select all / invert, sort, hidden
  files, refresh and empty Trash. The copy/cut clipboard is shared across all
  open windows. Backed by `quickshell/scripts/fm-helper.py` (Python standard
  library only; trashing uses `gio trash` with `trash-put` from optional
  `trash-cli` as fallback). Settings → File Manager configures start folder,
  default view, preview panel, hidden files and sort order
  (`fileManager` in `config.json`).
- **Control center** (right, full height): Wi-Fi, Bluetooth, dark mode, night
  light, DND, game mode, caffeine (keep awake), volume/brightness sliders,
  MPRIS media card and notifications (markdown bodies and non-default action
  pills, sharing the persistent history with the notification sidebar and
  toasts).
- **Notification sidebar** (right edge, full height; `SUPER + N`,
  `isleap shell drawers toggle sidebar` or `qs ipc call drawers toggle
  sidebar`): grouped notification dock with per-app cards (latest avatar,
  app name, age and count pill), collapsed preview rows limited by
  `notifications.groupPreviewNum`, right-click or vertical drag to expand with
  state persisted across restarts, middle-click or horizontal swipe to clear a
  group in batches, and a floating clear-all sweep button. Expanded rows wrap
  bodies (markdown links open externally and close the sidebar), show ages and
  provide close, app-action and copy-body pills; restored entries hide inert
  app actions. An optional `paths.noNotifsPic` image fills the empty state.
  History persists in `~/.local/state/isleap-shell/notifs.json` (up to 200
  entries) and survives restarts. `sidebar.enabled` gates opening; with the bar
  not on the right, `sidebar.showOnHover` opens from the right frame edge after
  `drawers.hoverDelayMs` when the pointer is within
  `sidebar.minHoverThreshold` of the top of the cutout, and hover-opened
  panels auto-close when the pointer leaves (explicit opens stay pinned until
  Esc, outside click or another drawer). With hover off, dragging left/right
  on the edge strip opens/closes using `sidebar.dragThreshold`.
- **Utilities panel and status toasts** (bottom-right frame corner;
  `isleap shell drawers toggle utilities` or `qs ipc call drawers toggle
  utilities`): three independently toggleable cards from
  `utilities.cards.{keepAwake,recorder,quickToggles}` — Keep awake wired to
  the Wayland idle inhibitor with a live "Active since" chip; Screen recorder
  with fullscreen/region ± sound modes, live elapsed timer, pause/play/stop,
  and an inline recordings list (`~/Videos/Recordings/recording_*.mp4`,
  play/folder/delete with confirmation); and Quick toggles in configured order
  from `utilities.quickToggles` (Wi-Fi, Bluetooth, microphone, settings, game
  mode, wallpaper playback, DND, VPN, each reflecting its live service).
  `utilities.enabled` gates the panel; `utilities.showOnHover` opens it from
  the bottom-right corner strip after `drawers.hoverDelayMs` when the bar is
  not on the bottom, with hover-origin auto-close. Shell **status toasts**
  (config load, battery, charging, audio device, game mode, DND, lock keys,
  keyboard layout/limit, VPN, now playing) stack above the bottom-right corner,
  honour `utilities.maxToasts` and `utilities.toasts.fullscreen`
  (`off` / `important` / `all`), lift above the utilities drawer and
  bottom-right notification toasts, and lock their timer while hovered.
- **Background overlay** (per-screen transparent, fully click-through bottom
  layer window): optional **desktop clock** (`background.desktopClock.*`) with
  `enabled`, `scale`, nine `position` anchors (`top|middle|bottom` ×
  `left|center|right`), `invertColors`, optional plate background
  (`background.enabled`, `background.opacity`) and soft text shadow
  (`shadow.enabled`, `shadow.opacity`, `shadow.blur`); and an audio
  **visualiser** (`background.visualiser.*`) drawing mirrored rounded gradient
  bars along the bottom of the cutout from shared `cava` values with
  `enabled`, `autoHide` (hidden over fullscreen/active windows), `rounding`,
  `spacing` and `centerGap`. `background.enabled` is the master gate.
  In-shell wallpaper rendering (`WallpaperWindow`) sits on the background
  layer per screen when `background.enabled` and `background.wallpaperEnabled`
  are true: static images, looping videos and GIFs render in-shell with a
  pure-QML double-buffered transition engine (`WallpaperCanvas`). Named
  transitions are `crossfade` (default), `fade`, `zoom`, and
  `wipe-left`/`wipe-right`/`wipe-up`/`wipe-down`; Caelestia-style aliases map
  where sensible and unknown names fall back to `crossfade`.
  `background.wallpaperTransition` selects the transition; timing uses the
  global `Appearance.anim.large` duration and emphasized curve and swaps
  instantly when `animScale` is 0. There is no shader (`ShaderEffect`)
  transition suite. `Wallpaper.qml` coordinates `awww-daemon` so it never
  covers an in-shell output: all-in-shell and video/GIF wallpapers stop or do
  not start awww, while still-image fallback screens are applied only with
  `awww img --outputs <fallback screens> <path>` (the legacy `WallpaperVideo`
  window handles animated fallback screens). The CLI keeps its existing
  non-shell awww behavior. Settings → Wallpaper exposes global “In-shell
  wallpaper” and “Transition” controls; Settings → Background exposes the same
  two controls scoped per monitor. The `blur` flags
  (`desktopClock.background.blur`, `visualiser.blur`) remain accepted but
  ignored; the clock plate uses `background.opacity`
  only.
- **Notifications, OSD and power menu**:
  - Notification toasts keep the four-corner `notifications.position` frame
    attachment and honour `doNotDisturb`, `fullscreen` (`on`/`off`),
    `timeoutMs`, `fullscreenExpireTimeout`, `expire`, `actionOnClick`,
    `clearThreshold` (width fraction 0.05–1), `expandThreshold` (pixels 1–200)
    and `openExpanded`. The server advertises markup, hyperlinks and images;
    cards render markdown, activate links externally and filter the implicit
    default action. Hover pauses auto-dismiss; swipe dismisses; middle click
    closes.
  - The OSD is the frame-attached drawer on the edge opposite the bar, now a
    stacked volume / microphone / brightness slider panel honouring
    `osd.enabled`, `hideDelay`, `enableMicrophone`, `enableBrightness` and
    `showOnHover`. Sliders support click/drag and wheel; hovering the centered
    OSD band shows it and keeps it open, and on a shared edge (bar top/bottom)
    that band takes precedence over dashboard/launcher hover. Opening any
    drawer dismisses/suppresses the OSD.
  - The power menu stays isleap's bottom five-card frame drawer: fixed Lock
    (`SessionManager.lock()`) plus Caelestia's configurable Hibernate, Log
    out, Reboot and Shut down cards from `session.icons.*` /
    `session.commands.*`, executed through `SessionManager.exec()` with
    detached-argv fallback. Destructive cards keep second-click confirmation;
    arrows/Tab and Enter/Space work, `session.vimKeybinds` adds Ctrl+J/N/K/P,
    dragging down closes with `session.dragThreshold`, and an optional
    `paths.sessionGif` tile plays at `general.sessionGifSpeed`.
    `session.enabled` gates bar/IPC opening.
- **Focused status popups** and **settings window**.

## CLI

`install.sh` links `scripts/isleap` (Python, `scripts/isleap_lib/`) to
`~/.local/bin/isleap`. Its command grammar follows Caelestia's CLI, with the
isleap-specific shell features as `isleap shell …` extensions:

```bash
# Shell lifecycle and raw IPC (same options as Caelestia's `shell`)
isleap shell                    # start in foreground (--daemon / -d detaches)
isleap shell -r                 # kill and restart ( -k kills, -s shows IPC, -l logs )
isleap shell drawers toggle launcher   # list | toggle | open | close | isOpen
isleap shell notifs clear              # count | list | clear | dnd [on|off|toggle]
isleap shell mpris playPause           # play pause playPause stop next previous list
isleap shell mpris getActive trackTitle   # trackArtist trackAlbum position length identity
isleap shell wallpaper set ~/Pictures/Wallpapers/17.png   # list | get | set
isleap shell dashboard tab weather     # dashboard | media | performance | weather
isleap shell settings page dashboard   # toggle | open | close | page <id>
isleap shell files launch              # open <path> | toggle | close | count
isleap shell status [--json]

# Special workspaces (configured in ~/.config/isleap-shell/cli.json `toggles`)
isleap toggle communication            # also music, sysmon, todo, specialws

# Scheme (named presets, flavours, modes, variants; dynamic uses wallpaper + Matugen)
isleap scheme list -n                  # -n names, -f flavours, -m modes, -v variants
isleap scheme get                      # -n / -f / -m / -v print one property
isleap scheme set -n catppuccin -f mocha -m dark
isleap scheme set -r                   # random scheme; --notify reports errors via notify-send
isleap scheme set -v vibrant

# Wallpaper (Caelestia flags; images, GIFs and videos)
isleap wallpaper                       # print current wallpaper
isleap wallpaper --file ~/Pictures/Wallpapers/17.png
isleap wallpaper --file ~/Videos/loop.mp4   # video/GIF rendered in-shell with transitions
isleap wallpaper --random              # [DIR] [-n|--no-filter] [-t threshold] [-N|--no-smart]
isleap wallpaper --print ~/Pictures/Wallpapers/17.png   # scheme JSON for an image/video

# Desktop tools
isleap screenshot                      # focused monitor; -r [GEOM] region, -f freeze (shell picker)
isleap record                          # toggle gpu-screen-recorder; -r region -s sound -p pause -c clipboard
isleap clipboard                       # cliphist + fuzzel; -d delete
isleap emoji                           # print glyph data; -p picker, -f fetch from emojibase/nerd-fonts
isleap resizer pip                     # or --daemon, active/pattern one-shot resize rules

# isleap extras
isleap lock
isleap brightness up 5
isleap install                         # re-run install.sh
isleap update                          # git pull --ff-only + install.sh
```

The CLI owns the colour scheme: `scheme.json`/`colors.json` and the app themes
are rendered by `scripts/isleap_lib/theme.py` from `matugen/templates/*`,
Caelestia's extra app templates in `scripts/isleap_lib/caelestia_templates/`
and optional user templates. The extra targets (terminal escape sequences,
Discord clients, Spicetify, Pandora, fuzzel, btop/nvtop/htop, GTK/Qt + icon
themes, Warp, Chromium policies, Zed, Cava, Papirus folder colour sync) are
controlled by `theme.enable*`, `theme.iconTheme*` and `theme.postHook` in
`~/.config/isleap-shell/cli.json` (all enabled by default like Caelestia).
Smart wallpaper mode uses Caelestia's colourfulness metric (neutral/content/
tonalspot and L* > 60 for light). Static, video and GIF wallpapers are rendered
in-shell per screen by `WallpaperWindow` with pure-QML transitions when
`background.enabled` and `background.wallpaperEnabled` are on;
`background.wallpaperTransition` selects
the transition (`crossfade`, `fade`, `zoom`, `wipe-left`, `wipe-right`,
`wipe-up`, `wipe-down`, with aliases and unknown values falling back to
`crossfade`). ffmpeg extracts the first frame for thumbnails, smart mode and
palette generation. When in-shell rendering is disabled, static images fall
back to `awww-daemon` scoped by `--outputs` to fallback screens and video/GIF
fall back to the legacy `WallpaperVideo` window. `Wallpaper.qml` triggers
`isleap scheme apply` whenever wallpaper/mode/scheme/contrast/theming settings
change. The shell reloads `config.json` and the engine/awww coordinator update
live. IPC commands report
a clear error when no shell instance is running. Run `isleap --help` (or
`isleap shell --help`) for everything; fish tab completion is installed by
`install.sh` into `~/.config/fish/completions/isleap.fish`. The same actions
can still be called over raw IPC:

```bash
qs ipc call drawers list
qs ipc call drawers toggle launcher
qs ipc call drawers toggle dashboard
qs ipc call dashboard tab weather
qs ipc call drawers toggle controlcenter
qs ipc call drawers toggle power
qs ipc call drawers toggle sidebar
qs ipc call drawers toggle utilities
qs ipc call popouts list
qs ipc call popouts open network
qs ipc call popouts toggle audio
qs ipc call popouts current
qs ipc call popouts close
qs ipc call files launch
qs ipc call files launchPath ~/Pictures
qs ipc call files count
qs ipc call files toggle
qs ipc call files close
qs ipc call settings showPage dashboard
qs ipc call settings showPage files
qs ipc call settings toggle
```

The `drawers` target tracks the frame drawers only (`launcher`, `dashboard`,
`controlcenter`, `power`, `sidebar`, `utilities`); the floating bar popouts use
the `popouts` target (`open|toggle|close|current|list`, plus `detach winfo` for
the window-info view).

The file manager helper `quickshell/scripts/fm-helper.py` implements listing,
recursive search, copy/move with automatic conflict renaming, Trash
(trash/restore/empty), permanent delete, mkdir/new file, archive extraction
(zip/tar via Python's standard library) and text preview reads. Files trashed
from your home filesystem land in `~/.local/share/Trash` and can be restored
from the Trash view; moving files to Trash on other mounts needs `trash-put`
(`trash-cli`) because `gio trash` refuses system-internal mounts.

## Adding a bar module

1. Create `quickshell/modules/frame/bar/MyModule.qml` with an `implicitWidth`/
   `implicitHeight` (and a `vertical` property if it should adapt to bar edge).
2. Register the name in `known` inside `enabledModules` in
   `quickshell/modules/frame/Bar.qml`, add a `Component { id: myModuleComp;
   MyModule { vertical: root.vertical } }`, and a `case "myModule":` in the
   `Loader` source switch.
3. Add its settings row in `SettingsDefaults.js` and `SettingsSearch.js`; if it
   should be toggleable, add it to `knownModules` and `moduleMeta` in
   `quickshell/modules/settings/pages/bar/BarModulesCard.qml`. Page metadata
   lives in `SettingsPages.js` and the page loader in `SettingsPageLoader.qml`.
4. Add it to `bar.modules` in `config.json` or Settings → Bar.

## Theming pipeline

1. `services/Wallpaper.qml` selects the wallpaper, owns folder/scheme IPC and
   delegates awww fallback coordination to `WallpaperAwww.qml` (`awww img
   --outputs ...` only for fallback screens, stopping `awww-daemon` when no
   fallback is needed); whenever the wallpaper or appearance settings change
   it runs `isleap scheme apply`. `modules/background/WallpaperWindow.qml`
   renders static/video/GIF wallpapers in-shell with pure-QML transitions.
2. `scripts/isleap_lib/scheme.py` loads the current scheme (`scheme.json` or
   `config.json`), reading the named preset tables in
   `scripts/isleap_lib/scheme_data/` or generating the dynamic scheme by
   running `matugen image --dry-run --json` and mapping its roles.
3. `scripts/isleap_lib/theme.py` renders `matugen/templates/*` with the
   `theming.apply.*` flags (colors.json, Kitty, Starship, btop, GTK/Qt + KDE,
   Hyprland border Lua) plus user templates from `~/.config/isleap-shell/templates/`
   and runs the app reload hooks. `scripts/isleap_lib/caelestia_theme.py`
   additionally applies the Caelestia target set listed above from
   `cli.json` `theme.*` flags. `Colors.qml` watches
   `~/.local/state/isleap-shell/colors.json` and crossfades every role.

`scripts/matugen-run.sh` is kept as a legacy manual wrapper; the CLI no
longer calls it. Matugen is now only the dynamic colour extractor.

Include snippets for existing app configs:

- Kitty: `include ./themes/isleap.conf`
- btop: `color_theme = "isleap"`
- GTK 3/4: `@import "isleap.css";`
- Hyprland: `require("modules/themes/isleap")`
- Starship: spliced by `scripts/starship-splice.sh`
- Dolphin/KDE: merged by `scripts/apply-kde-colors.sh`

## Troubleshooting

- **Shell does not start**: run `qs -p ~/.config/quickshell --no-color` (or
  `qs -c isleap` if your config is installed as
  `~/.config/quickshell/isleap/`) and read the first QML warning/error.
- **Desktop not clickable**: drawers update the frame's input mask; if a mask
  gets stuck, toggle any drawer closed with `qs ipc call drawers close`.
- **No colors**: run `isleap scheme apply` (or Settings → Appearance →
  Regenerate) and check `~/.local/state/isleap-shell/colors.json`. The shell
  falls back to the palette in `config/Appearance.qml` if the file is missing.
- **GPU card missing**: install `nvidia-utils` so `nvidia-smi` is on `PATH`;
  the Performance GPU card hides automatically when `nvidia-smi` fails or no
  NVIDIA GPU exists.
- **Weather says offline / empty**: check Settings → Dashboard for a city or
  coordinates and network access to `api.open-meteo.com`. The last successful
  forecast (schema 2, 7-day with humidity/wind/sunrise/sunset) is cached in
  `~/.local/state/isleap-shell/weather-cache.json` and the last response is
  kept when refreshing fails. Older cache files are ignored and refetched.
- **No lyrics on the Media tab**: lyrics come from `lrclib.net` (a network
  request is made when the Media tab opens); instrumental tracks show
  “Instrumental track”, missing matches show “No lyrics found”. Cache is
  in-memory per track for the session.
- **Wallpaper picker empty**: choose the folder in Settings → Launcher →
  Wallpaper picker (default `~/Pictures/walls`; this machine is set to
  `~/Pictures/Wallpapers`). Thumbnails are decoded asynchronously at 480×300.
- **Opening the dashboard**: press `SUPER + X` (default in Settings →
  Keybinds and `isleap shell drawers toggle dashboard`), click the clock on the
  bar, or run `qs ipc call drawers toggle dashboard`. Hovering the top frame
  edge also works when the bar is not on the top edge.
- **Quickshell Qt version warning**: rebuild the `quickshell` package after
  Qt updates (`yay -S quickshell`).
