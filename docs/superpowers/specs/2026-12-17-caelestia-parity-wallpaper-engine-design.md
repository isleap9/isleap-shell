# Caelestia parity — in-shell wallpaper engine & transitions (slice 7) design

Date: 2026-12-17
Status: proposed
Reference: caelestia-shell v2.6.0 (behavioural reference only)
Depends on: slices 1–6 (background overlay, per-monitor config/tokens,
sidebar/utilities/background)

## Intent and why

isleap currently delegates still wallpapers to an external `awww` daemon and
renders video/GIF wallpapers in a minimal `WallpaperVideo` layer window.
`background.wallpaperEnabled` and `background.wallpaperTransition` exist in
the config schema but are unwired, so wallpapers cannot animate, cannot be
controlled by the background layer, and cannot share a consistent static /
video / GIF path.

This slice makes the shell own per-screen wallpaper rendering with a
pure-QML, low-cost transition engine. It keeps the existing awww/CLI fallback
for users who disable in-shell wallpaper rendering and keeps the existing
selection, thumbnails, smart-palette and Matugen workflows intact.

## Goals

- Render the current wallpaper (still images, videos and GIFs) in-shell on
  each screen in a click-through `WlrLayer.Background` window when the
  screen's effective `background.enabled` and `background.wallpaperEnabled`
  are both true.
- Implement `background.wallpaperTransition` as a pure-QML double-buffered
  transition engine with a small, documented set of cheap transitions and a
  deterministic fallback to `crossfade`.
- Respect per-screen `background.*` overrides through `Config.forScreen(...)`
  and global motion timing through `Appearance.anim.*`; `animScale: 0`
  (or an effective zero duration) swaps instantly.
- Preserve the current awww/`WallpaperVideo` behaviour as a fallback when
  either background gate is off, without double-decoding video or leaving
  stale windows.
- Update Settings → Wallpaper with global controls for in-shell wallpaper
  and transition choice, update README/limitations and add focused unit,
  static and isolated runtime coverage.
- Keep the engine cheap for the NVIDIA daily driver: no fragment-shader
  transition suite, no continuous animation beyond the wallpaper itself and
  no extra GPU-heavy blur pass.

## Non-goals

- No Caelestia 27-file fragment-shader transition suite or exact visual
  parity for those shaders; unsupported names fall back to `crossfade`.
- No blur implementation for the desktop clock plate / visualiser / new
  wallpaper layer. The existing `blur` flags stay accepted-but-ignored and
  documented unless another slice owns them.
- No per-monitor wallpaper image selection (`appearance.wallpaper` remains
  the global selection); per-screen background gates and transition choice
  are honoured. Per-monitor editing UI and Nexus remain in the later slice.
- No replacement of the existing CLI wallpaper selection, thumbnail cache,
  smart mode, Matugen scheme generation or post-hook workflow.
- No on-desktop "Wallpaper missing?" file-picker card in the background
  layer; missing/failed sources fall back gracefully without breaking the
  shell. Selection remains in Settings/launcher/CLI.
- No i18n, Settings/Nexus, lock-screen or new dependency/build-step work.

## Constraints

- Pure QML/JS; no C++ plugin, compiled QML module, new package or build step.
  Verify every Quickshell 0.3.2 / Qt 6.12 API against the installed types.
- Follow `AGENTS.md`: fresh code, one concern per file around ≤300 lines,
  add new files to `tests/js/file-size.test.mjs`, commit each working step,
  never edit/stage the user's `AGENTS.md`/`PROMPTS.md`, and never modify the
  real `~/.config/isleap-shell` or state files during tests.
- `qs -p quickshell` starts and runs cleanly with no unexpected WARN/ERROR.
- Use per-monitor `screenCfg = Config.forScreen(windowScreenName)` in every
  screen QML file; no bare global `Config` reads in migrated/background
  surfaces. `screenTokens` is used where shared tokens are needed.
- Existing static `Wallpaper.qml`/CLI awww behaviour and legacy
  `WallpaperVideo.qml` must keep working when in-shell rendering is disabled.
- Wallpapers are global (`Config.appearance.wallpaper`), while
  `background.enabled`, `background.wallpaperEnabled` and
  `background.wallpaperTransition` are per-monitor config keys.

## Approaches considered

