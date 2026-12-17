# Caelestia parity — Launcher (slice 3) design

Date: 2026-12-17
Status: proposed
Reference: caelestia-shell v2.6.0 (`/tmp/opencode/caelestia`)

## Intent and why

Bring isleap's launcher up to Caelestia v2.6.0 parity for search, commands,
applications, calculator, colour-scheme/variant pickers and wallpaper picking,
while keeping isleap's own launcher presentation (the bottom frame-attached
drawer, 64 px rows, filter chips and 4×2 wallpaper grid described in
`AGENTS.md`).

The launcher is currently a single 541-line `Launcher.qml` backed by an
`Apps.qml` that ignores most of the launcher config keys added in slice 1
(`specialPrefix`, `useFuzzy`, `actions`, `favouriteApps`, `hiddenApps`,
`vimKeybinds`, `enableDangerousActions`, `enabled`, `showOnHover`,
`dragThreshold`).

## Goals

- Implement Caelestia's query grammar while keeping isleap's legacy prefixes:
  - action mode via `Config.launcher.prefixes.actions` (default `>`) with
    `>calc `, `>wallpaper `, `>scheme `, `>variant ` subcommands, plus command
    actions and app search;
  - special app-field prefixes via `Config.launcher.specialPrefix` (default
    `@`): `@i` id, `@c` categories, `@d` comment, `@e` execString, `@w`
    startupClass, `@g` genericName, `@k` keywords, `@t` terminal-only;
  - existing isleap prefixes `=` (calculator), `:` (emoji), `:w` / `wall`
    (wallpapers) and the filter chips keep working.
- Full app-result parity: `hiddenApps` and `favouriteApps` regex matching
  (Caelestia anchoring semantics), favourites + launch-frequency ordering
  persisted to state, `useFuzzy.apps`, run-in-terminal launches using
  `general.apps.terminal`, and the favourite star in app rows.
- Action system: config-defined actions plus Caelestia-style default actions,
  `enabled`/`dangerous` gating with `enableDangerousActions`, special
  `autocomplete` and `setMode` commands, execution via `SessionManager.exec`
  with `Quickshell.execDetached` fallback, and keeping the existing isleap
  app actions.
- Calculator parity using `qalc` (Qalculate) asynchronously with result/error
  display, copy raw result, and "Open in calculator"; existing recursive
  `Calc.qml` parser remains a fallback when `qalc` is unavailable.
- `>scheme` picker with colour swatches and current indicator, and `>variant`
  picker with the nine Material 3 variants; both apply through the existing
  `isleap scheme set` CLI and reflect the current scheme/variant.
- Wallpaper mode parity: route `>wallpaper <query>`, existing `:w` / `wall`
  prefixes, the Wallpapers chip and the default wallpaper action into the
  single isleap 4×2 thumbnail grid (palette previews, Random card, 2D arrow
  navigation) instead of adding Caelestia's horizontal carousel.
- Clipboard chip becomes functional using `cliphist` (installed): list,
  search, copy, delete, with graceful unavailable state.
- Launcher opening behaviour: honour `launcher.enabled`, `showOnHover`
  (bottom-edge hover) and `dragThreshold` (drag up from the bottom edge to
  open; drag down to close), while keeping the existing bar button, IPC and
  `drawers.openOnHover` compatibility.
- Split the launcher into focused files (~≤300 lines each) with pure JS
  helpers covered by `node --test tests/js`.

## Non-goals

- Full Settings/Nexus UI for the new launcher keys (LauncherPage keeps working;
  full controls land in the Settings slice). No config key additions or renames:
  existing `maxResults` plays the role of Caelestia's `maxShown`.
- No Caelestia floating launcher layout, SearchBar restyle or horizontal
  wallpaper PathView carousel; isleap's frame-attached bottom drawer stays.
- No i18n framework, no new packages, no C++ plugin/SQLite dependency.
- No changes outside the repo; never touch `AGENTS.md`/`PROMPTS.md`.

## Constraints

- Follow `AGENTS.md`: fresh code (Caelestia GPL-3.0 is behavioural reference
  only), verify Quickshell 0.3.2 APIs in its `.qmltypes`, files ~≤300 lines,
  clean `qs -p` logs, commit every working step.
