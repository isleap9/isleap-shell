# Prompts to paste into opencode (in order)

Setup once:
1. Put `AGENTS.md` in the root of your dotfiles repo (opencode reads it automatically). If your repo is not at `~/Documents/GitHub/isleap-shell`, edit section 2 first.
2. Start opencode in that repo with DeepSeek selected. Paste the prompts below one at a time. Do not move on until the step's check passes. If DeepSeek drifts, say: "Re-read AGENTS.md section N and redo this step."

---

## Step 0: Recon (no code yet)

Read AGENTS.md fully. Then inspect my machine and report back, without changing anything:
- installed versions of quickshell, hyprland, matugen, awww, qt6 packages (`pacman -Q ...`)
- my existing Hyprland Lua config files and how they are organized
- whether the fonts Rubik, JetBrains Mono and Material Symbols Rounded are installed (`fc-list`)
- the output of `matugen --help` and `matugen image --help`
List missing packages with the exact pacman/AUR names, and any place where AGENTS.md conflicts with what you found. Wait for my answer.

## Step 1: Scaffold, colors, config

Create the repo layout from AGENTS.md section 2 (only what this step needs). Implement `config/Config.qml` (JsonAdapter over `~/.config/isleap-shell/config.json` with the schema in section 6), `config/Appearance.qml` (tokens, radii, motion curves, fallback colors from section 4) and `services/Colors.qml` (loads `~/.local/state/isleap-shell/colors.json`, live reload). Write `matugen/config.toml` and `matugen/templates/colors.json`. Add `shell.qml` showing a single test rectangle that uses `Colors.primary`.
Check: `qs -c isleap` runs clean; running `matugen image <wallpaper>` changes the rectangle's color live.

## Step 2: The frame

Implement `modules/frame/Frame.qml`: one full-screen PanelWindow per screen drawing the frame with the OddEvenFill cutout (section 3), thickness and radius from Config. Add `Reserve.qml` (per-edge exclusive-zone windows) and an input `mask` so the desktop stays clickable. Bar edge is `left` for now (64 px there, 12 px elsewhere).
Check: the desktop appears inside a rounded cutout; tiled windows respect the reserved space; clicking the desktop works. Show me how to set Hyprland gaps_out and rounding in my Lua config, but do not edit my config yet.

## Step 3: The bar on any edge

Implement `modules/frame/Bar.qml` with all modules from section 5, vertical and horizontal layouts, driven by `Config.bar.edge`, `thickness`, `modules`, `disabled`. Build the shared components first (`StyledRect`, `StateLayer`, `MaterialIcon`, `Chip`). Services needed now: `Hypr.qml` (workspaces, active window), `Audio.qml`, `Network.qml`, `Bluetooth.qml`, `Battery.qml`.
Check: change `bar.edge` in config.json by hand and the bar and reserved space move live to all four edges; workspace pill animates between workspaces.

## Step 4: Drawer framework and flares

Implement `modules/drawers/DrawerHost.qml` and `Flare.qml`: a drawer attaches to an edge, animates from size 0 with the emphasized curve, draws flares at partial-width junctions (section 3, flare geometry), updates the input mask, and closes on Esc or outside click. Add an IpcHandler (`qs -c isleap ipc call drawers toggle <name>`). Use a placeholder rectangle as content.
Check: toggling a bottom drawer, a right full-height drawer and a top-right drawer all look seamless with the frame (no visible seams between drawer and frame color), including mid-animation.

## Step 5: Launcher

Implement `modules/drawers/Launcher.qml` and `services/Apps.qml` per section 5: search at the bottom, results above, chips, selection, keyboard handling, launching apps, `>` actions and `=` calculator prefixes.
Check: open with the IPC call, type to filter, arrows move selection, Enter launches, Esc closes.

## Step 6: Control center

Implement `modules/drawers/ControlCenter.qml`: header, toggle tiles, sliders, media card (MPRIS), notification list. Build `M3Slider`, `Tile`, `M3Switch` components. Wire Wi-Fi/Bluetooth/volume/brightness/dark mode/night light/DND to real services (use nmcli, bluetoothctl, Pipewire, brightnessctl via Process where Quickshell has no native service; list those dependencies).
Check: every tile and slider changes the real system state and reflects external changes.

## Step 7: Notifications and OSD

Implement `services/Notifs.qml` (NotificationServer), `modules/drawers/Toasts.qml` (top-right attached toast with flares, stacking, progress ring, actions, DND) and `Osd.qml`. The control center notification list uses the same service.
Check: `notify-send "Test" "Hello"` shows a toast that grows out of the frame and is stored in the list.

## Step 8: Settings window, first two pages

Implement `modules/settings/SettingsWindow.qml` (floating window, left nav with search, right panel) and two pages: Bar (edge picker with live preview, thickness, frame thickness, auto-hide, reorderable and toggleable modules, workspace style, clock format) and Appearance (wallpaper, mode, scheme type chips, contrast, palette preview, per-app theming toggles). Build `SettingRow`, `Segmented`, `Card`. Every control writes to Config and applies live. The control center settings button opens this window.
Check: changing the bar edge in settings moves the bar instantly; changing scheme type regenerates the palette and recolors the shell.

## Step 9: Remaining pages

Add the pages Drawers, Launcher, Notifications, Wallpaper (grid picker from a folder), Animations (scale slider, curve presets), Keybinds (shows and edits the Lua keybind snippets, generates a file for me to include, does not edit my main config), Services, About. Add cross-page search and per-page "Reset page".

## Step 10: Theming of other apps

Add matugen templates and post hooks for Kitty, Starship, btop, GTK/Qt (plus a KDE color scheme for Dolphin) and a Hyprland border color Lua file, each gated by `theming.apply.*`. For each one, first show me the app's real reload mechanism and how to include the generated file from my existing config, then implement it.

## Step 11: Polish and install

Tune all animations against section 4, remove any stuck-mask or flicker bugs, test multi-monitor. Write `scripts/install.sh` (dependency list, symlinks, no destructive actions) and `README.md` (setup, Lua keybind snippets, how to add a bar module, troubleshooting). Run through the Definition of done in AGENTS.md section 8 and report what passes and what does not.