- **A — Pure-QML in-shell layered renderer (chosen):** unify still, video
  and GIF wallpapers in a per-screen background-layer window; double-buffer
  old/new visual slots and animate cheap Qt Quick property/clip transitions.
  No shaders; lowest GPU cost and consistent with the existing QML-first
  architecture. Cost: a curated transition set rather than all Caelestia
  shader names.
- **B — In-shell renderer with QML `ShaderEffect` snapshot transitions:**
  same renderer, but capture frames in `ShaderEffectSource` and run fresh
  fragment shaders matching Caelestia's named transitions. Closest visual
  parity, but substantially more code/GPU cost and conflicts with the
  project's "avoid heavy shader effects; keep animation cheap" direction.
- **C — Map transitions to awww CLI flags only:** pass `awww img
  --transition-type ...` for still images and leave video/GIF on the legacy
  window. Smallest change and no shell render cost, but static and animated
  paths stay inconsistent, `wallpaperEnabled` remains cosmetic, and there is
  no unified engine/fallback layering. Rejected.

## Design

### 1. Rendering ownership and gates

- New per-screen `WallpaperWindow` owns in-shell rendering. It is active on a
  screen when:
  `inShellActive = screenCfg.background.enabled && screenCfg.background.wallpaperEnabled`.
  `screenCfg` is `Config.forScreen(root.modelData.name)`; the wallpaper path
  comes from the existing global `Config.appearance.wallpaper`.
- When `inShellActive` is true and a wallpaper path is non-empty, the window
  is visible at `WlrLayer.Background` (namespace `isleap-wallpaper`,
  click-through empty mask, all-edge anchors) and renders the wallpaper.
- When `inShellActive` is false (either gate off), the new window is hidden
  and detached (`Loader.active: false`) so it releases decoders. The legacy
  fallback remains:
  - `WallpaperVideo.qml` remains the legacy video/GIF window, with
    `visible: root.animated && !inShellActive`. The new engine and legacy
    video window must never both decode the same animated wallpaper.
  - Still-image fallback is coordinated by `Wallpaper.qml` as described
    below; awww is never left with a surface on an in-shell output.
- The existing `modules/background/Background.qml` bottom-layer overlay for
  desktop clock/visualiser stays separate; the new wallpaper window sits on
  `WlrLayer.Background` beneath it, preserving the existing layer ordering.
- Changing either gate live hides/shows the appropriate path without a shell
  restart; toggling the in-shell path on loads the current wallpaper without
  a startup transition.

### 1a. Shell-coordinated awww ownership

Both awww and the shell's wallpaper windows are layer-shell clients on
`WlrLayer.Background`, and same-layer stacking between clients is not
guaranteed by layer-shell (it generally follows mapping order). The shell
therefore coordinates `awww-daemon` so it never has a surface on an output
where the in-shell renderer or legacy animated window owns the background.

- Compute `desiredAwwwOutputs` from `Quickshell.screens`:
  - For a still-image wallpaper (not video/GIF): the screen names whose
    effective `background.enabled && background.wallpaperEnabled` is false
    (fallback screens).
  - For a video/GIF wallpaper: empty. Legacy `WallpaperVideo` owns animated
    fallback screens; awww is not used for video/GIF.
- **Empty desired outputs:** do not start `awww-daemon`; if a daemon is
  running (left from a previous state or external startup), stop it with
  `awww kill` so its surface cannot cover the in-shell wallpaper window or
  legacy video window.
- **Non-empty desired outputs:** apply the still image only to those outputs
  with `awww img --outputs <comma-separated screen names>`. On initial shell
  takeover or whenever the desired output set changes (per-screen gate
  change, monitor hotplug), stop/restart the daemon before applying so no
  stale awww surface remains on a screen that is now in-shell. When only the
  image path changes with the same output set, reuse the running daemon and
  apply to the same outputs.
- Serialize and coalesce asynchronous reconciliation: every relevant config,
  wallpaper or screen change recomputes the desired `{path, outputs}` state;
  a single process chain converges to the latest desired state and ignores
  stale async completions, avoiding overlapping/misordered `awww
  query`/`kill`/`img` actions.
- Live per-screen changes (`background.enabled`/`wallpaperEnabled`) and
  screen hotplug retrigger reconciliation. CLI `wallpaper.py` behavior when
  the shell is not running stays unchanged (applies to all outputs); when the
  shell is running it only updates config/state as today and the shell
  reconciles.

