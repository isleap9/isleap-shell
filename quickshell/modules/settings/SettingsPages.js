.pragma library

// Navigation entries for the settings window. Pages with implemented: true
// show a placeholder until their step adds the real controls.
var pages = [
    {
        id: "appearance",
        title: "Appearance",
        subtitle: "Wallpaper, user icon, Material palette and per-app theming",
        icon: "palette",
        keywords: "wallpaper user avatar profile icon mode dark light scheme type contrast palette colors theming kitty starship gtk qt btop hyprland quickshell",
        implemented: true
    },
    {
        id: "bar",
        title: "Bar",
        subtitle: "Bar edge, behavior, modules, workspaces, tray, status icons, clock and scroll actions",
        icon: "toolbar",
        keywords: "edge left top right bottom thickness frame persistent auto hide show on hover drag threshold modules order reorder launcher workspaces active window spacer system tray tray background recolour compact status icons lock keys keyboard layout microphone clock power workspace style shapes material caelestia count active indicator trail occupied background unoccupied per monitor windows max window icons category icons show title compact inverted seconds icon background scroll actions volume brightness date",
        implemented: true
    },
    {
        id: "monitors",
        title: "Monitors",
        subtitle: "Arrangement, resolution, scaling and main monitor",
        icon: "monitor",
        keywords: "monitors displays screen resolution refresh scale rotation orientation vrr mirror hdr icc position arrange main monitor bar visibility popups",
        implemented: true
    },
    {
        id: "drawers",
        title: "Drawers",
        subtitle: "Drawer widths, hover behavior and timing",
        icon: "view_sidebar",
        keywords: "launcher control center toast osd width hover delay",
        implemented: true
    },
    {
        id: "dashboard",
        title: "Dashboard",
        subtitle: "Weather location, units, resource rings and poll interval",
        icon: "dashboard",
        keywords: "dashboard tabs media performance weather calendar clock seconds lyrics visualiser profile uptime weather city location latitude longitude lat lon units metric imperial celsius fahrenheit refresh forecast resources interval poll cpu ram storage disk network battery rings bar module",
        implemented: true
    },
    {
        id: "launcher",
        title: "Launcher",
        subtitle: "Result count, filter chips, prefixes and wallpaper grid",
        icon: "apps",
        keywords: "launcher results chips actions calculator emoji prefixes wallpapers folder grid columns rows aspect palette preview",
        implemented: true
    },
    {
        id: "files",
        title: "File Manager",
        subtitle: "Start folder, view, hidden files, preview, sorting and shortcuts",
        icon: "folder",
        keywords: "file manager files browser start folder directory view list grid hidden dotfiles preview panel sort name size modified descending reverse shortcuts keys super e",
        implemented: true
    },
    {
        id: "notifications",
        title: "Notifications",
        subtitle: "Toast position, timeout and do not disturb",
        icon: "notifications",
        keywords: "notifications toast timeout dnd do not disturb position",
        implemented: true
    },
    {
        id: "wallpaper",
        title: "Wallpaper",
        subtitle: "Browse and pick wallpapers from a folder",
        icon: "wallpaper",
        keywords: "wallpaper image gallery folder picker awww",
        implemented: true
    },
    {
        id: "animations",
        title: "Animations",
        subtitle: "Animation scale and motion curves",
        icon: "animation",
        keywords: "animation scale motion duration easing curve",
        implemented: true
    },
    {
        id: "keybinds",
        title: "Keybinds",
        subtitle: "Edit shell actions and add custom Hyprland Lua keybinds",
        icon: "keyboard",
        keywords: "keybinds shortcuts hyprland lua keys custom add",
        implemented: true
    },
    {
        id: "services",
        title: "Services",
        subtitle: "Weather, battery and other optional services",
        icon: "dns",
        keywords: "services weather battery",
        implemented: true
    },
    {
        id: "about",
        title: "About",
        subtitle: "Shell version, dependencies and credits",
        icon: "info",
        keywords: "about version credits license dependencies",
        implemented: true,
        resettable: false
    }
];