- Verified APIs/tools on this machine: `DesktopEntry` exposes `id`, `name`,
  `genericName`, `startupClass`, `comment`, `icon`, `execString`, `command`,
  `workingDirectory`, `runInTerminal`, `categories` (list), `keywords`
  (list), `execute()`; `Process` supports `stdinEnabled`/`write`;
  `cliphist`, `qalc`, `wl-copy`, `foot` are installed; `isleap scheme list`
  prints `{name: {flavour: {role: "hex"}}}` (camelCase roles including
  `surface`, `primary`, `outline`), `isleap scheme get -n -f -v` prints
  current values line-by-line, `isleap scheme set -n/-f/-v` applies;
  `isleap wallpaper -r` switches to a random wallpaper.
- Tests: Node 26 (`node --test tests/js`, `.pragma library` helpers loaded by
  `tests/lib/qml-library.mjs`), shell helpers `tests/run-shell.sh`,
  `tests/qml-smoke.sh`, and a launcher IPC check; `tests/js/file-size.test.mjs`
  guards new service/popout/launcher files.
- Caelestia regex rules: a rule beginning with `^` and ending with `$` is used
  verbatim; otherwise it is regex-escaped and anchored as `^...$` (so
  `favouriteApps: ["firefox"]` matches only the `firefox` app id, while
  `["^org\\.mozilla\\..*$"]` matches a family).

## Approaches considered

- **Chrome**: keep isleap's bottom frame-attached drawer (chosen) vs port
  Caelestia's floating `Wrapper`/SearchBar/ContentList chrome (rejected: loses
  the frame design and `AGENTS.md` launcher layout).
- **Wallpaper mode**: one shared 4×2 grid reached by every wallpaper entry
  point (chosen, user-confirmed) vs adding a second PathView carousel for
  `>wallpaper` (rejected: duplicate surface and inconsistent look).
- **Calculator**: qalc process service with recursive `Calc.qml` fallback
  (chosen) vs keeping only the local parser (no qalc parity, no "open in
  calculator") vs direct Qalculate C++ binding (rejected: no plugin).
- **App frequency storage**: JSON state file `~/.local/state/isleap-shell/launcher.json`
  via FileView (chosen) vs Caelestia's SQLite AppDb (no C++/Qt SQL dependency
  in pure QML).
- **Query/search logic**: pure JS helper `LauncherSearch.js` shared by all
  result providers (chosen) vs duplicating scoring per service.

## Design

### 1. Launcher state, opening and layout

Keep the existing frame-attached drawer in `DrawerHost.qml` and `Launcher.qml`
orchestration, split `Launcher.qml` into focused components under
`quickshell/modules/drawers/launcher/`:

- `Launcher.qml` (entry Item): owns search text, active mode, selected index,
  chip state; delegates rendering to child components.
- `LauncherResults.qml` (list of result rows, keyboard/wheel navigation,
  Enter/Esc activation, fade/scale mode transitions, empty state).
- `LauncherRows.qml` (row delegates per kind: app, action, calc, scheme,
  variant, clipboard, emoji, wallpaper-filtered).
- `LauncherChips.qml` (All/Apps/Actions/Clipboard/Wallpapers pill row).
- `LauncherSearchField.qml` (search field with icon, clear button, keyboard
  handlers; placeholder adapts to the active mode: Caelestia actions show
  `Type ">" for commands`, wallpaper mode shows `Search wallpapers…`).
- `WallpaperGrid.qml` (reuse existing, extended for unified wallpaper mode and
  current-wallpaper initial selection; `>wallpaper` query passed through).

Behaviour:
- `Drawers.openOn`/`toggle`/IPC/openOn ignore `launcher` when
  `Config.launcher.enabled` is false; launcher closes if it becomes disabled.
- `Config.launcher.showOnHover`: open after `Config.drawers.hoverDelayMs`
  when hovering the bottom edge strip (`edgeBottom`) of the frame when no other
  drawer is open (replaces/augments the legacy bar launcher hover; keep the
  existing `drawers.openOnHover` bar-button hover path working too; user's
  config currently disables both). When `Config.bar.edge === "bottom"` the
  bottom edge is the bar, so the launcher hover/drag sensor is disabled (the
  bar launcher button still opens it; avoids hovering bar modules popping the
  launcher open — same pattern as the dashboard sensor disabling when the bar
  is on the top edge).