Chosen over keeping awww applied unconditionally (mapping-order dependent;
awww can mask all transitions) and over making fallback global all-or-nothing
(simpler coordination, but breaks per-screen `wallpaperEnabled`/`enabled`
semantics).

### 2. Components

- `quickshell/services/WallpaperTransition.js` (pure `.pragma library`):
  - Canonical supported transitions and display labels:
    `crossfade` ("Crossfade"), `fade` ("Fade"), `zoom` ("Zoom"),
    `wipe-left` ("Wipe left"), `wipe-right` ("Wipe right"),
    `wipe-up` ("Wipe up"), `wipe-down` ("Wipe down").
  - `normalize(value)` trims/lowercases, folds separators/camelCase, accepts
    canonical names and aliases (`Crossfade`, `FadeColour`/`FadeColor` →
    `fade`, `ZoomBlurPull`/`ZoomBlur` → `zoom`, `Directional`/
    `DirectionalWipe`/`Wipe` → `wipe-left`, etc.), and returns
    `"crossfade"` for empty/unknown values. No console warnings for unknown
    values.
  - Exports the options list for the settings selector and helpers for
    deterministic tests; it has no QML/Qt dependencies.
- `quickshell/modules/background/WallpaperWindow.qml`:
  - Required `ShellScreen modelData`; derives `windowScreenName`, `screenCfg`,
    `inShellActive`, wallpaper path/URL and media kind (video extensions /
    `.gif` / still image).
  - `PanelWindow` with transparent/black background, `WlrLayer.Background`,
    click-through mask, `visible: inShellActive && wallpaper.length > 0`;
    hosts a `Loader` that is active only when visible and creates
    `WallpaperCanvas` with source/kind/playing/transition inputs.
- `quickshell/modules/background/WallpaperCanvas.qml`:
  - Double-buffered visual slots (current and incoming) plus transition
    animation state. Each slot can display a still `Image`, a looping muted
    `Video`, or an `AnimatedImage` GIF, with full-screen `PreserveAspectCrop`.
  - `playing` mirrors the existing `WallpaperPlayback.playing`; both slots
    pause/stop when playback is paused. `Video`/`AnimatedImage` are
    destroyed when their slot is unloaded after a transition.
  - Waits for the incoming visual to become ready before animating; on source
    failure (`error`/failed status) drops the incoming slot and keeps the
    current wallpaper, with no warnings or crash. Missing/empty path shows no
    canvas content.
  - Startup/no-current-source loads directly with no transition. A new
    source arriving mid-transition commits the incoming visual as current and
    starts a fresh transition from it (latest wins).
  - After a transition completes, swaps roles, clears/stops the outgoing
    slot's source to release memory/decoder resources, and marks progress
    complete.
- `quickshell/modules/background/WallpaperSlot.qml` (or equivalent split if
  size demands): one reusable visual slot with source/kind/playing/ready/
  failed properties and clip/opacity/scale properties controlled by the
  canvas. Keeping the slot in its own file keeps each QML file under the
  ~300-line guideline.
- Existing `quickshell/modules/WallpaperVideo.qml` is retained for legacy
  fallback and updated to resolve its window screen config and hide when
  `inShellActive` is true. `shell.qml` adds a `Variants` of `WallpaperWindow`
  per `Quickshell.screens`; no other shell surfaces need to know the engine
  exists.
- `quickshell/modules/settings/pages/WallpaperPage.qml`: update copy that
  currently says wallpapers are "Set with awww" to explain the in-shell
  renderer/awww fallback; add global controls for "In-shell wallpaper"
  (`Config.background.wallpaperEnabled`) and "Transition"
  (`Config.background.wallpaperTransition`, options from
  `WallpaperTransition.options`, canonical writes, normalized display when a
  file contains an alias/unknown value). Keep controls tied to global config
  like the rest of Settings; per-monitor UI remains for Nexus.

### 3. Transitions

All transitions use the incoming/outgoing slots over a black background;
duration is the global `Appearance.anim.large` token (already scaled by
`Config.appearance.animScale`) with the emphasized curve from
`Appearance.anim.emphasizedCurve`. When the effective duration is `<= 0`
(`animScale = 0`), swap immediately with no animation. If animation/capture is
interrupted, both slots stay filled with valid sources and the latest source
wins.

