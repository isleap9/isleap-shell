.pragma library

// Defaults mirroring config/Config.qml, used by the per-page Reset buttons.
var appearance = {
    mode: "dark",
    schemeType: "scheme-tonal-spot",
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
    modules: ["launcher", "workspaces", "activeWindow", "spacer", "tray", "status", "clock", "power"],
    disabled: [],
    workspaceStyle: "pills",
    workspaceCount: 5,
    clockFormat: "24h",
    showDate: false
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
        show: ["cpu", "gpu", "ram"],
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
