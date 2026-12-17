.pragma library

// Icon selection rules shared by the bar, workspace cells and popouts:
// configured icon rules, app categories, Bluetooth/network/battery glyphs.

var categoryIcons = {
    WebBrowser: "web",
    Printing: "print",
    Security: "security",
    Network: "chat",
    Archiving: "archive",
    Compression: "archive",
    Development: "code",
    IDE: "code",
    TextEditor: "edit_note",
    Audio: "music_note",
    Music: "music_note",
    Player: "music_note",
    Recorder: "mic",
    Game: "sports_esports",
    FileTools: "files",
    FileManager: "files",
    Filesystem: "files",
    FileTransfer: "files",
    Settings: "settings",
    DesktopSettings: "settings",
    HardwareSettings: "settings",
    TerminalEmulator: "terminal",
    ConsoleOnly: "terminal",
    Utility: "build",
    Monitor: "monitor_heart",
    Midi: "graphic_eq",
    Mixer: "graphic_eq",
    AudioVideoEditing: "video_settings",
    AudioVideo: "music_video",
    Video: "videocam",
    Building: "construction",
    Graphics: "photo_library",
    "2DGraphics": "photo_library",
    RasterGraphics: "photo_library",
    TV: "tv",
    System: "host",
    Office: "content_paste"
};

var appIconRules = [
    [["steam"], "sports_esports"],
    [["spotify", "music", "audacious", "rhythmbox", "elisa"], "music_note"],
    [["chrom", "firefox", "brave", "vivaldi", "zen", "edge"], "web"],
    [["code", "codium", "nvim", "neovim", "vim", "emacs", "zed", "sublime"], "code"],
    [["kitty", "alacritty", "wezterm", "foot", "konsole", "terminal", "ghostty"], "terminal"],
    [["nautilus", "dolphin", "thunar", "nemo", "files"], "files"],
    [["discord", "slack", "telegram", "signal", "whatsapp", "element"], "chat"],
    [["obs", "vlc", "mpv", "celluloid", "youtube"], "videocam"],
    [["gimp", "krita", "inkscape", "blender", "photoshop"], "photo_library"],
    [["libreoffice", "onlyoffice", "writer", "calc", "impress"], "content_paste"],
    [["arch-update", "pamac", "package", "software"], "system_update_alt"],
    [["quickshell", "settings", "control"], "settings"]
];

var networkIcons = [
    "signal_wifi_0_bar",
    "network_wifi_1_bar",
    "network_wifi_2_bar",
    "network_wifi_3_bar",
    "network_wifi"
];

var bluetoothRules = [
    [["headset", "headphones"], "headphones"],
    [["audio"], "speaker"],
    [["phone"], "smartphone"],
    [["mouse"], "mouse"],
    [["keyboard"], "keyboard"]
];

function asList(value) {
    if (!value)
        return [];
    if (Array.isArray(value))
        return value;
    if (typeof value.values !== "undefined")
        return Array.from(value.values || []);
    return [];
}

function matchIconRule(name, rule) {
    if (!rule || !rule.icon)
        return false;
    const text = String(name ?? "");
    if (rule.regex) {
        try {
            const re = new RegExp(String(rule.regex), rule.flags ?? "");
            if (re.test(text))
                return true;
        } catch (error) {
            return false;
        }
    } else if (rule.name === text) {
        return true;
    }
    return false;
}

function matchIconRuleList(name, rules) {
    for (const rule of asList(rules)) {
        if (matchIconRule(name, rule))
            return String(rule.icon);
    }
    return "";
}

function bluetoothIcon(icon) {
    const text = String(icon ?? "").toLowerCase();
    for (const rule of bluetoothRules) {
        if (rule[0].some(needle => text.includes(needle)))
            return rule[1];
    }
    return "bluetooth";
}

function networkIcon(strength, secure) {
    const level = Math.max(0, Math.min(4, Math.floor((Number(strength) || 0) / 20)));
    const icon = networkIcons[level];
    return secure && level > 0 ? icon + "_locked" : icon;
}

function statusNetworkIcon(activeEthernet, activeNetwork) {
    if (activeEthernet)
        return "cable";
    if (!activeNetwork)
        return "wifi_off";
    return networkIcon(activeNetwork.signal ?? 0, false);
}

function batteryIcon(percentage, charging) {
    const value = Number(percentage) || 0;
    if (value === 1)
        return charging ? "battery_charging_full" : "battery_full";
    let level = Math.floor(value * 7);
    if (charging && (level === 4 || level === 1))
        level--;
    return charging
        ? "battery_charging_" + ((level + 3) * 10)
        : "battery_" + level + "_bar";
}

function categoryIcon(appId, categories, customRules, fallback) {
    const id = String(appId ?? "");
    const custom = matchIconRuleList(id, customRules);
    if (custom.length > 0)
        return custom;

    const list = Array.isArray(categories) ? categories : [];
    for (const key of Object.keys(categoryIcons)) {
        if (list.includes(key))
            return categoryIcons[key];
    }

    const lower = id.toLowerCase();
    for (const rule of appIconRules) {
        if (rule[0].some(needle => lower.includes(needle)))
            return rule[1];
    }

    return fallback !== undefined && fallback !== null ? String(fallback) : "terminal";
}