- `crossfade`: incoming opacity `0 → 1` over outgoing (default).
- `fade`: outgoing fades to the black background, then incoming fades in
  (two halves of the duration).
- `zoom`: incoming animates opacity `0 → 1` and scale `1.06 → 1` around
  center over outgoing; no blur.
- `wipe-left` / `wipe-right` / `wipe-up` / `wipe-down`: incoming is clipped
  by an edge-anchored reveal container growing to full size while its child
  visual remains full-screen sized (no re-layout/rescale); outgoing remains
  underneath.
- Unsupported/unknown config values normalize to `crossfade` in both the
  engine and settings display.

For video/GIF outgoing visuals, keep the old visual visible/playing until
covered or completed, then unload it. New video/GIF transitions start when
the incoming visual is ready/playable (using the verified QtMultimedia/Qt
Quick status properties), with the same failure fallback as still images.

### 4. Palette and existing service integration

- `Colors.qml` and Matugen/scheme timing remain unchanged: the wallpaper
  change triggers the existing debounced CLI regeneration, palette roles
  update live when `colors.json` changes, and components keep their existing
  color animations.
- `Wallpaper.qml` service IPC (`wallpaper list/get/set`) and the CLI
  `wallpaper` command keep their contracts. `Wallpaper.qml` becomes the
  shell's awww coordinator described in section 1a: it stops awww when no
  fallback outputs need a still image and applies `awww img --outputs ...`
  only for fallback screens otherwise. Update comments/docs that currently
  say awww is the only renderer.
- `WallpaperPlayback` persistence and the utilities "wallpaper playback"
  quick toggle keep working; video/GIF slots honour it.

### 5. Documentation and tests

- README: remove the "in-shell wallpaper not wired" limitation; document the
  in-shell engine, `background.wallpaperEnabled` gates, fallback behavior,
  supported transition names/aliases and `crossfade` fallback, settings
  controls, and that transitions are pure QML (no shader suite). Keep the
  blur limitation documented.
- Add Node tests for `WallpaperTransition.js` (canonical list, aliases,
  whitespace/separators/case, unknown/empty fallback, settings option labels)
  and for the pure desired-awww-output selection logic (still all-in-shell →
  no outputs, mixed gates → fallback screen names, video/GIF → no outputs,
  gate/screen changes recompute).
- Add static QML tests for the new engine files, per-screen `screenCfg`
  gating, legacy `WallpaperVideo` exclusion when active, settings bindings,
  README content and file-size guard entries; include the new files in the
  existing screen-scope sweep (no direct global `Config`/token reads).
- Add an isolated-HOME runtime smoke for wallpaper rendering: temp config and
  generated still image(s), start the shell, switch wallpaper/transition via
  config or IPC, exercise `background.wallpaperEnabled`/`background.enabled`
  toggles, missing/unsupported file handling, and assert clean logs plus
  preserved CLI/state behavior. Put logging fake `awww`/`awww-daemon` shims
  first in `PATH` to assert awww is not started/killed unexpectedly when all
  screens are in-shell, is scoped with `--outputs` for fallback/mixed
  screens, and gets stopped for video/GIF wallpapers; never touch the user's
  real awww daemon or config/state. Keep existing Node suite and all smoke
  scripts green on the final tree.

## What's left to the builder

- Verify the installed QtMultimedia `Video` readiness/error properties and
  the best slot lifecycle for releasing decoders; verify `PanelWindow` layer
  and namespace behavior with both the new window and legacy
  `WallpaperVideo` present but mutually hidden.
- Verify `awww img --outputs` accepts the Quickshell/Hyprland screen names,
  `awww kill` exits/stops as expected when no daemon is running, and the
  serialized reconciliation chain coalesces rapid changes cleanly.
- Choose concrete QML animation objects and clipping implementation to stay
  within the ~300-line file cap while preserving the recipes above.
- Inspect the existing Settings controls (`SettingRow`, `SettingDropdown`,
  `M3Switch`) and `resetPage()`/search wiring to add the two global wallpaper
  controls and matching SettingsSearch/Pages entries without changing
  per-monitor editing scope.
- Determine the smallest isolated runtime test setup for generated wallpaper
  files and config/IPC switching, and update existing static assertions that
  mention the old awww-only wallpaper wording.
