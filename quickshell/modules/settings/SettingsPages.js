.pragma library

// Navigation entries for the settings window. `section` groups pages in the
// sidebar; page ids are part of the public IPC/CLI contract.
var pages = [
    {
        id: "appearance",
        perScreen: false,
        section: "Appearance",
        title: "Appearance",
        subtitle: "User icon, CLI colour scheme, palette and per-app theming",
        icon: "palette",
        keywords: "user avatar profile icon mode dark light scheme name flavour flavour preset named dynamic catppuccin gruvbox rosepine contrast palette colors theming kitty starship gtk qt btop hyprland quickshell",
        implemented: true
    },
    {
        id: "wallpaper",
        perScreen: false,
        section: "Appearance",
        title: "Wallpaper",
        subtitle: "Current wallpaper, library, in-shell rendering and transitions",
        icon: "wallpaper",
        keywords: "wallpaper current image gallery folder picker library awww regenerate palette in-shell engine render transition crossfade fade zoom wipe fallback",
        implemented: true
    },
    {
        id: "background",
        perScreen: true,
        section: "Appearance",
        title: "Background",
        subtitle: "Per-monitor background layer, in-shell wallpaper rendering and transition, desktop clock and visualiser",
        icon: "desktop_windows",
        keywords: "background desktop layer clock scale position invert colors plate opacity shadow blur visualiser audio bars rounding spacing center gap auto hide per monitor per-monitor in-shell wallpaper engine render rendering transition animation crossfade fade zoom wipe left right up down wipe-left wipe-right wipe-up wipe-down unsupported fallback awww video gif still image legacy video window global appearance.wallpaper",
        implemented: true
    },
    {
        id: "animations",
        perScreen: false,
        section: "Appearance",
        title: "Animations",
        subtitle: "Animation scale and motion curves",
        icon: "animation",
        keywords: "animation scale motion duration easing curve",
        implemented: true
    },
    {
        id: "tokens",
        perScreen: true,
        section: "Appearance",
        title: "Tokens",
        subtitle: "Corner radii, spacing, typography and global motion tokens",
        icon: "tune",
        keywords: "tokens design radii radius corners spacing typography font family motion duration curve easing override per monitor",
        implemented: true
    },
    {
        id: "bar",
        perScreen: true,
        section: "Shell",
        title: "Bar",
        subtitle: "Per-monitor bar edge, frame sizes, behavior, modules, workspaces, tray, popouts, status icons, clock and scroll actions",
        icon: "toolbar",
        keywords: "edge left top right bottom thickness frame frame thickness frame radius frameThickness frameRadius corner radius persistent auto hide show on hover drag threshold modules order reorder launcher workspaces active window spacer system tray tray background recolour compact status icons lock keys keyboard layout microphone clock power workspace style shapes material caelestia count active indicator trail occupied background unoccupied per monitor per-monitor windows max window icons special workspace showWindowsOnSpecialWorkspaces category icons show title compact inverted seconds icon background scroll actions volume brightness date popouts popup popouts active window popout activeWindow tray popout status popout statusIcons scope global override",
        implemented: true
    },
    {
        id: "monitors",
        perScreen: false,
        section: "Shell",
        title: "Monitors",
        subtitle: "Arrangement, resolution, scaling and main monitor",
        icon: "monitor",
        keywords: "monitors displays screen resolution refresh scale rotation orientation vrr mirror hdr icc position arrange main monitor bar visibility popups",
        implemented: true
    },
    {
        id: "drawers",
        perScreen: true,
        section: "Shell",
        title: "Drawers",
        subtitle: "Drawer widths, hover behavior and timing",
        icon: "view_sidebar",
        keywords: "launcher control center toast osd width hover delay",
        implemented: true
    },
    {
        id: "sidebar",
        perScreen: true,
        section: "Shell",
        title: "Sidebar",
        subtitle: "Sidebar behavior, hover threshold and empty-state artwork",
        icon: "view_sidebar",
        keywords: "sidebar drawer hover threshold drag threshold empty state notification picture image noNotifsPic per monitor",
        implemented: true
    },
    {
        id: "utilities",
        perScreen: true,
        section: "Shell",
        title: "Utilities",
        subtitle: "Utilities panel, cards, quick toggles and status toasts",
        icon: "widgets",
        keywords: "utilities panel drawer enabled show on hover max toasts cards keep awake recorder quick toggles order reorder wifi bluetooth microphone settings game mode wallpaper playback dnd do not disturb vpn status toasts fullscreen config loaded charging changed audio output input caps lock num lock keyboard layout limit now playing per monitor",
        implemented: true
    },
    {
        id: "osd",
        perScreen: true,
        section: "Shell",
        title: "OSD",
        subtitle: "On-screen display visibility, delay and indicators",
        icon: "brightness_6",
        keywords: "osd on screen display volume brightness microphone hide delay timeout show on hover per monitor",
        implemented: true
    },
    {
        id: "notifications",
        perScreen: true,
        section: "Shell",
        title: "Notifications",
        subtitle: "Toast position, timeout, popup policy, do not disturb and sidebar grouping",
        icon: "notifications",
        keywords: "notifications toast timeout dismiss dnd do not disturb position corner expire fullscreen action click actionOnClick swipe clear threshold expand drag group preview open expanded grouping gestures policy",
        implemented: true
    },
    {
        id: "session",
        perScreen: true,
        section: "Shell",
        title: "Session",
        subtitle: "Power menu behaviour, icons, commands and session GIF",
        icon: "power_settings_new",
        keywords: "session power menu logout shutdown hibernate reboot icons commands argv drag threshold vim keybinds gif sessionGif speed per monitor",
        implemented: true
    },
    {
        id: "launcher",
        perScreen: true,
        section: "Features",
        title: "Launcher",
        subtitle: "Behaviour, results, app library, prefixes and wallpaper grid",
        icon: "apps",
        keywords: "launcher enabled disable opening behaviour behavior show on hover showOnHover drag threshold dragThreshold vim keybinds vimKeybinds special prefix specialPrefix dangerous actions enableDangerousActions favourite favorites favouriteApps hidden apps hiddenApps app library fuzzy search matching useFuzzy results chips actions calculator emoji prefixes wallpapers folder grid columns rows aspect palette preview per monitor",
        implemented: true
    },
    {
        id: "dashboard",
        perScreen: true,
        section: "Features",
        title: "Dashboard",
        subtitle: "Per-monitor dashboard behaviour, tabs, weather, resources, performance widgets and media GIF",
        icon: "dashboard",
        keywords: "dashboard scope global per monitor per-monitor enabled disable open on hover openOnHover show on hover showOnHover drag threshold dragThreshold tabs media performance weather calendar clock seconds showClockSeconds lyrics visualiser profile uptime media update interval mediaUpdateInterval weather city location latitude longitude lat lon coordinates units metric imperial celsius fahrenheit refresh forecast location override weatherLocation precedence fallback resources interval poll intervalMs cpu ram storage disk network battery rings sparklines sparkline bar module barModule media gif mediaGif speed adjustment mediaGifSpeedAdjustment beat bpm divisor",
        implemented: true
    },
    {
        id: "files",
        perScreen: false,
        section: "Features",
        title: "File Manager",
        subtitle: "Start folder, view, hidden files, preview, sorting and shortcuts",
        icon: "folder",
        keywords: "file manager files browser start folder directory view list grid hidden dotfiles preview panel sort name size modified descending reverse shortcuts keys super e",
        implemented: true
    },
    {
        id: "apps",
        perScreen: false,
        section: "Features",
        title: "Apps",
        subtitle: "Default terminal, audio, playback and explorer commands plus the bar logo",
        icon: "apps",
        keywords: "apps default applications terminal audio playback explorer command argv bar logo image icon distro",
        implemented: true
    },
    {
        id: "power",
        perScreen: false,
        section: "System",
        title: "Power",
        subtitle: "Idle inhibition, idle timeout actions and battery warning levels",
        icon: "power_settings_new",
        keywords: "power idle timeout timeouts inhibit inhibitors audio charging lock sleep suspend hibernate dpms battery critical level warn levels warning message icon notification",
        implemented: true
    },
    {
        id: "language",
        perScreen: false,
        section: "System",
        title: "Language & Region",
        subtitle: "UI language note, weather and data units, and clock format",
        icon: "language",
        keywords: "language region locale english translation units weather temperature celsius fahrenheit kelvin data binary decimal clock format 12 24 hour",
        implemented: true
    },
    {
        id: "services",
        perScreen: false,
        section: "System",
        title: "Services",
        subtitle: "Optional services, polling intervals, media and lyrics, input increments and tuning",
        icon: "dns",
        keywords: "services optional weather battery polling intervals media update mediaUpdateInterval resources intervalMs network rescan networkRescanInterval cpu gpu ram sampling lyrics lyricsBackend default player defaultPlayer player aliases playerAliases lyrics directory lyricsDir audio increment audioIncrement brightness increment brightnessIncrement max volume maxVolume visualiser bars visualiserBars smartScheme sensorUnits gpuType status live wifi bluetooth audio brightness notifications",
        implemented: true
    },
    {
        id: "keybinds",
        perScreen: false,
        section: "System",
        title: "Keybinds",
        subtitle: "Edit shell actions and add custom Hyprland Lua keybinds",
        icon: "keyboard",
        keywords: "keybinds shortcuts hyprland lua keys custom add",
        implemented: true
    },
    {
        id: "cli",
        perScreen: false,
        section: "System",
        title: "CLI",
        subtitle: "Post-hooks, recorder arguments and CLI configuration",
        icon: "terminal",
        keywords: "cli command line tool post hook theme wallpaper recorder gpu screen extra args cli.json toggles resizer",
        implemented: true
    },
    {
        id: "about",
        perScreen: false,
        section: "System",
        title: "About",
        subtitle: "Shell version, dependencies and credits",
        icon: "info",
        keywords: "about version credits license dependencies",
        implemented: true,
        resettable: false
    }
];
