.pragma library

// Defaults mirroring config/Config.qml, used by the per-page Reset buttons.
var appearance = {
    mode: "dark",
    schemeType: "scheme-tonal-spot",
    schemeName: "dynamic",
    schemeFlavour: "default",
    contrast: 0.0,
    avatar: "",
    animScale: 1.0,
    curvePreset: "material",
    frameThickness: 12,
    frameRadius: 28
};

var bar = {
    edge: "left",
    thickness: 64,
    autoHide: false,
    showOnHover: true,
    dragThreshold: 20,
    modules: ["launcher", "workspaces", "activeWindow", "spacer", "tray", "status", "clock", "power"],
    disabled: [],
    workspaceStyle: "shapes",
    workspaceCount: 5,
    clockFormat: "24h",
    showDate: false,
    workspaces: {
        activeIndicator: true,
        activeTrail: true,
        occupiedBg: false,
        showUnoccupied: true,
        perMonitor: true,
        showWindows: true,
        maxWindowIcons: 3
    },
    activeWindow: {
        showTitle: true,
        showOnHover: false,
        compact: false,
        inverted: false
    },
    tray: {
        background: true,
        recolour: false,
        compact: false
    },
    clock: {
        background: false,
        showIcon: true,
        showSeconds: false
    },
    statusIcons: ["lockStatus", "network", "bluetooth", "audio", "battery", "microphone", "kbLayout"],
    statusDisabled: ["microphone", "kbLayout"],
    scrollActions: {
        workspaces: true,
        volume: true,
        brightness: true
    }
};

var monitors = {
    main: "",
    barHidden: [],
    popups: "focused"
};

var drawers = {
    openOnHover: true,
    hoverDelayMs: 150,
    launcherWidth: 720,
    controlCenterWidth: 408
};

var launcher = {
    maxResults: 4,
    showChips: true,
    prefixes: { actions: ">", calc: "=", emoji: ":" },
    wallpapers: {
        dir: "~/Pictures/walls",
        columns: 4,
        rows: 2,
        aspect: "16:10",
        showPalettePreview: true
    }
};

var fileManager = {
    startDir: "~",
    view: "list",
    showHidden: false,
    showPreview: true,
    sortBy: "name",
    sortDescending: false
};

var cli = {
    themePostHook: "",
    wallpaperPostHook: "",
    recordExtraArgs: []
};

var dashboard = {
    enabled: true,
    openOnHover: true,
    showDashboard: true,
    showMedia: true,
    showPerformance: true,
    showWeather: true,
    showClockSeconds: false,
    weather: {
        enabled: true,
        city: "",
        lat: null,
        lon: null,
        unit: "metric",
        refreshMin: 30
    },
    resources: {
        intervalMs: 2000,
        show: ["cpu", "ram", "storage"],
        sparklines: true,
        barModule: false
    },
    performance: {
        showCpu: true,
        showGpu: true,
        showMemory: true,
        showStorage: true,
        showNetwork: true,
        showBattery: true
    }
};

var notifications = {
    position: "top-right",
    timeoutMs: 6000,
    doNotDisturb: false
};

var themingApply = {
    quickshell: true,
    hyprland: true,
    kitty: true,
    starship: true,
    gtkqt: true,
    btop: false
};

var services = {
    weather: false,
    battery: true
};
