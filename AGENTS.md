# isleap-shell: a Material You, frame-based Quickshell shell for Hyprland

You are helping build a desktop shell for an Arch Linux + Hyprland setup, written in QML for Quickshell. The shell's look is inspired by two existing projects (end-4/dots-hyprland and caelestia-dots/shell), but it is our own design. Read this whole file before writing any code.

## 0. Working rules (follow strictly)

1. Work in small steps. After each step the shell must still start. Run `qs -c isleap` and read the log output. Fix every error and warning before moving on.
2. Never invent Quickshell APIs. Before using a type, check the docs at https://quickshell.org/docs (types: PanelWindow, Variants, FileView, JsonAdapter, Process, Region, Quickshell.Hyprland, Quickshell.Services.Pipewire, Mpris, Notifications, UPower, DesktopEntries). If you cannot verify an API, say so and ask rather than guessing.
3. Read the user's existing files before changing anything. Never delete or overwrite user files outside this project. Show a diff for anything you replace.
4. Licensing: end-4/dots-hyprland and caelestia-dots/shell are GPL-3.0. Use them only as inspiration for architecture. Write the code fresh. If you ever copy a snippet, keep its license header and tell the user.
5. One concern per file, files under about 300 lines. No giant files.
6. Do not install packages silently. List what is needed (pacman/AUR names) and let the user run it. If a package name is uncertain, say "verify with yay -Ss".
7. The user's login shell is fish. Do not use heredocs in commands meant for the user's terminal. Scripts you write should start with `#!/usr/bin/env bash`. For one-off commands that need bash features, wrap them as `bash -c '...'`.
8. Commit after each working step with a clear message. The repo is the user's dotfiles repo (see section 2).

## 1. Environment

- Arch Linux, daily driver. NVIDIA GPU, single GPU. Avoid heavy shader effects; keep animation cheap.
- Hyprland 0.55+, launched through `start-hyprland` by greetd. The Hyprland config is Lua (not hyprlang). Lua gotchas: comments use `--` not `#`; `~` is not valid in `require()` paths (use `os.getenv("HOME")`); keys like `col.active_border` need bracket notation `["col.active_border"]`. Monitor overrides live in `~/.config/caelestia/hypr-user.lua` from the old setup. Read the existing Lua files first and follow their structure.
- Quickshell (Qt 6 / QML). Run with `qs -c isleap`. Config directory: `~/.config/quickshell/isleap/` which is a symlink into this repo at `~/Documents/GitHub/isleap-shell/quickshell/isleap/`.
- Theming: Matugen (Material You color generation from the wallpaper). Wallpaper daemon: awww.
- Other apps that should follow the palette: Kitty, Starship, btop, GTK/Qt (and KDE color schemes for Dolphin), Fish prompt colors, Hyprland window borders.
- Fonts: Rubik (UI), JetBrains Mono (terminal/mono), Material Symbols Rounded (icons).

## 2. Repository layout

```
isleap-shell/
  quickshell/isleap/
    shell.qml                      entry point
    config/
      Config.qml                   singleton, JsonAdapter over config.json (all settings)
      Appearance.qml               singleton: colors, radii, spacing, fonts, motion
    services/
      Colors.qml                   reads matugen output, exposes Material roles
      Wallpaper.qml                current wallpaper, runs matugen on change
      Audio.qml  Network.qml  Bluetooth.qml  Brightness.qml  Battery.qml
      Players.qml  Notifs.qml  Apps.qml  Hypr.qml
    components/                    StyledRect, StateLayer, MaterialIcon, M3Switch, M3Slider,
                                   Segmented, Chip, Tile, SettingRow, Card
    modules/
      frame/  Frame.qml  Bar.qml  Reserve.qml
      drawers/  DrawerHost.qml  Flare.qml  Launcher.qml  ControlCenter.qml  Toasts.qml  Osd.qml
      settings/  SettingsWindow.qml  pages/*.qml
  matugen/
    config.toml
    templates/  colors.json  kitty.conf  starship.toml  btop.theme  gtk.css  hypr-colors.lua ...
  scripts/  install.sh  set-wallpaper.sh
  README.md
```