- Drag gesture (Caelestia exclusivity): active only when
  `showOnHover` is false and the bar is not on the bottom edge. A `MouseArea`
  over the bottom frame strip (`edgeBottom`, 12 px when bar is elsewhere)
  starts a drag: dragging up by `Config.launcher.dragThreshold` px opens the
  launcher; while open, dragging down on that same bottom strip by the
  threshold closes it. The handler does not cover the open launcher content
  (so it never interferes with the search `TextInput`, row clicks or scroll),
  and plain clicks on the strip are no-ops.
- Keep existing drawer animation, width (`drawers.launcherWidth`, default 720,
  1040 in wallpaper mode), rows (`Config.launcher.maxResults`, default 4, 64 px
  each), 44 px icon circles, chips height 36, search field 64 px pill.
- On open: reset query/chips/selection, focus search (unless opening directly
  into a subcommand), refresh clipboard/wallpapers lazily. Escape clears a
  non-empty query? (keep existing: closes launcher). Enter activates the
  current item (unless a sub-button like open-in-calculator/delete is hovered).

### 2. Query grammar and mode resolution

New pure helper `quickshell/services/LauncherSearch.js` (loader-testable):

- `actionPrefix(config) = Config.launcher.prefixes.actions || ">"`
- `parseQuery(text, config)` returns `{mode, query, field, terminalOnly, chip}`:
  - If text starts with `${actionPrefix}`:
    - strip prefix; if trimmed remainder starts with a subcommand followed by
      space: `calc`, `wallpaper`, `scheme`, `variant` → `{mode: subcommand,
      query: rest}`; otherwise `{mode: "actions", query: rest}`.
    - bare `>calc` (no space yet) remains actions search (Caelestia only enters
      submodes after the space/autocomplete).
  - Else if text starts with `${specialPrefix}` (`@`):
    - `@i `/`@c `/`@d `/`@e `/`@w `/`@g `/`@k `/`@t ` → `{mode: "apps",
      query: rest, field: "id"|"categories"|"comment"|"exec"|"startupClass"|
      "genericName"|"keywords", terminalOnly: true for @t}`;
    - otherwise plain apps search.
  - Else legacy isleap prefixes (`Config.launcher.prefixes.calc`, default `=`;
    `Config.launcher.prefixes.emoji`, default `:`) → calc/emoji modes (skip if
    prefix empty).
  - Existing wallpaper queries `:w` / `wall` (must be exact/space-bounded as
    today) → `{mode: "wallpaper", query: rest}`.
  - Empty prefix characters disable that mode.
  - Chip selection narrows the mode when no prefix is active: `Apps` → app
    search, `Actions` → action search, `Clipboard` → clipboard search,
    `Wallpapers` → wallpaper grid, `All` → normal auto mode.
- Mode precedence: explicit prefix subcommand/legacy prefix > chip > auto.
- Clicking a chip is authoritative: if the current search text starts with an
  explicit prefix/subcommand/field prefix that conflicts with the clicked chip
  (or is any prefix mode when switching chips), clear the search text first so
  the chip's results are shown; plain query text (no prefix) is preserved and
  reused by Apps/Actions/Clipboard/Wallpapers chips (existing `:w`/`wall`
  clearing behaviour generalised). Clicking `All` also clears any prefix.

### 3. Search matching, apps, favourites and frequency

`quickshell/services/LauncherSearch.js` also provides:

- `regexify(pattern)` and `matchesRegexList(value, patterns)` implementing
  Caelestia anchoring (`^...$` verbatim; otherwise escape + `^...$`).
- `scoreText(haystack, query, fuzzy)`:
  - empty query → 0 (eligible);
  - non-fuzzy: case-insensitive contiguous substring (all whitespace tokens
    must appear);
  - fuzzy: bundle's ordered-subsequence/prefix scoring; prefix > substring >
    subsequence; stable tie-breaker by shorter selector.
