import QtQuick
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services
import qs.modules.settings

// Global-only status toast preferences. Rows bind global Config directly and
// carry utilities.toasts.* scope paths so monitor scope locks them as global-only.
Card {
    id: root

    title: "Status toasts"
    subtitle: "Status toast preferences are global and notify you about shell and system events."

    readonly property var fullscreenOptions: [
        { value: "off", label: "Off" },
        { value: "important", label: "Important only" },
        { value: "all", label: "All" }
    ]

    SettingRow {
        Layout.fillWidth: true
        scopePath: "utilities.toasts.fullscreen"
        label: "Fullscreen toasts"
        description: "Choose which status toasts appear while a fullscreen window is focused."

        SettingDropdown {
            implicitWidth: 180
            options: root.fullscreenOptions
            current: Config.utilities.toasts.fullscreen
            onSelected: value => Config.utilities.toasts.fullscreen = value
        }
    }

    SettingRow {
        Layout.fillWidth: true
        scopePath: "utilities.toasts.configLoaded"
        label: "Config loaded"
        description: "Show a toast when the shell has loaded its configuration."

        M3Switch {
            checked: Config.utilities.toasts.configLoaded
            onToggled: checked => Config.utilities.toasts.configLoaded = checked
        }
    }

    SettingRow {
        Layout.fillWidth: true
        scopePath: "utilities.toasts.chargingChanged"
        label: "Charging changed"
        description: "Show a toast when the charger is connected or disconnected."

        M3Switch {
            checked: Config.utilities.toasts.chargingChanged
            onToggled: checked => Config.utilities.toasts.chargingChanged = checked
        }
    }

    SettingRow {
        Layout.fillWidth: true
        scopePath: "utilities.toasts.gameModeChanged"
        label: "Game mode changed"
        description: "Show a toast when game mode is enabled or disabled."

        M3Switch {
            checked: Config.utilities.toasts.gameModeChanged
            onToggled: checked => Config.utilities.toasts.gameModeChanged = checked
        }
    }

    SettingRow {
        Layout.fillWidth: true
        scopePath: "utilities.toasts.dndChanged"
        label: "Do not disturb changed"
        description: "Show a toast when do not disturb is toggled."

        M3Switch {
            checked: Config.utilities.toasts.dndChanged
            onToggled: checked => Config.utilities.toasts.dndChanged = checked
        }
    }

    SettingRow {
        Layout.fillWidth: true
        scopePath: "utilities.toasts.audioOutputChanged"
        label: "Audio output changed"
        description: "Show a toast when the default audio output device changes."

        M3Switch {
            checked: Config.utilities.toasts.audioOutputChanged
            onToggled: checked => Config.utilities.toasts.audioOutputChanged = checked
        }
    }

    SettingRow {
        Layout.fillWidth: true
        scopePath: "utilities.toasts.audioInputChanged"
        label: "Audio input changed"
        description: "Show a toast when the default audio input device changes."

        M3Switch {
            checked: Config.utilities.toasts.audioInputChanged
            onToggled: checked => Config.utilities.toasts.audioInputChanged = checked
        }
    }

    SettingRow {
        Layout.fillWidth: true
        scopePath: "utilities.toasts.capsLockChanged"
        label: "Caps Lock changed"
        description: "Show a toast when Caps Lock is enabled or disabled."

        M3Switch {
            checked: Config.utilities.toasts.capsLockChanged
            onToggled: checked => Config.utilities.toasts.capsLockChanged = checked
        }
    }

    SettingRow {
        Layout.fillWidth: true
        scopePath: "utilities.toasts.numLockChanged"
        label: "Num Lock changed"
        description: "Show a toast when Num Lock is enabled or disabled."

        M3Switch {
            checked: Config.utilities.toasts.numLockChanged
            onToggled: checked => Config.utilities.toasts.numLockChanged = checked
        }
    }

    SettingRow {
        Layout.fillWidth: true
        scopePath: "utilities.toasts.kbLayoutChanged"
        label: "Keyboard layout changed"
        description: "Show a toast when the active keyboard layout changes."

        M3Switch {
            checked: Config.utilities.toasts.kbLayoutChanged
            onToggled: checked => Config.utilities.toasts.kbLayoutChanged = checked
        }
    }

    SettingRow {
        Layout.fillWidth: true
        scopePath: "utilities.toasts.kbLimit"
        label: "Keyboard layout limit"
        description: "Show a warning when more than four XKB keyboard layouts are configured."

        M3Switch {
            checked: Config.utilities.toasts.kbLimit
            onToggled: checked => Config.utilities.toasts.kbLimit = checked
        }
    }

    SettingRow {
        Layout.fillWidth: true
        scopePath: "utilities.toasts.vpnChanged"
        label: "VPN changed"
        description: "Show a toast when the VPN connection state changes."

        M3Switch {
            checked: Config.utilities.toasts.vpnChanged
            onToggled: checked => Config.utilities.toasts.vpnChanged = checked
        }
    }

    SettingRow {
        Layout.fillWidth: true
        scopePath: "utilities.toasts.nowPlaying"
        label: "Now playing"
        description: "Show a toast when the playing track changes."

        M3Switch {
            checked: Config.utilities.toasts.nowPlaying
            onToggled: checked => Config.utilities.toasts.nowPlaying = checked
        }
    }
}