State and generated files (not in git): `~/.local/state/isleap-shell/colors.json` (matugen output), `~/.config/isleap-shell/config.json` (user settings).

## 3. The core idea: everything grows out of the frame

The screen is surrounded by a solid "frame" in the surface color. The visible desktop is a rounded window cut into that frame.

- Frame thickness (all edges): `frame.thickness` = 12 px.
- The **bar is part of the frame**. On its edge the frame is `bar.thickness` = 64 px thick instead of 12. The bar edge is a setting: `left | top | right | bottom` (default `left`).
- Inner screen corner radius: `frame.radius` = 28 px.
- **Drawers** (launcher, control center, notification toasts, OSD, dashboard) are not floating cards. They are extensions of the frame: same surface color, attached to an edge, growing out of it.
  - A partial-width drawer (launcher at the bottom edge, toast at the top-right) has its far corners rounded with the drawer radius, and its two junctions with the frame get a concave **flare**: a quarter-circle fillet of radius 28 that smoothly joins the drawer to the frame.
  - A full-length drawer (control center on the right edge) simply thickens the frame on that side; the screen cutout shrinks and its normal rounded corners remain.
- Content inside a drawer sits on a darker/lighter container color (`surface_container*`), never on the wallpaper.
- Opening a drawer animates its size from 0 along the axis perpendicular to its edge, with the emphasized easing (see motion). Flares grow with it. Closing reverses.

### Flare geometry (important)

A flare is a square of side R=28 placed where the drawer meets the frame. The filled part is whatever is outside a circle of radius R centered on the square corner that points into the open screen area. Example for a bottom drawer's left flare: square sits at the drawer's left side flush with the bottom edge, circle centered at the square's top-left corner, fill the bottom-right region. In QML, draw it with a `Shape` + `ShapePath` (`PathLine` and `PathArc`) filled with the frame color. Do not use gradients.

### Implementation approach

- One full-screen `PanelWindow` per screen (use `Variants` over `Quickshell.screens`) with transparent background, `exclusionMode: ExclusionMode.Ignore`, anchored on all four edges. Draw the frame as one `Shape` whose `ShapePath` uses `fillRule: ShapePath.OddEvenFill`: outer rectangle plus the inner rounded rectangle (the cutout). Drawers are `Item`s in the same color, plus their flares.
- Limit mouse input to the frame, bar and open drawers with a `mask: Region { ... }` so the desktop below stays clickable. Update the mask when drawers open or close.
- Reserve space for tiled windows with small separate `PanelWindow`s, one per edge, each with an `exclusiveZone` equal to that edge's thickness (bar thickness on the bar edge, frame thickness elsewhere). Then set Hyprland `gaps_out` small (e.g. 8) and window `rounding` to 20 so windows look inset in the cutout.
- Hover or keybind opens drawers. Keybinds are registered in the Hyprland Lua config and call `qs -c isleap ipc call drawers toggle launcher` (use Quickshell `IpcHandler`).

## 4. Design tokens

Material 3, dark scheme by default, generated by Matugen. The reference palette below is what the mockups use (seed: a violet wallpaper). In code, never hardcode these. Read them from `Colors.qml` (the matugen output) and keep these only as fallbacks.

| Role | Hex |
|---|---|
| surface (frame, drawers) | #141218 |
| surface_container | #211F26 |
| surface_container_high | #2B2930 |
| surface_container_highest | #36343B |
| on_surface | #E6E0E9 |
| on_surface_variant | #CAC4D0 |
| primary | #D0BCFF |
| on_primary | #381E72 |
| primary_container | #4F378B |
| on_primary_container | #EADDFF |
| secondary | #CCC2DC |
| secondary_container | #4A4458 |
| on_secondary_container | #E8DEF8 |
| tertiary | #EFB8C8 |
| tertiary_container | #633B48 |
| on_tertiary_container | #FFD8E4 |
| outline | #938F99 |
| outline_variant | #49454F |
| error | #F2B8B5 |

