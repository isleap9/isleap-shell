.pragma library

// Cross-page search index. Each entry maps a control to its settings page.
var entries = [
    { page: "appearance", title: "User icon", description: "Choose an image shown in the control center header", keywords: "user avatar profile icon image account person face control center" },
    { page: "appearance", title: "Wallpaper", description: "Choose an image or regenerate the palette", keywords: "wallpaper image file awww matugen choose" },
    { page: "appearance", title: "Mode", description: "Dark or light Material surface palette", keywords: "dark light mode theme appearance" },
    { page: "appearance", title: "Scheme type", description: "Matugen color generation style and chips", keywords: "scheme tonal spot vibrant expressive fidelity content neutral monochrome rainbow fruit salad smart palette matugen" },
    { page: "appearance", title: "Contrast", description: "Boost or soften color separation", keywords: "contrast color palette" },
    { page: "appearance", title: "Palette preview", description: "Live Material color role swatches", keywords: "palette preview swatch colors roles" },
    { page: "appearance", title: "Quickshell theming", description: "Apply generated palette to the shell", keywords: "quickshell shell theming colors" },
    { page: "appearance", title: "Hyprland theming", description: "Generated window border colors", keywords: "hyprland border theming" },
    { page: "appearance", title: "Kitty theming", description: "Generated terminal color palette", keywords: "kitty terminal theming colors" },
    { page: "appearance", title: "Starship theming", description: "Generated prompt palette", keywords: "starship prompt theming colors" },
    { page: "appearance", title: "GTK / Qt theming", description: "Application theme colors and KDE scheme", keywords: "gtk qt kde dolphin theming colors" },
    { page: "appearance", title: "btop theming", description: "System monitor theme", keywords: "btop system monitor theming" },

    { page: "bar", title: "Bar edge", description: "Move the bar to left, top, right or bottom", keywords: "edge left top right bottom position bar preview" },
    { page: "bar", title: "Bar thickness", description: "Width of the bar strip on its edge", keywords: "thickness width size bar" },
    { page: "bar", title: "Frame thickness", description: "Border around the desktop on other edges", keywords: "frame border thickness size" },
    { page: "bar", title: "Auto-hide", description: "Hide bar modules until the pointer touches the edge", keywords: "auto hide reveal bar" },
    { page: "bar", title: "Modules", description: "Toggle and reorder bar modules", keywords: "modules launcher workspaces active window spacer system tray tray icons status clock power reorder toggle" },
    { page: "bar", title: "Workspace style", description: "Pills, dots or numbers workspace indicators", keywords: "workspace style pills dots numbers capsule" },
    { page: "bar", title: "Workspace count", description: "Number of workspace slots shown", keywords: "workspace count number slots" },
    { page: "bar", title: "Clock format", description: "24-hour, 12-hour or date clock", keywords: "clock format time 24h 12h date" },
    { page: "bar", title: "Show date", description: "Show a short date next to the clock", keywords: "clock date show" },

    { page: "monitors", title: "Monitor arrangement", description: "Drag monitors to arrange them and pick the main monitor", keywords: "monitors displays screen arrangement position layout drag main extend mirror" },
    { page: "monitors", title: "Resolution and refresh rate", description: "Choose resolution and refresh rate per monitor", keywords: "monitors resolution refresh rate mode display hz" },
    { page: "monitors", title: "Scale and orientation", description: "Scale, rotation and flipped orientation", keywords: "monitors scale hidpi rotation transform flip orientation" },
    { page: "monitors", title: "VRR and mirroring", description: "Variable refresh rate and mirror another display", keywords: "monitors vrr mirror display variable refresh" },
    { page: "monitors", title: "Monitor enabled and screen", description: "Disable a monitor or toggle its screen (DPMS)", keywords: "monitors disabled enable power screen dpms" },
    { page: "monitors", title: "Identify monitor", description: "Show the monitor name on screen for a few seconds", keywords: "monitors identify label name" },
    { page: "monitors", title: "Monitor bar visibility", description: "Choose which monitors show the bar", keywords: "monitors bar visibility hide show" },
    { page: "monitors", title: "Popup monitor", description: "Open shell popups on focused or main monitor", keywords: "monitors popups launcher control center main focused" },
    { page: "monitors", title: "Monitor advanced color", description: "Bit depth, color management, HDR brightness and ICC profile", keywords: "monitors advanced hdr color management bit depth icc srgb wide gamut" },

    { page: "drawers", title: "Open on hover", description: "Open drawers when hovering bar controls", keywords: "drawer hover open" },
    { page: "drawers", title: "Hover delay", description: "Delay before hover opens a drawer", keywords: "hover delay timeout drawer" },
    { page: "drawers", title: "Launcher width", description: "Maximum width of the bottom launcher", keywords: "launcher width drawer size" },
    { page: "drawers", title: "Control center width", description: "Width of the right control center", keywords: "control center width drawer size" },

    { page: "dashboard", title: "Dashboard enabled", description: "Enable the top-edge dashboard drawer", keywords: "dashboard enabled drawer top" },
    { page: "dashboard", title: "Dashboard open on hover", description: "Open the dashboard when hovering the top frame edge", keywords: "dashboard hover open top edge" },
    { page: "dashboard", title: "Dashboard tabs", description: "Show or hide Dashboard, Media, Performance and Weather tabs", keywords: "dashboard tabs dashboard media performance weather show hide" },
    { page: "dashboard", title: "Clock seconds", description: "Show seconds on the main tab folding clock", keywords: "dashboard clock seconds time main tab" },
    { page: "dashboard", title: "Weather location", description: "City name or coordinates for the weather card", keywords: "dashboard weather city location latitude longitude lat lon coordinates geocoding open-meteo" },
    { page: "dashboard", title: "Weather units", description: "Metric or imperial temperature units", keywords: "dashboard weather units metric imperial celsius fahrenheit temperature" },
    { page: "dashboard", title: "Weather refresh interval", description: "How often the Open-Meteo forecast refreshes", keywords: "dashboard weather refresh interval minutes forecast" },
    { page: "dashboard", title: "Weather enabled", description: "Show the weather card on the dashboard", keywords: "dashboard weather enabled card forecast" },
    { page: "dashboard", title: "Resource poll interval", description: "How often CPU, GPU and RAM are sampled", keywords: "dashboard resources interval poll sampling cpu gpu ram" },
    { page: "dashboard", title: "Resource rings", description: "Choose CPU, GPU, RAM and storage ring gauges", keywords: "dashboard resources rings cpu gpu ram storage disk temperature vram memory" },
    { page: "dashboard", title: "Sparklines", description: "Show 60-second CPU and GPU load sparklines", keywords: "dashboard resources sparklines graph cpu gpu history hero cards" },
    { page: "dashboard", title: "Compact bar resources module", description: "Show CPU and RAM rings on the bar", keywords: "dashboard resources bar module ring cpu ram" },
    { page: "dashboard", title: "Performance widgets", description: "Toggle CPU, GPU, memory, storage, network and battery cards", keywords: "dashboard performance widgets cpu gpu memory storage network battery cards" },

    { page: "launcher", title: "Maximum results", description: "Number of launcher result rows", keywords: "launcher results max rows limit" },
    { page: "launcher", title: "Filter chips", description: "Show launcher category chips", keywords: "launcher chips categories filter" },
    { page: "launcher", title: "Actions prefix", description: "Prefix character for shell actions", keywords: "launcher prefix actions" },
    { page: "launcher", title: "Calculator prefix", description: "Prefix character for math evaluation", keywords: "launcher prefix calculator calc math" },
    { page: "launcher", title: "Emoji prefix", description: "Prefix character for emoji search", keywords: "launcher prefix emoji" },
    { page: "launcher", title: "Wallpaper folder", description: "Folder browsed by the launcher wallpaper grid", keywords: "launcher wallpapers folder directory grid picker :w wall" },
    { page: "launcher", title: "Wallpaper grid size", description: "Columns, visible rows and card aspect", keywords: "launcher wallpapers grid columns rows aspect cards thumbnails" },
    { page: "launcher", title: "Wallpaper palette preview", description: "Show Matugen palette swatches on hover", keywords: "launcher wallpapers palette preview colors matugen" },

    { page: "notifications", title: "Toast position", description: "Corner where notification toasts appear", keywords: "toast notification position corner top right left bottom" },
    { page: "notifications", title: "Auto-dismiss timeout", description: "Time before a toast hides itself", keywords: "notification toast timeout dismiss auto" },
    { page: "notifications", title: "Do not disturb", description: "Suppress notification toast popups", keywords: "dnd do not disturb notifications silent" },

    { page: "wallpaper", title: "Wallpaper folder", description: "Choose the folder scanned for wallpapers", keywords: "wallpaper folder gallery library picker" },
    { page: "wallpaper", title: "Wallpaper grid", description: "Pick a wallpaper from folder thumbnails", keywords: "wallpaper grid thumbnails images set" },
    { page: "wallpaper", title: "Refresh folder", description: "Rescan the wallpaper folder", keywords: "wallpaper refresh rescan folder" },

    { page: "animations", title: "Animation scale", description: "Global multiplier for animation duration", keywords: "animation scale speed duration motion disable" },
    { page: "animations", title: "Curve preset", description: "Material, smooth, snappy or linear easing", keywords: "animation curve easing preset bezier material smooth snappy linear" },
    { page: "animations", title: "Motion preview", description: "Preview standard and emphasized animations", keywords: "animation preview motion curve test" },

    { page: "keybinds", title: "Include keybinds", description: "How to include the generated Lua file", keywords: "keybind keybindings lua hyprland include dofile hypr-user" },
    { page: "keybinds", title: "Action keybinds", description: "Edit shell action key combinations", keywords: "keybind keybindings shortcuts actions launcher media brightness lock" },
    { page: "keybinds", title: "Custom keybinds", description: "Add your own key chord and command bindings", keywords: "keybind keybindings custom add new shortcut command exec lua hyprland" },
    { page: "keybinds", title: "Generated keybinds.lua", description: "Preview the generated Lua snippet file", keywords: "keybind keybindings lua generated file" },

    { page: "services", title: "Battery status", description: "Show battery in the bar status capsule", keywords: "services battery bar" },
    { page: "services", title: "Weather service", description: "Optional weather integration preference", keywords: "services weather" },
    { page: "services", title: "Live status", description: "Current Wi-Fi, Bluetooth, audio, brightness state", keywords: "services status live wifi bluetooth audio brightness battery" },

    { page: "about", title: "isleap-shell version", description: "Shell identity and paths", keywords: "about version shell" },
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