- Result sorting: score desc, then shorter selector, then app order
  (favourites → frequency desc → name).
- App entry model (`Apps.qml` refactor):
  - filter out entries whose id matches `Config.launcher.hiddenApps`;
  - mark `favourite` via `Config.launcher.favouriteApps`;
  - merge launch frequencies from state;
  - `search(text, limit, config)` computes selector/weights:
    - normal: name only, weight 1;
    - `@i`: id 0.9 + name 0.1; `@c`: categories 0.9 + name 0.1; `@d`:
      comment 0.9 + name 0.1; `@e`: execString 0.9 + name 0.1; `@w`:
      startupClass 0.9 + name 0.1; `@g`: genericName 0.9 + name 0.1; `@k`:
      keywords 0.9 + name 0.1; `@t`: name search filtered to `runInTerminal`.
    - matches Caelestia key sets; non-fuzzy searches selector string
      (`keys.join`), fuzzy scores weighted keys.
  - `useFuzzy.apps` selects scoring; `favouriteApps`/`hiddenApps` changes
    apply live.
- New `quickshell/services/LauncherState.qml`: reads/writes
  `~/.local/state/isleap-shell/launcher.json` (`{ "frequencies": { appId: n } }`)
  using `FileView` with `watchChanges`; `increment(appId)` updates in memory
  and writes; tolerates missing/corrupt file.
- App activation:
  - Increment frequency on launch.
  - If `entry.runInTerminal`: run `[...Config.general.apps.terminal, "-e",
    ...entry.command]` with `workingDirectory` (or the wrapper script from
    `scripts/wrap_term_launch.sh`; choose and verify `foot -e` accepts
    command arguments) — design: use `Quickshell.execDetached({command:
    [...terminal, "-e", ...entry.command], workingDirectory})`.
  - Else `entry.execute()`.
  - Close launcher on success; keep `Result` object shape extended:
    `{kind, id, name, description, icon, iconImage, emoji, copyText,
    payload, favourite, subtitle, action...}` consumed by row delegates.
- Emoji search keeps the built-in list and `:` prefix (isleap extension),
  using the same matcher.

### 4. Actions

- Introduce action model and provider (`quickshell/services/LauncherActions.qml`
  or fold into `Apps.qml`; keep files ≤300):
  - Active list: if `Config.launcher.actions` is non-empty, use its entries
    as-is (Caelestia semantics); if empty, use the built-in table below.
  - Built-in table (stable ids; Caelestia defaults adapted to isleap
    equivalents so every command works here):
    - `default:calc` — Calculator, `calculate`, "Do simple maths equations
      (powered by Qalc)", `["autocomplete","calc"]`
    - `default:scheme` — Scheme, `palette`, "Change the current colour
      scheme", `["autocomplete","scheme"]`
    - `default:wallpaper` — Wallpaper, `image`, "Change the current
      wallpaper", `["autocomplete","wallpaper"]`
    - `default:variant` — Variant, `colors`, "Change the current scheme
      variant", `["autocomplete","variant"]`
    - `default:random` — Random, `casino`, "Switch to a random wallpaper",
      `[Cli.runner, "wallpaper", "-r"]`
    - `default:light` / `default:dark` — Light / Dark, `light_mode` /
      `dark_mode`, "Change the scheme to light/dark mode",
      `["setMode","light"|"dark"]`
    - `default:shutdown` — Shutdown, `power_settings_new`, "Shutdown the
      system", `["poweroff"]`, dangerous
    - `default:reboot` — Reboot, `cached`, "Reboot the system", `["reboot"]`,
      dangerous
    - `default:logout` — Logout, `exit_to_app`, "Log out of the current
      session", `["logout"]`, dangerous
    - `default:lock` — Lock, `lock`, "Lock the current session",
      `[Cli.runner, "lock"]` (isleap lock command; Caelestia used
      `loginctl lock-session`)
    - `default:sleep` — Sleep, `bedtime`, "Suspend then hibernate",
      `["suspendThenHibernate"]`
    - `default:settings` — Settings, `settings`, "Configure the shell",
      `[Cli.runner, "shell", "settings", "open"]` (isleap Settings window;
      Caelestia used `caelestia shell nexus open`)
    - `isleap:controlcenter` — Control Center, `tune`, "Toggle the control
      center drawer", `["qs","ipc","call","drawers","toggle","controlcenter"]`
    - `isleap:files` — Files, `folder`, "Open a new file manager window",
      `["qs","ipc","call","files","launch"]`
    - `isleap:reload-hyprland` — Reload Hyprland, `refresh`, "Reload the
      Hyprland configuration", `["hyprctl","reload"]`
    The old isleap Lock/Suspend/Logout/Reboot/Power Off built-ins are
    replaced by the Caelestia-derived entries above (no duplicate rows);
    `Action` names/icons/descriptions/commands/dangerous come from this table
    or from config entries.
  - Each config entry: `{enabled, name, icon, description, command, dangerous}`
    with defaults (`enabled` true, `dangerous` false, icon `help_outline`,
    name fallback "Unnamed"). Filter disabled; filter dangerous unless
    `enableDangerousActions`. Config entry id is `custom:<index>` (stable
    within the list position) for keys/tests.
