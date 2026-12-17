# isleap-shell

A Material You desktop shell for Arch Linux + Hyprland, written in QML for
[Quickshell](https://quickshell.org). The screen is framed by a surface-colored
border; the bar lives in that frame, and drawers grow out of it with concave
flares instead of floating as separate windows.

Matugen generates the Material 3 palette from the current wallpaper (set with
awww) and recolors the shell and, optionally, Kitty, Starship, btop, GTK/Qt,
KDE color schemes and Hyprland borders live.

## Requirements

Install with pacman/yay (names can vary; verify with `yay -Ss`):

- Shell: `quickshell`, `qt6-multimedia`, `qt6-multimedia-ffmpeg`, `matugen`,
  `awww`, `jq`, `python`
- Desktop integration: `hyprland`, `hyprlock`, `hyprsunset`, `brightnessctl`,
  `playerctl`, `cliphist`, `wl-clipboard`, `libnotify`
- Fonts: `ttf-rubik-vf`, `ttf-jetbrains-mono-nerd`, `ttf-material-symbols-variable`
- Optional: `ddcutil` (external monitor brightness), `kitty` (monitor editor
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
- `~/.local/state/isleap-shell/colors.json` — Matugen palette consumed by
  `quickshell/services/Colors.qml`.
- `~/.local/state/isleap-shell/weather-cache.json` — last Open-Meteo response
  used when offline.

The settings window is opened from the control center header or with
`qs ipc call settings toggle`. It covers Appearance, Bar, Monitors, Drawers,
Dashboard, Launcher, File Manager, Notifications, Wallpaper, Animations,
Keybinds, Services and About, with cross-page search and per-page reset.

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
hl.bind("SUPER + Space", hl.dsp.exec_cmd(isleap .. " toggle launcher"))
hl.bind("SUPER + X",     hl.dsp.exec_cmd(isleap .. " toggle dashboard"))
hl.bind("SUPER + N",     hl.dsp.exec_cmd(isleap .. " toggle controlcenter"))
hl.bind("SUPER + K",     hl.dsp.exec_cmd(isleap .. " toggle controlcenter"))
hl.bind("SUPER + Escape", hl.dsp.exec_cmd(isleap .. " toggle power"))

-- File manager (opens a new window every press)
hl.bind("SUPER + E",     hl.dsp.exec_cmd(isleap .. " files launch"))

-- Session / shell
hl.bind("SUPER + P", hl.dsp.exec_cmd(isleap .. " settings toggle"))
hl.bind("SUPER + L", hl.dsp.exec_cmd(isleap .. " lock"))

-- Media / brightness
hl.bind("XF86MonBrightnessUp",   hl.dsp.exec_cmd(isleap .. " brightness up"),   { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd(isleap .. " brightness down"), { locked = true, repeating = true })
hl.bind("XF86AudioPlay",         hl.dsp.exec_cmd(isleap .. " media play-pause"), { locked = true })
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
  Settings → Bar. Modules: launcher, workspaces, active
  window, spacer, system tray, optional resource rings, status capsule, clock
  and power, reorderable and toggleable. Behaviour: persistent or auto-hide
  (reveal on hover or drag past a configurable threshold). Workspaces: pills,
  shapes (random Material shape when active, square when occupied, circle when
  empty), dots or numbers, active indicator and trail, occupied background,
  show unoccupied slots, per-monitor filtering and monochrome Material
  category icons for open windows.
  Active window: optional title, show-on-hover, compact and inverted layouts.
  Tray: background, recolour and compact expand-on-hover mode. Clock: format,
  date, seconds, icon and pill background. Status capsule: reorderable icons
  (lock keys, keyboard layout, network, Bluetooth, speakers, microphone,
  battery). Scroll actions: workspaces, volume (first half of the bar) and
  brightness (second half).
- **Launcher** (bottom): apps, `>` actions, `=` calculator, `:` emoji,
  clipboard chip and a wallpaper picker. The Wallpapers chip or `:w` / `wall`
  prefix expands the drawer from 720 to 1040 px and shows a scrollable 4×2
  thumbnail grid (configurable columns/rows/aspect) with 2D arrow navigation,
  Enter to apply, Random card and a cached 4-color Matugen preview strip.
- **Dashboard** (top edge; click the bar clock, hover the top frame edge when
  the bar is not on top, or run `qs ipc call drawers toggle dashboard`):
  a swipeable, four-tab Material 3 dashboard drawer (fresh QML and shared
  components; shape outlines derived from the Apache-2.0 qt6-m3shapes
  geometry). The drawer width and
  height follow the active tab and animate when switching:
  - **Dashboard** — Gem OS logo card with pill avatar, thought-bubble
    `Hyprland...` chip and ClamShell uptime badge; 275px weather card; 110px
    folding clock (optional seconds / 12h AM/PM); month calendar with
    Sun-shaped primary today highlight and animated month changes; CPU / RAM /
    storage rings (6px secondaryContainer tracks, end dots, primary /
    tertiary / secondary fills, configurable); 200px media mini card with
    rotating Cookie12 cover, wavy half-circle progress arc and tonal/filled
    transport buttons.
  - **Media** (1000×320) — 14 drifting background shapes while playing, 300px
    cover visualiser (rotating Cookie9 cover, 60 radial 4px bars; decorative
    and not audio-reactive), Now Playing column (22pt title, wavy pill seek
    slider with 36px handle, 48px shuffle/prev/play/next/loop controls) and a
    300px Lyrics column (fade-masked synced lyrics from LRCLIB, click to seek,
    loading / no-lyrics states, info panel and a tonal SplitButton showing the
    active MPRIS player; click it to cycle players).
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
  enabled for CPU/RAM). No bundled bongocat GIF asset ships with the shell;
  the media mini card leaves that area empty.
- **Native file picker** (`components/FilePicker.qml` + `components/filepicker/`):
  click the avatar on the dashboard user card (or in the control center, or
  Settings → Appearance → Choose icon) to open an in-shell Quickshell
  overlay — 230px places sidebar, breadcrumb header, thumbnail grid
  with keyboard/double-click navigation, filter/Select/Cancel footer and a
  selected-file pill. It is a layer-shell `PanelWindow` (no external dialog
  window or `QtQuick.Dialogs`), so no Hyprland window rule is needed. The same
  picker is used for choosing wallpapers and wallpaper folders.
- **File manager** (`SUPER + E`, `isleap files launch` or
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
  light, DND, game mode, volume/brightness sliders, MPRIS media card and
  notifications.
- **Toasts + OSD**, **power menu**, **focused status popups** and **settings
  window**.

## CLI

`install.sh` links `scripts/isleap` to `~/.local/bin/isleap`. It wraps the
shell's IPC handlers plus `config.json`, `awww` and `scripts/matugen-run.sh`:

```bash
isleap toggle launcher              # launcher | dashboard | controlcenter | power | audio | network | bluetooth | battery
isleap open dashboard
isleap close
isleap drawers                      # list drawer names
isleap dashboard tab weather        # dashboard | media | performance | weather
isleap settings page dashboard      # opens the settings window on that page
isleap notifs dnd on                # on | off | toggle (no argument prints status)
isleap notifs clear
isleap wallpaper set ~/Pictures/Wallpapers/17.png
isleap wallpaper random
isleap theme dark                   # dark | light
isleap theme scheme vibrant         # tonal-spot, vibrant, expressive, fidelity, content, neutral, monochrome, rainbow, fruit-salad, smart
isleap theme contrast 0.2           # -1 .. 1
isleap brightness up 5
isleap media play-pause             # play-pause | next | prev | stop
isleap files launch                 # open a new file manager window
isleap files open ~/Documents       # open a new window at a folder (or select a file)
isleap files count                  # number of open file manager windows
isleap lock
isleap status                       # shell/IPC state, config paths, current appearance
```

Theme and wallpaper changes are written atomically to
`~/.config/isleap-shell/config.json`; the running shell reloads the file and
re-applies awww/Matugen live. If the shell is stopped, `wallpaper` and `theme`
regenerate the palette directly with `matugen-run.sh` and `awww`. IPC commands
report a clear error when no shell instance is running. Run `isleap --help`
for the full list; fish tab completion is installed by `install.sh` into
`~/.config/fish/completions/isleap.fish`. The same actions can still be called
over raw IPC:

```bash
qs ipc call drawers list
qs ipc call drawers toggle launcher
qs ipc call drawers toggle dashboard
qs ipc call dashboard tab weather
qs ipc call drawers toggle controlcenter
qs ipc call drawers toggle power
qs ipc call files launch
qs ipc call files launchPath ~/Pictures
qs ipc call files count
qs ipc call files toggle
qs ipc call files close
qs ipc call settings showPage dashboard
qs ipc call settings showPage files
qs ipc call settings toggle
```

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
3. Add its settings row in `SettingsDefaults.js`, `SettingsSearch.js` and if it
   should be toggleable in `pages/BarPage.qml` add it to `knownModules` and
   `moduleMeta`.
4. Add it to `bar.modules` in `config.json` or the Bar settings page.

## Theming pipeline

1. `services/Wallpaper.qml` sets the wallpaper with `awww img` (starting
   `awww-daemon` if needed).
2. `scripts/matugen-run.sh` rewrites `matugen/config.toml` with the
   `enabled` flags from `theming.apply.*` and calls `matugen image ...`.
3. `matugen/templates/colors.json` writes
   `~/.local/state/isleap-shell/colors.json`; `Colors.qml` watches it and
   crossfades every role. Other templates write Kitty, Starship, btop,
   GTK/Qt + KDE and Hyprland border Lua files and run their reload hooks.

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
- **No colors**: run `matugen image /path/to/wallpaper` (or Settings →
  Appearance → Regenerate) and check
  `~/.local/state/isleap-shell/colors.json`. The shell falls back to the
  palette in `config/Appearance.qml` if the file is missing.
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
  Keybinds and `isleap toggle dashboard`), click the clock on the
  bar, or run `qs ipc call drawers toggle dashboard`. Hovering the top frame
  edge also works when the bar is not on the top edge.
- **Quickshell Qt version warning**: rebuild the `quickshell` package after
  Qt updates (`yay -S quickshell`).