Shape: buttons and toggles are fully round or pill (radius = height/2). Cards 24 to 28. Drawers 36 on free corners. Icon buttons are circles that morph to a 14 px rounded square on hover (animate `radius`). Pressed state scales to 0.95.

Type: Rubik. Body 14, secondary text 13 in `on_surface_variant`, captions 12, section titles 16 weight 500, page titles 28 weight 500. Clock widget 168 px weight 300. Terminal text JetBrains Mono 14.

Icons: Material Symbols Rounded via font ligatures (`MaterialIcon.qml`). Size 20 in lists, 24 in large controls.

Motion (this is what makes it feel fluid):
- Standard: 200 ms, `Easing.BezierSpline` with control points (0.2, 0, 0, 1).
- Emphasized (drawers, large size changes): 400 ms, (0.05, 0.7, 0.1, 1).
- Hover and state-layer changes: 150 ms. Colors animate through `ColorAnimation`, never snap.
- Switch thumb: 300 ms standard, grows from 16 to 24 px when on.
- Put every duration and curve in `Appearance.qml` as `Appearance.anim.*`, and a global `Config.appearance.animScale` multiplier (0 disables animation).

State layer: every interactive item gets a `StateLayer` overlay: hover 8% of `on_surface`, pressed 12%.

## 5. Components to build

**Bar** (vertical when on left/right, horizontal when on top/bottom, same module order). Modules, each toggleable and reorderable in settings:
1. Launcher button: 44 px circle (`primary_container`), turns `primary` while the launcher is open.
2. Workspaces: capsule (`surface_container`) with 5 indicators. Inactive 8 px dot, active 8x32 pill in `primary`, style setting `pills | dots | numbers`. Click switches workspace; scroll changes workspace. Source: `Quickshell.Hyprland`.
3. Active window: 36 px rounded square (`secondary_container`) with the app icon.
4. Spacer.
5. Status capsule (`surface_container_high`): Wi-Fi, Bluetooth, volume, battery icons. Each opens its section in the control center on click.
6. Clock: `HH` over `mm` when vertical, `HH:mm` when horizontal. Format setting `24h | 12h | with date`.
7. Power button: 40 px circle (`tertiary_container`), opens a power menu drawer.

**Launcher drawer** (bottom edge, centered, 720 wide, free corners radius 36, flares both sides). Layout from top to bottom: result list (up to 4 rows of 64 px, icon circle 44, name 16/500, description 13), filter chips (All, Apps, Actions, Clipboard, Wallpapers, 36 px tall pills), search field (64 px, pill, `surface_container_high`). Selected row is `secondary_container` with an Enter key hint. Up/Down/Enter/Esc/Tab keys. Apps from `DesktopEntries`; fuzzy match. Prefix modes: `>` actions, `=` calculator, `:` emoji.

**Control center drawer** (right edge, full height, 408 px content width, 12 px padding; the screen cutout shrinks by the drawer width). Top to bottom: header (avatar, user name, date, settings button, power button), 2x3 toggle tiles (Wi-Fi, Bluetooth, Dark mode, Night light, Do not disturb, Game mode; tile 64 px tall pill; on = `primary_container`, off = `surface_container_highest`), volume and brightness sliders (52 px thick, fill in `primary`, icon inside the fill), media card (MPRIS: art, title, artist, prev/play/next, progress), notification list with Clear all. The settings button opens the settings window.

**Notification toasts** (top-right, attached to the top and right frame, 380 x ~140, bottom-left radius 28, flares at the top-left and bottom-right junctions). Source: Quickshell `NotificationServer`. Show icon, title, body, actions; auto-dismiss with a progress ring; stack new ones.

**OSD** (volume, brightness): small drawer from the edge opposite the bar.