- `executeAction(action, launcher)`:
  - `autocomplete <sub>`: set search text to `${actionPrefix}${sub} ` and keep
    launcher open/focus; valid subs: calc, scheme, variant, wallpaper.
  - `setMode <mode>`: close launcher and call `DarkMode.setDark(mode === "dark")`.
  - otherwise close launcher; `SessionManager.exec(command)` if it returns
    true, else `Quickshell.execDetached(command)`.
- Action row: 44 px circle icon (`surface_container_high`), name 16/medium,
  description 13/secondary in `outline`/`on_surface_variant`, Enter hint when
  selected; matches isleap row layout.
- `useFuzzy.actions` controls action filtering (`name+description+command`).
- Action icons Material Symbols ligatures (e.g. `calculate`, `palette`,
  `image`, `colors`, `casino`, `light_mode`, `dark_mode`,
  `power_settings_new`, `cached`, `exit_to_app`, `lock`, `bedtime`,
  `settings`, `tune`, `folder`, `refresh`).

### 5. Calculator (`>calc` and `=`)

- New `quickshell/services/Qalculate.qml`:
  - Properties: `available` (probe `command -v qalc`), `expression`,
    `result`, `rawResult`, `error`, `pending`.
  - `evaluate(expression)`: debounce ~150 ms; run
    `["qalc", "-t", "-set", "unicode off", expression]` via `Process` (live
    replacement of previous process: kill/replace if running; guard stale
    output with request id); parse trimmed stdout/stderr; detect errors when
    exit != 0 or output contains `"error"`/`"warning"`; strip trailing
    separators; expose display/raw result. Empty expression clears.
  - If `qalc` unavailable, callers fall back to `Calc.evaluate/format`.
