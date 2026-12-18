.pragma library

// Cross-page search index. Each entry maps a control to its settings page.
var entries = [
    { page: "appearance", title: "User icon", description: "Choose an image shown in the control center header", keywords: "user avatar profile icon image account person face control center" },
    { page: "appearance", title: "Scheme", description: "Dynamic wallpaper scheme or a named preset", keywords: "scheme theme preset named dynamic wallpaper caelestia catppuccin dracula everforest gruvbox nord rosepine tokyonight cli" },
    { page: "appearance", title: "Scheme flavour", description: "Flavour variant of the selected scheme", keywords: "scheme flavour flavor catppuccin mocha latte frappe macchiato gruvbox hard medium soft rosepine dawn main moon everforest" },
    { page: "appearance", title: "Mode", description: "Dark or light mode available for the selected scheme", keywords: "dark light mode theme appearance scheme" },
    { page: "appearance", title: "Dynamic style", description: "Matugen palette variant for the dynamic wallpaper scheme", keywords: "scheme dynamic style variant tonal spot vibrant expressive fidelity content neutral monochrome rainbow fruit salad smart matugen" },
    { page: "appearance", title: "Contrast", description: "Boost or soften dynamic colour separation", keywords: "contrast color palette dynamic" },
    { page: "appearance", title: "Palette preview", description: "Live Material color role swatches", keywords: "palette preview swatch colors roles" },
    { page: "appearance", title: "Quickshell theming", description: "Apply generated palette to the shell", keywords: "quickshell shell theming colors" },
    { page: "appearance", title: "Hyprland theming", description: "Generated window border colors", keywords: "hyprland border theming" },
    { page: "appearance", title: "Kitty theming", description: "Generated terminal color palette", keywords: "kitty terminal theming colors" },
    { page: "appearance", title: "Starship theming", description: "Generated prompt palette", keywords: "starship prompt theming colors" },
    { page: "appearance", title: "GTK / Qt theming", description: "Application theme colors and KDE scheme", keywords: "gtk qt kde dolphin theming colors" },
    { page: "appearance", title: "btop theming", description: "System monitor theme", keywords: "btop system monitor theming" },
    { page: "appearance", title: "Unsupported appearance keys", description: "Transparency and custom seed are not implemented or exposed in isleap", keywords: "appearance transparency custom seed customSeed unsupported not implemented not exposed" },

    { page: "bar", title: "Bar edge", description: "Move the bar to left, top, right or bottom", keywords: "edge left top right bottom position bar preview per monitor" },
    { page: "bar", title: "Bar thickness", description: "Width of the bar strip on its edge", keywords: "thickness width size bar per monitor" },
    { page: "bar", title: "Frame thickness", description: "Border around the desktop on other edges", keywords: "frame border thickness size per monitor" },
    { page: "bar", title: "Frame radius", description: "Corner radius of the desktop cutout inside the frame", keywords: "frame radius corner rounding cutout inner screen size appearance.frameRadius per monitor" },
    { page: "bar", title: "Bar scope", description: "Edit bar edge, frame sizes, modules, workspaces and popouts globally or per monitor with the scope selector", keywords: "bar scope global per monitor per-monitor override reset monitor appearance.frameRadius" },
    { page: "bar", title: "Persistent", description: "Keep the bar visible at all times or auto-hide it", keywords: "persistent auto hide autohide reveal bar behaviour" },
    { page: "bar", title: "Show on hover", description: "Reveal an auto-hidden bar when touching its edge", keywords: "show on hover reveal auto hide bar behaviour" },
    { page: "bar", title: "Drag threshold", description: "Pixels dragged from the edge before the bar reveals", keywords: "drag threshold pixels reveal auto hide bar behaviour" },
    { page: "bar", title: "Modules", description: "Toggle and reorder bar modules", keywords: "modules launcher workspaces active window spacer system tray tray icons status clock power reorder toggle entries" },
    { page: "bar", title: "Workspace style", description: "Material shapes, dots or numbers workspace indicators", keywords: "workspace style shapes pills dots numbers material capsule display" },
    { page: "bar", title: "Workspace count", description: "Number of workspace slots shown", keywords: "workspace count number slots shown" },
    { page: "bar", title: "Active indicator", description: "Show or hide the moving active workspace highlight", keywords: "workspace active indicator highlight" },
    { page: "bar", title: "Active trail", description: "Fading trail behind the moving workspace indicator", keywords: "workspace active trail animation highlight" },
    { page: "bar", title: "Occupied background", description: "Subtle background behind occupied workspaces", keywords: "workspace occupied background bg" },
    { page: "bar", title: "Show unoccupied", description: "Show empty workspace slots or only active and occupied ones", keywords: "workspace unoccupied hidden empty slots" },
    { page: "bar", title: "Per monitor workspaces", description: "Count workspace windows on the hosting monitor only", keywords: "workspace per monitor display" },
    { page: "bar", title: "Workspace window icons", description: "Show app icons of open windows on each workspace", keywords: "workspace show windows icons apps occupied" },
    { page: "bar", title: "Max window icons", description: "Maximum app icons shown per workspace", keywords: "workspace max window icons limit" },
    { page: "bar", title: "Active window title", description: "Show the focused window title beside the app icon", keywords: "active window title show app icon" },
    { page: "bar", title: "Active window show on hover", description: "Only expand the active window title on hover", keywords: "active window show on hover title" },
    { page: "bar", title: "Active window compact", description: "Shorten window titles after the separator", keywords: "active window compact title shorten" },
    { page: "bar", title: "Active window inverted", description: "Swap title and icon order or rotate the other way", keywords: "active window inverted rotate swap order" },
    { page: "bar", title: "Tray background", description: "Draw a rounded capsule behind tray icons", keywords: "tray background capsule icons system tray" },
    { page: "bar", title: "Tray recolour icons", description: "Tint tray icons with the theme primary colour", keywords: "tray recolour recolor icons tint colour theme" },
    { page: "bar", title: "Tray compact", description: "Collapse tray icons into an expand button on hover", keywords: "tray compact collapse expand button hover" },
    { page: "bar", title: "Clock format", description: "24-hour, 12-hour or date clock", keywords: "clock format time 24h 12h date" },
    { page: "bar", title: "Show date", description: "Show a short date next to the clock", keywords: "clock date show" },
    { page: "bar", title: "Clock seconds", description: "Show seconds on the bar clock", keywords: "clock seconds time" },
    { page: "bar", title: "Clock icon", description: "Show a calendar icon with the bar clock", keywords: "clock icon calendar" },
    { page: "bar", title: "Clock background", description: "Draw a rounded pill background behind the clock", keywords: "clock background pill capsule" },
    { page: "bar", title: "Show windows on special workspaces", description: "Show open-window app icons on active special workspaces", keywords: "bar workspaces special workspace show windows icons app icons showWindowsOnSpecialWorkspaces per monitor" },
    { page: "bar", title: "Status icons", description: "Toggle and reorder status capsule indicators", keywords: "status icons network bluetooth audio speakers microphone battery lock keys keyboard layout lockStatus kbLayout reorder per monitor" },
    { page: "bar", title: "Scroll actions", description: "Wheel over the bar to switch workspaces, volume and brightness", keywords: "scroll wheel workspaces volume brightness bar actions per monitor" },
    { page: "bar", title: "Active window popout", description: "Open the floating window info popout when clicking the active window module", keywords: "bar popouts popout popup active window popout activeWindow window info preview click per monitor" },
    { page: "bar", title: "Tray popout", description: "Open the tray menu popout from tray right clicks or menu-only icons", keywords: "bar popouts popout popup tray tray popout traymenu system tray menu right click per monitor" },
    { page: "bar", title: "Status icon popouts", description: "Open network, Bluetooth, audio, battery, lock key and keyboard layout popouts from status icons", keywords: "bar popouts popout popup status icon popouts statusIcons network bluetooth audio microphone battery lock keys keyboard layout click per monitor" },
    { page: "bar", title: "Workspace display type", description: "Shapes, icons or text workspace display for the active scope", keywords: "workspace display type displayType shapes icons text legacy workspaceStyle dots numbers per monitor" },
    { page: "bar", title: "Special workspace display type", description: "Shapes, icons or text display for special workspaces", keywords: "special workspace display type specialDisplayType shapes icons text per monitor" },
    { page: "bar", title: "Workspace labels", description: "Custom workspace, occupied and active label text", keywords: "workspace label labels occupiedLabel activeLabel custom text name per monitor" },
    { page: "bar", title: "Workspace capitalisation", description: "Preserve, uppercase or lowercase workspace names", keywords: "workspace capitalisation capitalization case upper lower preserve text per monitor" },
    { page: "bar", title: "Ignored window tags", description: "Window tags excluded from workspace windows; trailing * is ignored while matching", keywords: "workspace ignored tags ignoredTags window tags filter exclude global" },
    { page: "bar", title: "Workspace icon rules", description: "Name, regex, flags and icon rules for workspaces, special workspaces and window app ids", keywords: "workspace icon rules workspaceIcons specialWorkspaceIcons windowIcons icon rule regex flags exact match global" },
    { page: "bar", title: "Tray icon substitutions", description: "Override tray item icons by id with an icon name or image path; image wins over icon", keywords: "tray icon substitutions iconSubs replace override image path id tray icons global" },
    { page: "bar", title: "Hidden tray icons", description: "Tray item ids hidden from the bar tray and tray popout", keywords: "tray hidden icons hiddenIcons hide exclude ids global" },

    { page: "monitors", title: "Monitor arrangement", description: "Drag monitors to arrange them and pick the main monitor", keywords: "monitors displays screen arrangement position layout drag main extend mirror" },
    { page: "monitors", title: "Resolution and refresh rate", description: "Choose resolution and refresh rate per monitor", keywords: "monitors resolution refresh rate mode display hz" },
    { page: "monitors", title: "Scale and orientation", description: "Scale, rotation and flipped orientation", keywords: "monitors scale hidpi rotation transform flip orientation" },
    { page: "monitors", title: "VRR and mirroring", description: "Variable refresh rate and mirror another display", keywords: "monitors vrr mirror display variable refresh" },
    { page: "monitors", title: "Monitor enabled and screen", description: "Disable a monitor or toggle its screen (DPMS)", keywords: "monitors disabled enable power screen dpms" },
    { page: "monitors", title: "Identify monitor", description: "Show the monitor name on screen for a few seconds", keywords: "monitors identify label name" },
    { page: "monitors", title: "Monitor bar visibility", description: "Choose which monitors show the bar", keywords: "monitors bar visibility hide show" },
    { page: "monitors", title: "Popup monitor", description: "Open shell popups on focused or main monitor", keywords: "monitors popups launcher control center main focused" },
    { page: "monitors", title: "Monitor advanced color", description: "Bit depth, color management, HDR brightness and ICC profile", keywords: "monitors advanced hdr color management bit depth icc srgb wide gamut" },

    { page: "drawers", title: "Drawer scope", description: "Edit drawer hover behaviour and widths globally or per monitor with the scope selector", keywords: "drawers scope global per monitor per-monitor override reset monitor" },
    { page: "drawers", title: "Open on hover", description: "Open drawers when hovering bar controls on this monitor", keywords: "drawer hover open per monitor scope" },
    { page: "drawers", title: "Hover delay", description: "Delay before hover opens a drawer on this monitor", keywords: "hover delay timeout drawer per monitor scope" },
    { page: "drawers", title: "Launcher width", description: "Maximum width of the bottom launcher on this monitor", keywords: "launcher width drawer size per monitor scope" },
    { page: "drawers", title: "Control center width", description: "Width of the right control center on this monitor", keywords: "control center width drawer size per monitor scope" },

    { page: "sidebar", title: "Sidebar enabled", description: "Enable the notification sidebar drawer", keywords: "sidebar drawer enabled notifications" },
    { page: "sidebar", title: "Sidebar hover", description: "Open the sidebar on hover with edge strip height and drag distance", keywords: "sidebar hover show on hover threshold hover strip height drag threshold" },
    { page: "sidebar", title: "Sidebar empty state", description: "Image shown when the notification sidebar has no items", keywords: "sidebar empty state noNotifsPic image picture notification artwork" },

    { page: "utilities", title: "Utilities panel", description: "Enable the utilities panel, show it on hover and set the maximum status toasts", keywords: "utilities panel drawer enabled show on hover max toasts cards per monitor" },
    { page: "utilities", title: "Utility cards", description: "Show or hide the keep awake, recorder and quick toggle cards", keywords: "utilities cards keep awake recorder quick toggles show hide" },
    { page: "utilities", title: "Quick toggles", description: "Enable, disable and reorder quick toggles in the utilities panel", keywords: "quick toggles order reorder wifi bluetooth microphone mic settings game mode wallpaper playback dnd do not disturb vpn" },
    { page: "utilities", title: "Status toasts", description: "Global fullscreen behaviour and event flags for status toasts", keywords: "status toasts global fullscreen off important all config loaded charging changed game mode dnd audio output input caps lock num lock keyboard layout limit vpn changed now playing" },
    { page: "utilities", title: "VPN", description: "Global VPN enable switch, selected provider and provider profiles with interfaces and connect and disconnect commands", keywords: "vpn provider providers wireguard warp netbird tailscale profile interface connect disconnect command tokens global quick toggle" },
    { page: "utilities", title: "Game mode options", description: "Global Hyprland option overrides applied by GameMode", keywords: "game mode gamemode hyprland options overrides map animations blur gaps rounding border tearing shadows values global" },

    { page: "osd", title: "OSD enabled", description: "Enable the on-screen display for volume and brightness changes", keywords: "osd on screen display enabled volume brightness" },
    { page: "osd", title: "OSD hide delay", description: "Milliseconds before the OSD hides itself", keywords: "osd hide delay timeout milliseconds" },
    { page: "osd", title: "OSD indicators", description: "Brightness and microphone indicators with show on hover", keywords: "osd brightness microphone indicators show on hover" },

    { page: "dashboard", title: "Dashboard enabled", description: "Enable the top-edge dashboard drawer", keywords: "dashboard enabled drawer top per monitor" },
    { page: "dashboard", title: "Dashboard open on hover", description: "Open the dashboard when hovering the top frame edge", keywords: "dashboard hover open top edge openOnHover per monitor" },
    { page: "dashboard", title: "Dashboard show on hover", description: "Reveal the dashboard when hovering its edge of the frame", keywords: "dashboard show on hover showOnHover reveal hover top edge per monitor" },
    { page: "dashboard", title: "Dashboard drag threshold", description: "Pixels dragged from the top edge before the dashboard opens or closes", keywords: "dashboard drag threshold dragThreshold pixels gesture top edge per monitor" },
    { page: "dashboard", title: "Dashboard scope", description: "Edit dashboard tabs and behaviour globally or per monitor with the scope selector", keywords: "dashboard scope global per monitor per-monitor tabs behaviour behavior override reset monitor" },
    { page: "dashboard", title: "Dashboard tabs", description: "Show or hide Dashboard, Media, Performance and Weather tabs", keywords: "dashboard tabs dashboard media performance weather show hide showDashboard showMedia showPerformance showWeather per monitor" },
    { page: "dashboard", title: "Clock seconds", description: "Show seconds on the main tab folding clock", keywords: "dashboard clock seconds time main tab showClockSeconds" },
    { page: "dashboard", title: "Media update interval", description: "How often media playback position refreshes while playing", keywords: "dashboard media update interval mediaUpdateInterval polling milliseconds playback position global" },
    { page: "dashboard", title: "Weather location", description: "City name or coordinates for the weather card", keywords: "dashboard weather city location latitude longitude lat lon coordinates geocoding open-meteo global" },
    { page: "dashboard", title: "Weather location override", description: "Global location that takes precedence over the dashboard city and coordinates", keywords: "dashboard weather location override weatherLocation precedence city coordinates lat lon empty fallback global" },
    { page: "dashboard", title: "Weather units", description: "Metric or imperial temperature units", keywords: "dashboard weather units metric imperial celsius fahrenheit temperature global" },
    { page: "dashboard", title: "Weather refresh interval", description: "How often the Open-Meteo forecast refreshes", keywords: "dashboard weather refresh interval minutes forecast global" },
    { page: "dashboard", title: "Weather enabled", description: "Show the weather card on the dashboard", keywords: "dashboard weather enabled card forecast global" },
    { page: "dashboard", title: "Resource poll interval", description: "How often CPU, GPU and RAM are sampled", keywords: "dashboard resources interval poll sampling cpu gpu ram intervalMs global" },
    { page: "dashboard", title: "Resource rings", description: "Choose CPU, RAM and storage ring gauges", keywords: "dashboard resources rings chips cpu ram storage disk memory show per monitor" },
    { page: "dashboard", title: "Resource sparklines", description: "Show mini trend sparklines for resource cards", keywords: "dashboard resources sparklines trend graph mini per monitor" },
    { page: "dashboard", title: "Compact bar resources module", description: "Show CPU and RAM rings on the bar", keywords: "dashboard resources bar module barModule ring cpu ram per monitor" },
    { page: "dashboard", title: "Performance widgets", description: "Toggle CPU, GPU, memory, storage, network and battery cards", keywords: "dashboard performance widgets cpu gpu memory storage network battery cards per monitor" },
    { page: "dashboard", title: "Media GIF", description: "Animated GIF shown on the dashboard media card; empty hides it", keywords: "dashboard media gif mediaGif path image animation mini card per monitor" },
    { page: "dashboard", title: "Media GIF speed adjustment", description: "Divides the beat tracker BPM to set the dashboard GIF pulse speed", keywords: "dashboard media gif speed adjustment mediaGifSpeedAdjustment beat bpm pulse divisor per monitor" },

    { page: "launcher", title: "Launcher enabled", description: "Enable or disable the launcher drawer on this monitor", keywords: "launcher enabled disable toggle drawer opening per monitor" },
    { page: "launcher", title: "Show on hover", description: "Open the launcher when hovering its edge of the frame", keywords: "launcher show on hover showOnHover reveal edge drawer per monitor" },
    { page: "launcher", title: "Drag threshold", description: "Pixels dragged from the edge before the launcher opens", keywords: "launcher drag threshold dragThreshold pixels edge reveal gesture per monitor" },
    { page: "launcher", title: "Vim keybinds", description: "Use vim-style navigation keys inside the launcher", keywords: "launcher vim keybinds vimKeybinds keyboard navigation ctrl j k" },
    { page: "launcher", title: "Special prefix", description: "Prefix character for advanced app search fields", keywords: "launcher special prefix specialPrefix app search fields filter" },
    { page: "launcher", title: "Dangerous actions", description: "Allow shell actions that can shut down or change the system", keywords: "launcher dangerous actions enableDangerousActions confirm safety" },
    { page: "launcher", title: "Favourite apps", description: "Apps pinned to the top of launcher results", keywords: "launcher favourite favorites favouriteApps pinned apps list" },
    { page: "launcher", title: "Hidden apps", description: "Apps excluded from launcher results", keywords: "launcher hidden apps hiddenApps exclude ignore list" },
    { page: "launcher", title: "Fuzzy search", description: "Fuzzy match apps, actions, schemes, variants and wallpapers", keywords: "launcher fuzzy search matching useFuzzy apps actions schemes variants wallpapers" },
    { page: "launcher", title: "Maximum results", description: "Number of launcher result rows", keywords: "launcher results max rows limit" },
    { page: "launcher", title: "Filter chips", description: "Show launcher category chips", keywords: "launcher chips categories filter" },
    { page: "launcher", title: "Actions prefix", description: "Prefix character for shell actions", keywords: "launcher prefix actions" },
    { page: "launcher", title: "Calculator prefix", description: "Prefix character for math evaluation", keywords: "launcher prefix calculator calc math" },
    { page: "launcher", title: "Emoji prefix", description: "Prefix character for emoji search", keywords: "launcher prefix emoji" },
    { page: "launcher", title: "Wallpaper folder", description: "Folder browsed by the launcher wallpaper grid", keywords: "launcher wallpapers folder directory grid picker :w wall" },
    { page: "launcher", title: "Wallpaper grid size", description: "Columns, visible rows and card aspect", keywords: "launcher wallpapers grid columns rows aspect cards thumbnails" },
    { page: "launcher", title: "Wallpaper palette preview", description: "Show Matugen palette swatches on hover", keywords: "launcher wallpapers palette preview colors matugen" },
    { page: "launcher", title: "Launcher actions", description: "Add, edit, remove or reset custom shell actions; command tokens are the source of truth", keywords: "launcher actions custom action shell actions command argv tokens enabled dangerous autocomplete setMode light dark reset defaults" },
    { page: "launcher", title: "Action autocomplete", description: "Autocomplete dropdown writes [\"autocomplete\", mode] command tokens for calculator, scheme, variant or wallpaper", keywords: "launcher action custom action autocomplete command tokens calc scheme variant wallpaper mode" },
    { page: "launcher", title: "Action setMode", description: "Set mode dropdown writes [\"setMode\", light|dark] command tokens to switch the theme when an action runs", keywords: "launcher action custom action setMode set mode command tokens light dark theme switch" },

    { page: "files", title: "Start folder", description: "Folder new file manager windows open in", keywords: "file manager files start folder directory home startup browse" },
    { page: "files", title: "Default view", description: "List rows or grid cards in the file manager", keywords: "file manager files view list grid layout cards" },
    { page: "files", title: "Show hidden files", description: "Include dotfiles and hidden folders in listings", keywords: "file manager files hidden dotfiles visibility show hide" },
    { page: "files", title: "Preview panel", description: "Show file details and quick look on the right", keywords: "file manager files preview panel details quick look sidebar" },
    { page: "files", title: "Sort by", description: "Order files by name, size or modified date", keywords: "file manager files sort order name size modified date" },
    { page: "files", title: "Descending order", description: "Reverse the file sort order", keywords: "file manager files sort descending reverse ascending" },
    { page: "files", title: "Shortcuts", description: "Keyboard shortcuts inside file manager windows", keywords: "file manager files shortcuts keys super e ctrl f f2 rename new folder delete trash" },

    { page: "notifications", title: "Toast position", description: "Corner where notification toasts appear", keywords: "toast notification position corner top right left bottom" },
    { page: "notifications", title: "Auto-dismiss timeout", description: "Time before a toast hides itself", keywords: "notification toast timeout dismiss auto" },
    { page: "notifications", title: "Do not disturb", description: "Suppress notification toast popups", keywords: "dnd do not disturb notifications silent" },
    { page: "notifications", title: "Toast expiry", description: "Auto-expire popup toasts after their timeout", keywords: "notification toast expire expiry auto dismiss timeout popup policy" },
    { page: "notifications", title: "Fullscreen notifications", description: "Allow or suppress notification toast popups while a fullscreen window is focused", keywords: "notification toast fullscreen popup suppress allow on off policy window" },
    { page: "notifications", title: "Fullscreen expire timeout", description: "Time before a toast hides while a fullscreen window is focused", keywords: "notification toast fullscreen expire timeout milliseconds popup policy" },
    { page: "notifications", title: "Action on click", description: "Left click invokes the sole notification action", keywords: "notification toast action click actionOnClick invoke left button" },
    { page: "notifications", title: "Notification grouping", description: "Sidebar groups notifications by app with preview rows", keywords: "notification sidebar group grouping preview collapsed expanded app entries" },
    { page: "notifications", title: "Swipe clear threshold", description: "Card width fraction a horizontal swipe needs to clear a toast or group", keywords: "notification toast group swipe clear threshold horizontal dismiss gesture fraction width" },
    { page: "notifications", title: "Expand threshold", description: "Vertical drag pixels needed to expand or collapse a notification", keywords: "notification toast group drag expand collapse threshold pixels gesture" },
    { page: "notifications", title: "Group preview count", description: "Number of notifications previewed in a collapsed group", keywords: "notification sidebar group preview count number collapsed rows" },
    { page: "notifications", title: "Open expanded", description: "Open notification cards already expanded", keywords: "notification toast card open expanded default show details actions" },

    { page: "session", title: "Session controls", description: "Enable the power menu and adjust its drag threshold and vim keybinds", keywords: "session power menu enabled drag threshold vim keybinds per monitor" },
    { page: "session", title: "Power menu icons", description: "Material Symbols icon names for log out, shut down, hibernate and reboot", keywords: "session power menu icons logout shutdown hibernate reboot material symbols" },
    { page: "session", title: "Power commands", description: "Argv command tokens run for each power menu action", keywords: "session power menu commands logout shutdown hibernate reboot command argv tokens loginctl systemctl" },
    { page: "session", title: "Session GIF", description: "Animated GIF path and playback speed shown beside the power actions", keywords: "session gif sessionGif speed animation image power menu per monitor" },

    { page: "apps", title: "Default applications", description: "Argv command lists for terminal, audio, playback and file explorer", keywords: "apps default applications terminal audio playback explorer command argv foot pwvucontrol mpv thunar" },
    { page: "apps", title: "Bar logo", description: "Image shown in the bar launcher slot", keywords: "apps bar logo image icon distro arch picture" },

    { page: "wallpaper", title: "Current wallpaper", description: "Preview, choose or regenerate the application palette", keywords: "wallpaper current image choose regenerate palette awww scheme" },
    { page: "wallpaper", title: "In-shell wallpaper", description: "Render static, video and GIF wallpapers inside the shell", keywords: "wallpaper in-shell engine render background video gif awww fallback" },
    { page: "wallpaper", title: "Wallpaper transition", description: "Crossfade, fade, zoom or wipe animation between wallpapers", keywords: "wallpaper transition animation crossfade fade zoom wipe left right up down wipe-left wipe-right wipe-up wipe-down" },
    { page: "wallpaper", title: "Wallpaper folder", description: "Choose the folder scanned for wallpapers", keywords: "wallpaper folder gallery library picker" },
    { page: "wallpaper", title: "Wallpaper library", description: "Pick a wallpaper from folder thumbnails", keywords: "wallpaper grid thumbnails library images set" },
    { page: "wallpaper", title: "Refresh folder", description: "Rescan the wallpaper folder", keywords: "wallpaper refresh rescan folder" },

    { page: "background", title: "Background layer", description: "Enable the in-shell background layer for the desktop clock, visualiser and wallpaper", keywords: "background desktop layer enabled per monitor per-monitor" },
    { page: "background", title: "In-shell wallpaper (per monitor)", description: "Render static, video and GIF wallpapers inside the shell on this monitor with transitions, gated by the background layer", keywords: "background per monitor per-monitor in-shell wallpaper rendering engine render transition video gif awww fallback still image legacy video window background.enabled wallpaperEnabled" },
    { page: "background", title: "Wallpaper transition (per monitor)", description: "Crossfade, fade, zoom or wipe animation between wallpapers on this monitor; unsupported names fall back to Crossfade", keywords: "background per monitor per-monitor wallpaper transition animation crossfade fade zoom wipe left right up down wipe-left wipe-right wipe-up wipe-down unsupported fallback awww global appearance.wallpaper" },
    { page: "background", title: "Desktop clock", description: "Enable and scale the desktop clock on the background", keywords: "background desktop clock scale size time clock" },
    { page: "background", title: "Desktop clock position", description: "Corner or edge where the desktop clock sits", keywords: "background desktop clock position corner top center bottom left right" },
    { page: "background", title: "Desktop clock colors", description: "Invert clock colors and style its plate and shadow", keywords: "background desktop clock invert colors plate background opacity shadow blur" },
    { page: "background", title: "Clock shadow", description: "Enable, set opacity and blur the desktop clock shadow", keywords: "background desktop clock shadow opacity blur" },
    { page: "background", title: "Visualiser", description: "Audio visualiser enabled state, auto-hide, rounding and spacing", keywords: "background visualiser audio bars auto hide rounding spacing center gap" },

    { page: "animations", title: "Animation scale", description: "Global multiplier for animation duration", keywords: "animation scale speed duration motion disable transform" },
    { page: "animations", title: "Curve preset", description: "Material, smooth, snappy or linear easing", keywords: "animation curve easing preset bezier material smooth snappy linear transform" },
    { page: "animations", title: "Motion preview", description: "Preview standard and emphasized animations", keywords: "animation preview motion curve test" },
    { page: "animations", title: "Raw motion tokens", description: "Raw animation duration and curve tokens are edited on Tokens → Motion and are global-only", keywords: "animation motion tokens raw duration curve global-only monitor scale preset" },

    { page: "tokens", title: "Design tokens", description: "Radii, spacing, typography and motion token overrides", keywords: "tokens design scope global per monitor per-monitor override reset monitor tokens.json" },
    { page: "tokens", title: "Corner radii", description: "Rounding tokens for cards, drawers, icons and flares", keywords: "radii radius corner rounding card drawer flare icon hover shape" },
    { page: "tokens", title: "Spacing tokens", description: "Layout spacing steps from extra small to double extra large", keywords: "spacing gap padding layout xs sm md lg xl xxl" },
    { page: "tokens", title: "Typography", description: "Interface and mono font families, text sizes and weights", keywords: "typography font fonts family ui mono terminal text size weight body caption clock" },
    { page: "tokens", title: "Motion tokens", description: "Raw animation durations and cubic-bezier curves", keywords: "motion animation duration curve easing bezier spatial effects emphasized standard global global-only locked per monitor" },

    { page: "keybinds", title: "Include keybinds", description: "How to include the generated Lua file", keywords: "keybind keybindings lua hyprland include dofile hypr-user" },
    { page: "keybinds", title: "Action keybinds", description: "Edit shell action key combinations", keywords: "keybind keybindings shortcuts actions launcher media brightness lock" },
    { page: "keybinds", title: "Custom keybinds", description: "Add your own key chord and command bindings", keywords: "keybind keybindings custom add new shortcut command exec lua hyprland" },
    { page: "keybinds", title: "Generated keybinds.lua", description: "Preview the generated Lua snippet file", keywords: "keybind keybindings lua generated file" },

    { page: "cli", title: "Theme post-hook", description: "Command run by the CLI after applying a colour scheme", keywords: "cli post hook theme scheme command script environment" },
    { page: "cli", title: "Wallpaper post-hook", description: "Command run by the CLI after changing the wallpaper", keywords: "cli post hook wallpaper command script environment" },
    { page: "cli", title: "Recorder extra arguments", description: "Additional gpu-screen-recorder arguments for isleap record", keywords: "cli record recorder screen gpu-screen-recorder ffmpeg extra args flags" },
    { page: "cli", title: "CLI configuration", description: "Path and summary of cli.json settings", keywords: "cli config cli.json toggles special workspace resizer rules" },

    { page: "power", title: "Idle inhibition", description: "Inhibit idle timeouts on audio playback or while charging and lock before sleep", keywords: "power idle inhibit inhibitors audio charging lock sleep" },
    { page: "power", title: "Idle timeouts", description: "Per-timeout enabled state, seconds and idle and return action commands", keywords: "power idle timeout timeouts seconds action return lock dpms suspend hibernate command argv inhibit respect inhibitors audio charging" },
    { page: "power", title: "Critical battery level", description: "Battery percentage treated as the critical level", keywords: "power battery critical level percent" },
    { page: "power", title: "Battery warning levels", description: "Warning thresholds with title, message, icon and critical flag", keywords: "power battery warn levels warning notifications critical threshold title message icon" },

    { page: "language", title: "UI language", description: "Interface language preference, English only for now", keywords: "language locale english translation region" },
    { page: "language", title: "Units & time", description: "Weather units, data units and clock format", keywords: "language region units weather units temperature celsius fahrenheit kelvin data binary decimal clock format 12 24 hour time" },

    { page: "services", title: "Battery status", description: "Show battery in the bar status capsule", keywords: "services battery bar" },
    { page: "services", title: "Weather service", description: "Optional weather integration preference", keywords: "services weather" },
    { page: "services", title: "Live status", description: "Current Wi-Fi, Bluetooth, audio, brightness state", keywords: "services status live wifi bluetooth audio brightness battery" },
    { page: "services", title: "Media update interval", description: "How often media playback position refreshes while playing", keywords: "services polling media update mediaUpdateInterval media lyrics milliseconds playback position global" },
    { page: "services", title: "Resource poll interval", description: "How often CPU, GPU, RAM, storage and network usage are sampled", keywords: "services polling resources intervalMs cpu gpu ram storage network sampling milliseconds global" },
    { page: "services", title: "Network rescan interval", description: "How often Nexus rescans available Wi-Fi networks", keywords: "services polling nexus network wifi wi-fi rescan scan networkRescanInterval milliseconds global" },
    { page: "services", title: "Lyrics backend", description: "Preferred lyrics backend chain with fallback between local files, LRCLIB and NetEase", keywords: "services media lyrics backend lyricsBackend local lrclib netease auto fallback chain global" },
    { page: "services", title: "Default player", description: "Preferred MPRIS player identity when nothing is playing", keywords: "services media player defaultPlayer default player mpris spotify preferred identity aliases global" },
    { page: "services", title: "Player aliases", description: "Map MPRIS player identities to friendly display names", keywords: "services media player aliases playerAliases mpris identity display name rename from to global" },
    { page: "services", title: "Lyrics directory", description: "Folder containing local .lrc lyrics files", keywords: "services media lyrics directory lyricsDir lrc files path folder local fallback empty global" },
    { page: "services", title: "Audio increment", description: "Volume adjustment step shown as a percentage and stored as a fraction", keywords: "services audio volume increment audioIncrement step percentage fraction OSD global" },
    { page: "services", title: "Brightness increment", description: "Brightness adjustment step shown as a percentage and stored as a fraction", keywords: "services brightness increment brightnessIncrement step percentage fraction OSD global" },
    { page: "services", title: "Maximum volume", description: "Highest volume allowed by OSD volume controls, up to 200%", keywords: "services audio volume max volume maxVolume maximum boost percentage fraction OSD global" },
    { page: "services", title: "Visualiser bars", description: "Number of bars drawn by audio visualisers", keywords: "services visualiser visualiserBars bars count audio spectrum cava dashboard cover background global" },
    { page: "services", title: "Unwired service keys", description: "Legacy smartScheme, sensorUnits and gpuType keys are not wired or exposed", keywords: "services smartScheme sensorUnits gpuType legacy unsupported not wired not exposed" },

    { page: "about", title: "isleap-shell version", description: "Shell identity, system information and paths", keywords: "about version shell system information hostname operating system user" },
    { page: "about", title: "Dependencies", description: "Check required commands on PATH", keywords: "about dependencies packages installed missing" },
    { page: "about", title: "Credits", description: "Inspiration and licensing notes", keywords: "about credits license gpl" }
];

function find(query, pages) {
    const q = String(query || "").trim().toLowerCase();
    if (q.length === 0)
        return [];
    const terms = q.split(/\s+/);
    const results = [];
    for (let i = 0; i < entries.length; i++) {
        const entry = entries[i];
        let pageTitle = "";
        let pageSubtitle = "";
        if (pages) {
            for (let j = 0; j < pages.length; j++) {
                if (pages[j].id === entry.page) {
                    pageTitle = pages[j].title;
                    pageSubtitle = pages[j].subtitle;
                    break;
                }
            }
        }
        const haystack = (entry.title + " " + entry.description + " " + entry.keywords + " " + pageTitle + " " + pageSubtitle).toLowerCase();
        let matches = true;
        for (const term of terms) {
            if (haystack.indexOf(term) === -1) {
                matches = false;
                break;
            }
        }
        if (matches) {
            results.push({
                page: entry.page,
                title: entry.title,
                description: entry.description,
                pageTitle: pageTitle
            });
        }
    }
    return results;
}
