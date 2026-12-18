pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "ScreenConfig.js" as ScreenConfig

// Global user settings, synced with ~/.config/isleap-shell/config.json.
// Missing keys keep the defaults declared below; edits from QML are written
// back to disk and external edits reload automatically.
Singleton {
    id: root

    readonly property string configDir: Quickshell.env("HOME") + "/.config/isleap-shell"
    readonly property string configPath: configDir + "/config.json"

    readonly property alias appearance: adapter.appearance
    readonly property alias general: adapter.general
    readonly property alias background: adapter.background
    readonly property alias bar: adapter.bar
    readonly property alias monitors: adapter.monitors
    readonly property alias drawers: adapter.drawers
    readonly property alias launcher: adapter.launcher
    readonly property alias fileManager: adapter.fileManager
    readonly property alias dashboard: adapter.dashboard
    readonly property alias notifications: adapter.notifications
    readonly property alias osd: adapter.osd
    readonly property alias session: adapter.session
    readonly property alias sidebar: adapter.sidebar
    readonly property alias utilities: adapter.utilities
    readonly property alias lock: adapter.lock
    readonly property alias nexus: adapter.nexus
    readonly property alias paths: adapter.paths
    readonly property alias theming: adapter.theming
    property alias keybinds: adapter.keybinds
    readonly property alias services: adapter.services

    property bool loaded: false
    property string loadError: ""

    // Set while batchUpdate() applies several property changes so FileView
    // writes once after all edits instead of after each property change.
    property bool _adapterWritesSuspended: false

    property var _screenLayers: ({})
    property var _screenProxies: ({})

    function _ensureScreenLayer(name: string): var {
        if (root._screenLayers[name])
            return root._screenLayers[name];
        const layerPath = root.configDir + "/monitors/" + name + "/config.json";
        const layer = screenLayerComponent.createObject(root, { path: layerPath });
        if (!layer)
            return null;
        root._screenLayers[name] = layer;
        return layer;
    }

    function forScreen(screenName): var {
        if (typeof screenName === "string" && screenName.length === 0)
            return adapter;
        if (!ScreenConfig.isValidScreenName(screenName)) {
            if (root._screenProxies._invalid)
                return root._screenProxies._invalid;
            const fallback = ScreenConfig.makeRoot(adapter, null);
            root._screenProxies._invalid = fallback;
            return fallback;
        }
        if (root._screenProxies[screenName])
            return root._screenProxies[screenName];
        const layer = root._ensureScreenLayer(screenName);
        const proxy = ScreenConfig.makeRoot(adapter, layer);
        root._screenProxies[screenName] = proxy;
        return proxy;
    }

    function screenError(screenName): string {
        if (typeof screenName === "string" && screenName.length === 0)
            return root.loadError;
        if (!ScreenConfig.isValidScreenName(screenName))
            return "invalid screen name";
        const layer = root._screenLayers[screenName];
        return layer ? String(layer.loadError ?? "") : "";
    }

    function resetScreenOption(screenName, dottedPath): void {
        if (!ScreenConfig.isValidScreenName(screenName))
            return;
        const layer = root._screenLayers[screenName];
        if (!layer || String(layer.loadError ?? "").length > 0)
            return;
        const current = layer.overrides && typeof layer.overrides === "object" ? layer.overrides : {};
        layer.writeOverrides(ScreenConfig.deleteAtPath(current, String(dottedPath ?? "")));
    }

    function resetScreen(screenName): void {
        if (!ScreenConfig.isValidScreenName(screenName))
            return;
        const layer = root._screenLayers[screenName];
        if (!layer || String(layer.loadError ?? "").length > 0)
            return;
        layer.writeOverrides({});
    }

    function isGlobalOnly(dottedPath): bool {
        return ScreenConfig.isGlobalOnly(String(dottedPath ?? ""));
    }

    function readGlobalPath(dottedPath): var {
        const path = String(dottedPath ?? "");
        if (path.length === 0)
            return undefined;
        const parts = path.split(".");
        let current = adapter;
        for (let i = 0; i < parts.length; i++) {
            if (parts[i].length === 0 || current === null || typeof current !== "object")
                return undefined;
            try {
                current = current[parts[i]];
            } catch (error) {
                return undefined;
            }
            if (typeof current === "undefined")
                return undefined;
        }
        return typeof current === "function" ? undefined : current;
    }

    // Apply several adapter property changes and persist them with a single
    // FileView.writeAdapter() call. Writing on every property change can race
    // with FileView's asynchronous save/reload cycle and drop some values.
    function batchUpdate(update): void {
        if (typeof update !== "function")
            return;
        const wasSuspended = root._adapterWritesSuspended;
        root._adapterWritesSuspended = true;
        try {
            update();
        } finally {
            root._adapterWritesSuspended = wasSuspended;
            if (!wasSuspended)
                configFile.writeAdapter();
        }
    }

    function hasScreenOverride(screenName: string, dottedPath: string): bool {
        if (typeof screenName !== "string" || screenName.length === 0)
            return false;
        if (!ScreenConfig.isValidScreenName(screenName))
            return false;
        const path = String(dottedPath ?? "");
        if (path.length === 0 || ScreenConfig.isGlobalOnly(path) || ScreenConfig.isObjectPath(path))
            return false;
        const layer = root._screenLayers[screenName];
        if (!layer || String(layer.loadError ?? "").length > 0)
            return false;
        const globalValue = root.readGlobalPath(path);
        if (typeof globalValue === "undefined")
            return false;
        return ScreenConfig.hasOverride(layer.overrides, path, globalValue);
    }

    FileView {
        id: configFile
        path: root.configPath
        watchChanges: true
        blockLoading: true
        printErrors: false

        onFileChanged: reload()
        onAdapterUpdated: {
            if (!root._adapterWritesSuspended)
                writeAdapter();
        }
        onLoaded: {
            // Upgrade an older config.json once so newly added sections get
            // written back with their defaults; later reloads never rewrite.
            if (!root.loaded) {
                try {
                    const data = JSON.parse(text() || "{}");
                    if (!("general" in data) || !("lock" in data) || !("utilities" in data))
                        writeAdapter();
                } catch (error) {
                    // parse errors are surfaced through onLoadFailed
                }
            }
            root.loaded = true;
            root.loadError = "";
        }
        onLoadFailed: err => {
            if (err !== FileViewError.FileNotFound)
                root.loadError = String(err);
        }

        JsonAdapter {
            id: adapter

            property JsonObject appearance: JsonObject {
                property string mode: "dark"
                property string schemeType: "scheme-tonal-spot"
                property string schemeName: "dynamic"
                property string schemeFlavour: "default"
                property real contrast: 0.0
                property string wallpaper: ""
                property string wallpaperDir: ""
                property string avatar: ""
                property var customSeed: null
                property real animScale: 1.0
                property string curvePreset: "material"
                property int frameThickness: 12
                property int frameRadius: 28
                property string fontUi: "Rubik"
                property string fontMono: "JetBrains Mono"

                property JsonObject transparency: JsonObject {
                    property bool enabled: false
                    property real base: 0.85
                    property real layers: 0.4
                }
            }

            property JsonObject general: JsonObject {
                property string logo: ""
                property string language: ""

                property JsonObject apps: JsonObject {
                    property list<string> terminal: ["foot"]
                    property list<string> audio: ["pwvucontrol"]
                    property list<string> playback: ["mpv"]
                    property list<string> explorer: ["thunar"]
                }

                property JsonObject idle: JsonObject {
                    property bool lockBeforeSleep: true
                    property bool inhibitWhenAudio: true
                    property bool inhibitWhenCharging: false
                    property var timeouts: [
                        {
                            enabled: true,
                            timeout: 180,
                            idleAction: "lock",
                            returnAction: null,
                            inhibitWhenAudio: false,
                            inhibitWhenCharging: false,
                            respectInhibitors: true
                        },
                        {
                            enabled: true,
                            timeout: 300,
                            idleAction: "dpms off",
                            returnAction: "dpms on",
                            inhibitWhenAudio: false,
                            inhibitWhenCharging: false,
                            respectInhibitors: true
                        },
                        {
                            enabled: true,
                            timeout: 600,
                            idleAction: ["suspendThenHibernate"],
                            returnAction: null,
                            inhibitWhenAudio: false,
                            inhibitWhenCharging: false,
                            respectInhibitors: true
                        }
                    ]
                }

                property JsonObject battery: JsonObject {
                    property int criticalLevel: 3
                    property var warnLevels: [
                        {
                            level: 20,
                            title: "Low battery",
                            message: "You might want to plug in a charger",
                            icon: "battery_android_frame_2",
                            critical: false
                        },
                        {
                            level: 10,
                            title: "Did you see the previous message?",
                            message: "You should probably plug in a charger now",
                            icon: "battery_android_frame_1",
                            critical: false
                        },
                        {
                            level: 5,
                            title: "Critical battery level",
                            message: "PLUG THE CHARGER RIGHT NOW!!",
                            icon: "battery_android_alert",
                            critical: true
                        }
                    ]
                }

                property bool showOverFullscreen: false
                property real mediaGifSpeedAdjustment: 300
                property real sessionGifSpeed: 0.7
            }

            property JsonObject background: JsonObject {
                property bool enabled: true
                property bool wallpaperEnabled: true
                property string wallpaperTransition: "crossfade"

                property JsonObject desktopClock: JsonObject {
                    property bool enabled: false
                    property real scale: 1.0
                    property string position: "bottom-right"
                    property bool invertColors: false

                    property JsonObject background: JsonObject {
                        property bool enabled: false
                        property real opacity: 0.7
                        property bool blur: true
                    }

                    property JsonObject shadow: JsonObject {
                        property bool enabled: true
                        property real opacity: 0.7
                        property real blur: 0.4
                    }
                }

                property JsonObject visualiser: JsonObject {
                    property bool enabled: false
                    property bool autoHide: true
                    property bool blur: false
                    property real rounding: 1
                    property real spacing: 1
                    property real centerGap: 0.2
                }
            }

            property JsonObject bar: JsonObject {
                property string edge: "left"
                property int thickness: 64
                property bool autoHide: false
                property bool showOnHover: true
                property int dragThreshold: 20
                property list<string> modules: [
                    "launcher",
                    "workspaces",
                    "activeWindow",
                    "spacer",
                    "tray",
                    "status",
                    "clock",
                    "power"
                ]
                property list<string> disabled: []
                property string workspaceStyle: "shapes"
                property int workspaceCount: 5
                property string clockFormat: "24h"
                property bool showDate: false

                property JsonObject popouts: JsonObject {
                    property bool activeWindow: true
                    property bool tray: true
                    property bool statusIcons: true
                }

                property JsonObject workspaces: JsonObject {
                    property bool activeIndicator: true
                    property bool activeTrail: true
                    property bool occupiedBg: false
                    property bool showUnoccupied: true
                    property bool perMonitor: true
                    property bool showWindows: true
                    property int maxWindowIcons: 3
                    property bool showWindowsOnSpecialWorkspaces: true
                    property string displayType: "shapes"
                    property string specialDisplayType: "icons"
                    property string label: ""
                    property string occupiedLabel: ""
                    property string activeLabel: ""
                    property string capitalisation: "preserve"
                    property var workspaceIcons: []
                    property var specialWorkspaceIcons: []
                    property var windowIcons: []
                    property var ignoredTags: []
                }

                property JsonObject activeWindow: JsonObject {
                    property bool showTitle: true
                    property bool showOnHover: false
                    property bool compact: false
                    property bool inverted: false
                }

                property JsonObject tray: JsonObject {
                    property bool background: true
                    property bool recolour: false
                    property bool compact: false
                    property var iconSubs: []
                    property var hiddenIcons: []
                }

                property JsonObject clock: JsonObject {
                    property bool background: false
                    property bool showIcon: true
                    property bool showSeconds: false
                }

                property list<string> statusIcons: [
                    "lockStatus",
                    "network",
                    "bluetooth",
                    "audio",
                    "battery",
                    "microphone",
                    "kbLayout"
                ]
                property list<string> statusDisabled: ["microphone", "kbLayout"]

                property JsonObject scrollActions: JsonObject {
                    property bool workspaces: true
                    property bool volume: true
                    property bool brightness: true
                }
            }

            property JsonObject monitors: JsonObject {
                property string main: ""
                property var barHidden: []
                property string popups: "focused"
            }

            property JsonObject drawers: JsonObject {
                property bool openOnHover: true
                property int hoverDelayMs: 150
                property int launcherWidth: 720
                property int controlCenterWidth: 408
            }

            property JsonObject launcher: JsonObject {
                property int maxResults: 4
                property bool showChips: true
                property bool enabled: true
                property bool showOnHover: false
                property int maxWallpapers: 9
                property string specialPrefix: "@"
                property bool enableDangerousActions: false
                property int dragThreshold: 50
                property bool vimKeybinds: false
                property list<string> favouriteApps: []
                property list<string> hiddenApps: []

                property JsonObject prefixes: JsonObject {
                    property string actions: ">"
                    property string calc: "="
                    property string emoji: ":"
                }

                property JsonObject useFuzzy: JsonObject {
                    property bool apps: false
                    property bool actions: false
                    property bool schemes: false
                    property bool variants: false
                    property bool wallpapers: false
                }

                property var actions: []

                property JsonObject wallpapers: JsonObject {
                    property string dir: "~/Pictures/walls"
                    property int columns: 4
                    property int rows: 2
                    property string aspect: "16:10"
                    property bool showPalettePreview: true
                }
            }

            property JsonObject fileManager: JsonObject {
                property string startDir: "~"
                property string view: "list"
                property bool showHidden: false
                property bool showPreview: true
                property string sortBy: "name"
                property bool sortDescending: false
            }

            property JsonObject dashboard: JsonObject {
                property bool enabled: true
                property bool openOnHover: true
                property bool showOnHover: true
                property int dragThreshold: 50
                property int mediaUpdateInterval: 500
                property bool showDashboard: true
                property bool showMedia: true
                property bool showPerformance: true
                property bool showWeather: true
                property bool showClockSeconds: false

                property JsonObject weather: JsonObject {
                    property bool enabled: true
                    property string city: ""
                    property var lat: null
                    property var lon: null
                    property string unit: "metric"
                    property int refreshMin: 30
                }

                property JsonObject resources: JsonObject {
                    property int intervalMs: 2000
                    property list<string> show: ["cpu", "ram", "storage"]
                    property bool sparklines: true
                    property bool barModule: false
                }

                property JsonObject performance: JsonObject {
                    property bool showCpu: true
                    property bool showGpu: true
                    property bool showMemory: true
                    property bool showStorage: true
                    property bool showNetwork: true
                    property bool showBattery: true
                }
            }

            property JsonObject notifications: JsonObject {
                property string position: "top-right"
                property int timeoutMs: 6000
                property bool doNotDisturb: false

                property bool expire: true
                property string fullscreen: "on"
                property int fullscreenExpireTimeout: 2000
                property bool actionOnClick: false
                property real clearThreshold: 0.3
                property int expandThreshold: 20
                property int groupPreviewNum: 3
                property bool openExpanded: false
            }

            property JsonObject osd: JsonObject {
                property bool enabled: true
                property int hideDelay: 2000
                property bool enableBrightness: true
                property bool enableMicrophone: false
                property bool showOnHover: true
            }

            property JsonObject session: JsonObject {
                property bool enabled: true
                property int dragThreshold: 30
                property bool vimKeybinds: false

                property JsonObject icons: JsonObject {
                    property string logout: "logout"
                    property string shutdown: "power_settings_new"
                    property string hibernate: "downloading"
                    property string reboot: "cached"
                }

                property JsonObject commands: JsonObject {
                    property list<string> logout: ["logout"]
                    property list<string> shutdown: ["poweroff"]
                    property list<string> hibernate: ["hibernate"]
                    property list<string> reboot: ["reboot"]
                }
            }

            property JsonObject sidebar: JsonObject {
                property bool enabled: true
                property bool showOnHover: false
                property int minHoverThreshold: 200
                property int dragThreshold: 80
            }

            property JsonObject utilities: JsonObject {
                property bool enabled: true
                property int maxToasts: 4
                property bool showOnHover: true

                property JsonObject toasts: JsonObject {
                    property string fullscreen: "off"
                    property bool configLoaded: true
                    property bool chargingChanged: true
                    property bool gameModeChanged: true
                    property bool dndChanged: true
                    property bool audioOutputChanged: true
                    property bool audioInputChanged: true
                    property bool capsLockChanged: true
                    property bool numLockChanged: true
                    property bool kbLayoutChanged: true
                    property bool kbLimit: true
                    property bool vpnChanged: true
                    property bool nowPlaying: false
                }

                property JsonObject vpn: JsonObject {
                    property bool enabled: false
                    property string selectedProvider: ""
                    property var providers: []
                }

                property JsonObject cards: JsonObject {
                    property bool keepAwake: true
                    property bool recorder: true
                    property bool quickToggles: true
                }

                property var quickToggles: [
                    { id: "wifi", enabled: true },
                    { id: "bluetooth", enabled: true },
                    { id: "mic", enabled: true },
                    { id: "settings", enabled: true },
                    { id: "gameMode", enabled: true },
                    { id: "wallpaperPlaying", enabled: true },
                    { id: "dnd", enabled: true },
                    { id: "vpn", enabled: false }
                ]

                property JsonObject gameMode: JsonObject {
                    property var options: ({
                        "animations:enabled": 0,
                        "decoration:shadow:enabled": 0,
                        "decoration:blur:enabled": 0,
                        "general:gaps_in": 0,
                        "general:gaps_out": 0,
                        "general:border_size": 1,
                        "decoration:rounding": 0,
                        "general:allow_tearing": 1
                    })
                }
            }

            property JsonObject lock: JsonObject {
                property bool enabled: true
                property bool hidden: false
                property bool useWallpaper: false
                property bool recolourLogo: true
                property bool enableFprint: true
                property int maxFprintTries: 3
                property bool enableFaceAuth: true
                property int maxFaceAuthTries: 3
                property string faceAuthProvider: "howdy"
                property bool triggerFaceAuthOnWake: true
                property bool hideNotifs: false
                property bool enableSessionControls: false
            }

            property JsonObject nexus: JsonObject {
                property int wallpapersPerRow: 4
                property int maxNetworksShown: 5
                property int networkRescanInterval: 15000
            }

            property JsonObject paths: JsonObject {
                property string lyricsDir: "~/Music/Lyrics/"
                property string sessionGif: ""
                property string mediaGif: ""
                property string noNotifsPic: ""
                property string lockNoNotifsPic: ""
            }

            property JsonObject theming: JsonObject {
                property JsonObject apply: JsonObject {
                    property bool quickshell: true
                    property bool hyprland: true
                    property bool kitty: true
                    property bool starship: true
                    property bool gtkqt: true
                    property bool btop: false
                }
            }

            property var keybinds: ({})

            property JsonObject services: JsonObject {
                property bool weather: false
                property bool battery: true

                property string weatherLocation: ""
                property string weatherUnits: "auto"
                property string sensorUnits: "celsius"
                property string dataUnits: "binary"
                property string clockFormat: "auto"
                property string gpuType: "auto"
                property int visualiserBars: 60
                property real audioIncrement: 0.1
                property real brightnessIncrement: 0.1
                property real maxVolume: 1.0
                property bool smartScheme: true
                property string defaultPlayer: "Spotify"
                property var playerAliases: [
                    { from: "com.github.th_ch.youtube_music", to: "YT Music" }
                ]
                property string lyricsBackend: "auto"
            }
        }
    }

    // Lazily created per-screen overlays: SparseJsonLayer.qml owns each
    // monitors/<screen>/config.json file.
    Component {
        id: screenLayerComponent
        SparseJsonLayer {}
    }

    // Create config.json with defaults if it does not exist yet.
    Process {
        id: mkdirProc
        running: false
        command: ["mkdir", "-p", root.configDir]
        onExited: (exitCode, exitStatus) => {
            if (exitCode === 0 && !configFile.loaded) {
                configFile.writeAdapter();
                root.loaded = true;
            }
        }
    }

    Component.onCompleted: {
        if (!configFile.loaded)
            mkdirProc.running = true;
    }
}
