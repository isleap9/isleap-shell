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
    frameRadius: 28,
    fontUi: "Rubik",
    fontMono: "JetBrains Mono",
    transparency: {
        enabled: false,
        base: 0.85,
        layers: 0.4
    }
};

var general = {
    logo: "",
    language: "",
    apps: {
        terminal: ["foot"],
        audio: ["pwvucontrol"],
        playback: ["mpv"],
        explorer: ["thunar"]
    },
    idle: {
        lockBeforeSleep: true,
        inhibitWhenAudio: true,
        inhibitWhenCharging: false,
        timeouts: [
            { enabled: true, timeout: 180, idleAction: "lock", returnAction: null, inhibitWhenAudio: false, inhibitWhenCharging: false, respectInhibitors: true },
            { enabled: true, timeout: 300, idleAction: "dpms off", returnAction: "dpms on", inhibitWhenAudio: false, inhibitWhenCharging: false, respectInhibitors: true },
            { enabled: true, timeout: 600, idleAction: ["suspendThenHibernate"], returnAction: null, inhibitWhenAudio: false, inhibitWhenCharging: false, respectInhibitors: true }
        ]
    },
    battery: {
        criticalLevel: 3,
        warnLevels: [
            { level: 20, title: "Low battery", message: "You might want to plug in a charger", icon: "battery_android_frame_2", critical: false },
            { level: 10, title: "Did you see the previous message?", message: "You should probably plug in a charger now", icon: "battery_android_frame_1", critical: false },
            { level: 5, title: "Critical battery level", message: "PLUG THE CHARGER RIGHT NOW!!", icon: "battery_android_alert", critical: true }
        ]
    },
    showOverFullscreen: false,
    mediaGifSpeedAdjustment: 300,
    sessionGifSpeed: 0.7
};

var background = {
    enabled: true,
    wallpaperEnabled: true,
    wallpaperTransition: "crossfade",
    desktopClock: {
        enabled: false,
        scale: 1.0,
        position: "bottom-right",
        invertColors: false,
        background: {
            enabled: false,
            opacity: 0.7,
            blur: true
        },
        shadow: {
            enabled: true,
            opacity: 0.7,
            blur: 0.4
        }
    },
    visualiser: {
        enabled: false,
        autoHide: true,
        blur: false,
        rounding: 1,
        spacing: 1,
        centerGap: 0.2
    }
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
    popouts: {
        activeWindow: true,
        tray: true,
        statusIcons: true
    },
    workspaces: {
        activeIndicator: true,
        activeTrail: true,
        occupiedBg: false,
        showUnoccupied: true,
        perMonitor: true,
        showWindows: true,
        maxWindowIcons: 3,
        showWindowsOnSpecialWorkspaces: true,
        displayType: "shapes",
        specialDisplayType: "icons",
        label: "",
        occupiedLabel: "",
        activeLabel: "",
        capitalisation: "preserve",
        workspaceIcons: [],
        specialWorkspaceIcons: [],
        windowIcons: [],
        ignoredTags: []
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
        compact: false,
        iconSubs: [],
        hiddenIcons: []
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
    enabled: true,
    showOnHover: false,
    maxWallpapers: 9,
    specialPrefix: "@",
    enableDangerousActions: false,
    dragThreshold: 50,
    vimKeybinds: false,
    favouriteApps: [],
    hiddenApps: [],
    prefixes: { actions: ">", calc: "=", emoji: ":" },
    useFuzzy: {
        apps: false,
        actions: false,
        schemes: false,
        variants: false,
        wallpapers: false
    },
    actions: [],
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
    showOnHover: true,
    dragThreshold: 50,
    mediaUpdateInterval: 500,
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
    doNotDisturb: false,
    expire: true,
    fullscreen: "on",
    fullscreenExpireTimeout: 2000,
    actionOnClick: false,
    clearThreshold: 0.3,
    expandThreshold: 20,
    groupPreviewNum: 3,
    openExpanded: false
};

var osd = {
    enabled: true,
    hideDelay: 2000,
    enableBrightness: true,
    enableMicrophone: false,
    showOnHover: true
};

var session = {
    enabled: true,
    dragThreshold: 30,
    vimKeybinds: false,
    icons: {
        logout: "logout",
        shutdown: "power_settings_new",
        hibernate: "downloading",
        reboot: "cached"
    },
    commands: {
        logout: ["logout"],
        shutdown: ["poweroff"],
        hibernate: ["hibernate"],
        reboot: ["reboot"]
    }
};

var sidebar = {
    enabled: true,
    showOnHover: false,
    minHoverThreshold: 200,
    dragThreshold: 80
};

var utilities = {
    enabled: true,
    maxToasts: 4,
    showOnHover: true,
    toasts: {
        fullscreen: "off",
        configLoaded: true,
        chargingChanged: true,
        gameModeChanged: true,
        dndChanged: true,
        audioOutputChanged: true,
        audioInputChanged: true,
        capsLockChanged: true,
        numLockChanged: true,
        kbLayoutChanged: true,
        kbLimit: true,
        vpnChanged: true,
        nowPlaying: false
    },
    vpn: {
        enabled: false,
        selectedProvider: "",
        providers: []
    },
    cards: {
        keepAwake: true,
        recorder: true,
        quickToggles: true
    },
    quickToggles: [
        { id: "wifi", enabled: true },
        { id: "bluetooth", enabled: true },
        { id: "mic", enabled: true },
        { id: "settings", enabled: true },
        { id: "gameMode", enabled: true },
        { id: "wallpaperPlaying", enabled: true },
        { id: "dnd", enabled: true },
        { id: "vpn", enabled: false }
    ],
    gameMode: {
        options: {
            "animations:enabled": 0,
            "decoration:shadow:enabled": 0,
            "decoration:blur:enabled": 0,
            "general:gaps_in": 0,
            "general:gaps_out": 0,
            "general:border_size": 1,
            "decoration:rounding": 0,
            "general:allow_tearing": 1
        }
    }
};

var lock = {
    enabled: true,
    hidden: false,
    useWallpaper: false,
    recolourLogo: true,
    enableFprint: true,
    maxFprintTries: 3,
    enableFaceAuth: true,
    maxFaceAuthTries: 3,
    faceAuthProvider: "howdy",
    triggerFaceAuthOnWake: true,
    hideNotifs: false,
    enableSessionControls: false
};

var nexus = {
    wallpapersPerRow: 4,
    maxNetworksShown: 5,
    networkRescanInterval: 15000
};

var paths = {
    lyricsDir: "~/Music/Lyrics/",
    sessionGif: "",
    mediaGif: "",
    noNotifsPic: "",
    lockNoNotifsPic: ""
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
    battery: true,
    weatherLocation: "",
    weatherUnits: "auto",
    sensorUnits: "celsius",
    dataUnits: "binary",
    clockFormat: "auto",
    gpuType: "auto",
    visualiserBars: 60,
    audioIncrement: 0.1,
    brightnessIncrement: 0.1,
    maxVolume: 1.0,
    smartScheme: true,
    defaultPlayer: "Spotify",
    playerAliases: [
        { from: "com.github.th_ch.youtube_music", to: "YT Music" }
    ],
    lyricsBackend: "auto"
};