- `>calc ` result row: function icon, expression/result text (elided; error
  color when error; "Calculating..." while pending; placeholder "Type an
  expression to calculate" when empty), tertiary pill "Open in calculator"
  with `open_in_new` icon (hover expands label) that launches
  `[...Config.general.apps.terminal, "-e", "fish", "-C", "exec qalc -i
  '<expression>'"]` (properly shell-quoted) and closes launcher; clicking the
  row copies `rawResult` to clipboard (`Quickshell.clipboardText`) and closes.
- Existing `=` prefix returns the same result rows (one row) using Qalculate
  when available else local Calc parser (existing tests stay green).
- APPS: `Apps.resultsFor` calls removal/redirection; calculator lives in
  launcher provider returning `{kind:"calc", ...}`.

### 6. Scheme and variant pickers (`>scheme`, `>variant`)

- New `quickshell/services/Schemes.qml`:
  - `refresh()` runs `Cli.runner scheme list` (JSON parse via pure helper in
    `SchemeParse.js` with tests), building entries `{name, flavour, colours}`
    sorted by `name + flavour`; `refreshCurrent()` runs
    `Cli.runner scheme get -n -f -v` and stores current name/flavour/variant.
  - Both commands prefixed with `qalc`-free no; uses `CommandProcess`/Process;
    failures leave current list/cache intact and set `error`.
  - `search(query, fuzzy)` matches `name flavour` (fuzzy weights .9/.1);
    `variants` is the static nine-variant list matching Caelestia (vibrant,
    tonalspot, expressive, fidelity, content, fruitsalad, rainbow, neutral,
    monochrome with icons/names/descriptions), searched by name with
    `useFuzzy.variants`.
  - `applyScheme(entry)` closes launcher and execs
    `[Cli.runner, "scheme", "set", "-n", name, "-f", flavour]`;
    `applyVariant(variant)` execs `[Cli.runner, "scheme", "set", "-v", variant]`.
  - Refresh on entering the mode and when Config appearance changes externally.
- Rows: scheme shows two-tone swatch (surface circle with primary half, border
  `outline` at 50% alpha), flavour as title/name as subtitle, check icon when
  current; variant shows Material icon, name + description, check icon when
  current. Enter applies and closes. Empty state "No results" with the usual
  icon. Graceful failure text if CLI missing/errors.

### 7. Clipboard chip

- New `quickshell/services/Clipboard.qml` with pure `ClipboardParse.js`:
  - Probe `command -v cliphist` (and `wl-copy` for copying); `available`.
  - `refresh()` runs `cliphist list`; parse each line `id\tpreview` into
    `{id, preview, line}`; keep order newest first; ignore empty/blank ids;
    handle multi-line previews safely (cliphist list is one line per entry).
  - `search(query, fuzzy)` filters preview text using the shared matcher;
    `useFuzzy` has no dedicated clipboard key → use substring matching.
  - `copy(entry)` runs `cliphist decode <id>` piped to `wl-copy` (id validated
    numeric; command `["sh","-c", "cliphist decode " + id + " | wl-copy"]`);
    then closes launcher.
  - `remove(entry)` runs `sh -c` with the list line safely shell-quoted
    (`printf '%s' <quoted> | cliphist delete`), then refreshes.
  - Unavailable state: chip still visible; clipboard mode shows "Clipboard
    history unavailable" (no cliphist).
- Clipboard row: clipboard icon circle, preview text (single/elided multi-line
  normalized), subtitle "Clipboard"; selected Enter copies; trailing delete
  icon button deletes without closing. Refresh on mode entry/launcher open.

### 8. Wallpaper mode

- All entry points converge on `WallpaperGrid`:
  - `>wallpaper <query>` (requires the trailing space; autocomplete
    action sets `>wallpaper `) → wallpaper mode with query;
  - `:w` / `wall <query>` (existing) → wallpaper mode;
  - Wallpapers chip → wallpaper mode with current search text;
  - "Wallpaper" default action → autocomplete fills `>wallpaper `.
- Keep grid geometry/config (`wallpapers.columns`, `rows`, `aspect`,
  `showPalettePreview`, `dir`), Random card, palette previews, check badge,
  2D arrow navigation, Enter applies via `Wallpapers.apply` (already triggers
  awww + scheme pipeline), close launcher.
- Initial selection: if query empty, select the current wallpaper entry when
  present (else Random/first); scroll it into view.
- `useFuzzy.wallpapers` controls wallpaper query matching (substring vs fuzzy).

### 9. UI details and keyboard

- Row height 64 px, icon circle 44 px, title 16 px medium, subtitle 13 px,
  selected row `secondary_container` + Enter hint pill (isleap spec).
- Result mode switch (apps/actions/calc/scheme/variant/clipboard) animates
  list opacity/scale (200 ms effects) and animates container height via
  existing drawer behaviors; wallpaper grid fades in/out as today.
- Empty states: per-mode icon (`manage_search`, wallpaper icon, clipboard
  icon) + Caelestia text ("No results" / "Try searching for something else",
  "No wallpapers found" + folder hint, clipboard unavailable).
- Keyboard:
  - Up/Down, Enter, Esc close as today; 2D arrows + Enter in wallpaper grid;
  - `Config.launcher.vimKeybinds`: Ctrl+J/Ctrl+N down, Ctrl+K/Ctrl+P up,
    Tab/Shift+Tab move selection in result list (and 2D in grid? Caelestia Tab
    moves current index; keep wallpaper grid arrows); when disabled, Tab /
    Shift+Tab cycle chips as isleap today;
  - Escape closes launcher (except maybe closes subcommand? keep closes);
  - Left/Right in list unused except wallpaper grid.
- Search field placeholder adapts (normal: hint for `>`/`=`/`:`/`:w`, actions:
  `Type ">" for commands` plus search hint, submodes: mode-specific); add a
  clear button (MaterialIcon `clear`) shown when text non-empty, clickable.

### 10. Files and interfaces (indicative)

```
quickshell/services/LauncherSearch.js   (pragma library: query parse, match, regex rules, sort, commands)
quickshell/services/ClipboardParse.js   (cliphist list/line shell-quote parsing)
quickshell/services/SchemeParse.js      (scheme list/get parse)
quickshell/services/QalcParse.js        (qalc output/error detection)
quickshell/services/LauncherState.qml   (launcher.json frequency persistence)
quickshell/services/Qalculate.qml       (async qalc)
quickshell/services/Clipboard.qml       (cliphist state/actions)
quickshell/services/Schemes.qml         (scheme/variant data/actions)
quickshell/services/Apps.qml            (refactor to use helpers; app search/launch)
quickshell/modules/drawers/Launcher.qml
quickshell/modules/drawers/launcher/LauncherResults.qml
quickshell/modules/drawers/launcher/LauncherRows.qml
quickshell/modules/drawers/launcher/LauncherChips.qml
quickshell/modules/drawers/launcher/LauncherSearchField.qml
quickshell/modules/drawers/WallpaperGrid.qml (extend)
quickshell/services/Drawers.qml, modules/frame/Frame.qml or DrawerHost.qml (enabled/hover/drag)
```

`Config.qml` already has all keys; no keys added/renamed. `maxResults` stays
the row-count key.

### 11. Tests and verification

Pure JS Node tests (`tests/js/`):
- `launcher-search.test.mjs`: query parse precedence (action prefix, sub
  commands, special prefixes, legacy `=`/`:`/`:w`/`wall`, chips, empty
  prefixes), substring vs fuzzy matching, regex anchoring rules, favourite/
  hidden matching, sort order (favourites/frequency/name), action filtering
  (enabled/dangerous) and default action command mapping, clipboard/clipboard
  search/shell-quote, scheme list/get/variant parsing, qalc error detection,
  run-in-terminal command builder.
- Extend `file-size.test.mjs` with new launcher/service/component files.
Shell verification:
- `tests/qml-smoke.sh`, `tests/popouts-smoke.sh` stay clean.
- New/extended `tests/launcher-smoke.sh` (run-shell): open launcher via IPC,
  check `drawers isOpen launcher`; exercise IPC open/close while disabled? (do
  not mutate user config; test via helper pure tests) and smoke typing is not
  IPC-accessible; at minimum open/close via IPC and ensure clean logs on fresh
  startup with new services (Qalculate/Clipboard/Schemes probes don't log
  warnings when tools exist/missing).
- Manual checks on live shell: each prefix/subcommand, @ fields, fuzzy
  toggles, favourite/hidden, action execution, calculator copy/open, scheme/
  variant apply, clipboard copy/delete, `>wallpaper`/`:w`/chip grid, hover/drag
  opening, vim keys, empty states.

## Builder latitude / settled calls

- User confirmed: one grid for all wallpaper entry points; implement clipboard
  history now; built-in Caelestia defaults + isleap actions when
  `Config.launcher.actions` is empty, configured list used as-is when non-empty;
  keep `maxResults` as `maxShown`.
- Built-in action commands are adapted to isleap equivalents (Lock via
  `isleap lock`, Settings via `isleap shell settings open`) and replace the old
  isleap duplicate session actions; table above is the contract.
- Launcher hover/drag sensor is disabled when the bar occupies the bottom
  edge; drag gestures are exclusive with `showOnHover` and limited to the
  bottom frame strip (never over launcher content).
- Chip clicks clear conflicting explicit prefixes from the search text before
  filtering.
- Exact qalc flag/output handling and cliphist quoting live in pure helpers
  with tests; fall back gracefully if a tool is unavailable.
- Settings UI for the new keys remains for the Settings/Nexus slice.