**Settings window** (separate floating window, 1100 x 760, radius 28): left navigation (264 px) with search field and pages Appearance, Bar, Drawers, Launcher, Notifications, Wallpaper, Animations, Keybinds, Services, About; right panel on `surface_container` with a page title (28), subtitle, then cards (`surface_container_high`, radius 24, padding 20). Every control writes to `Config` immediately and the shell updates live. "Reset page" restores defaults. Search filters settings across pages.

## 6. Settings schema (`config.json`, owned by `Config.qml`)

```json
{
  "appearance": { "mode": "dark", "schemeType": "scheme-tonal-spot", "contrast": 0.0,
                  "wallpaper": "", "customSeed": null, "animScale": 1.0,
                  "frameThickness": 12, "frameRadius": 28, "fontUi": "Rubik", "fontMono": "JetBrains Mono" },
  "bar": { "edge": "left", "thickness": 64, "autoHide": false,
           "modules": ["launcher","workspaces","activeWindow","spacer","status","clock","power"],
           "disabled": [], "workspaceStyle": "pills", "workspaceCount": 5,
           "clockFormat": "24h", "showDate": false },
  "drawers": { "openOnHover": true, "hoverDelayMs": 150, "launcherWidth": 720, "controlCenterWidth": 408 },
  "launcher": { "maxResults": 4, "showChips": true, "prefixes": { "actions": ">", "calc": "=", "emoji": ":" } },
  "notifications": { "position": "top-right", "timeoutMs": 6000, "doNotDisturb": false },
  "theming": { "apply": { "quickshell": true, "hyprland": true, "kitty": true, "starship": true, "gtkqt": true, "btop": false } },
  "keybinds": {},
  "services": { "weather": false, "battery": true }
}
```

`Config.qml` uses `FileView` with `watchChanges: true` and a `JsonAdapter`, so edits from the settings UI and from the file stay in sync. Unknown or missing keys fall back to defaults.

## 7. Matugen pipeline

1. `Wallpaper.qml` sets the wallpaper (awww) and runs matugen: `matugen image <path> --mode <dark|light> --type <scheme-type> --contrast <n>` (flag names can differ between versions; run `matugen --help` and `matugen image --help` first and adapt).
2. `~/.config/matugen/config.toml` (or the repo's `matugen/config.toml`, symlinked) lists templates. Each has `input_path`, `output_path`, optional `post_hook`. Matugen v2 template syntax is `{{colors.primary.default.hex}}`; verify against the installed version.
3. The key template is `templates/colors.json`, producing `~/.local/state/isleap-shell/colors.json` with every role used above (primary, on_primary, primary_container, on_primary_container, secondary, on_secondary, secondary_container, on_secondary_container, tertiary, on_tertiary, tertiary_container, on_tertiary_container, error, on_error, error_container, on_error_container, surface, surface_dim, surface_bright, surface_container_lowest, surface_container_low, surface_container, surface_container_high, surface_container_highest, on_surface, on_surface_variant, outline, outline_variant, inverse_surface, inverse_on_surface, inverse_primary, scrim, shadow). `Colors.qml` loads it with `FileView` (`watchChanges: true`), so colors crossfade live when the wallpaper changes.
4. Other templates (Kitty, Starship palette, btop, GTK/Qt, Hyprland border colors as a Lua file) are only generated when enabled in `theming.apply`. Post hooks reload them (for example `pkill -USR1 kitty`, `hyprctl reload`). Check each app's real reload mechanism before writing the hook.
5. A static set of fallback colors ships in `Appearance.qml` so the shell never starts uncolored.

## 8. Definition of done

- `qs -c isleap` starts with no errors or warnings on a fresh login.
- Bar works on all four edges, switchable live from settings, with correct reserved space for tiled windows.
- Launcher, control center, toasts and OSD all grow out of the frame with flares, open and close smoothly, and never leave input regions stuck.
- Changing the wallpaper regenerates the palette and every enabled app recolors without restart.
- Every setting in section 6 is reachable in the settings window and persists.
- `scripts/install.sh` lists dependencies and symlinks everything; `README.md` explains setup, keybinds (Lua snippets) and how to add a module.
