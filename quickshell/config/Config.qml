pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Global user settings, synced with ~/.config/isleap-shell/config.json.
// Missing keys keep the defaults declared below; edits from QML are written
// back to disk and external edits reload automatically.
Singleton {
    id: root

    readonly property string configDir: Quickshell.env("HOME") + "/.config/isleap-shell"
    readonly property string configPath: configDir + "/config.json"

    readonly property alias appearance: adapter.appearance
    readonly property alias bar: adapter.bar
    readonly property alias monitors: adapter.monitors
    readonly property alias drawers: adapter.drawers
    readonly property alias launcher: adapter.launcher
    readonly property alias fileManager: adapter.fileManager
    readonly property alias dashboard: adapter.dashboard
    readonly property alias notifications: adapter.notifications
    readonly property alias theming: adapter.theming
    property alias keybinds: adapter.keybinds
    readonly property alias services: adapter.services

    FileView {
        id: configFile
        path: root.configPath
        watchChanges: true
        blockLoading: true
        printErrors: false

        onFileChanged: reload()
        onAdapterUpdated: writeAdapter()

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

                property JsonObject workspaces: JsonObject {
                    property bool activeIndicator: true
                    property bool activeTrail: true
                    property bool occupiedBg: false
                    property bool showUnoccupied: true
                    property bool perMonitor: true
                    property bool showWindows: true
                    property int maxWindowIcons: 3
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
                property JsonObject prefixes: JsonObject {
                    property string actions: ">"
                    property string calc: "="
                    property string emoji: ":"
                }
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
            }
        }
    }

    // Create config.json with defaults if it does not exist yet.
    Process {
        id: mkdirProc
        running: false
        command: ["mkdir", "-p", root.configDir]
        onExited: (exitCode, exitStatus) => {
            if (exitCode === 0 && !configFile.loaded)
                configFile.writeAdapter();
        }
    }

    Component.onCompleted: {
        if (!configFile.loaded)
            mkdirProc.running = true;
    }
}
