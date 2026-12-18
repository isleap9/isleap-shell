import QtQuick
import Quickshell
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services
import qs.modules.settings
import "services"
import "../SettingsDefaults.js" as Defaults

// Services settings: optional services, global polling/media/input/tuning
// cards and a read-only live status overview.
ColumnLayout {
    id: root
    readonly property var screenTokens: Appearance.forScreen(QsWindow.window && QsWindow.window.screen ? QsWindow.window.screen.name : "")

    spacing: 16

    readonly property var statusItems: [
        {
            label: "Wi-Fi",
            icon: Network.icon,
            value: !Network.wifiHardwareEnabled
                ? "No adapter"
                : Network.connected
                    ? (Network.activeName || "Connected")
                    : Network.wifiEnabled ? "Disconnected" : "Off"
        },
        {
            label: "Bluetooth",
            icon: Bluetooth.icon,
            value: !Bluetooth.available
                ? "Unavailable"
                : Bluetooth.enabled
                    ? (Bluetooth.connected ? "Connected" : "On")
                    : "Off"
        },
        {
            label: "Audio",
            icon: Audio.icon,
            value: Audio.available
                ? Audio.percent + "%" + (Audio.muted ? " (muted)" : "")
                : "Unavailable"
        },
        {
            label: "Brightness",
            icon: "brightness_6",
            value: Brightness.available
                ? Brightness.percent + "%" + (Brightness.backend.length > 0 ? " · " + Brightness.backend : "")
                : "Unavailable"
        },
        {
            label: "Battery",
            icon: Battery.icon,
            value: Battery.available
                ? Battery.percent + "%" + (Battery.charging ? " (charging)" : "")
                : "No battery"
        },
        {
            label: "Notifications",
            icon: "notifications",
            value: Notifs.count + " stored"
        }
    ]

    function resetPage(): void {
        if (SettingsScope.isScreen)
            return;
        // JsonObject properties cannot be reassigned as plain JS objects, so
        // deep-clone defaults and write every field through global Config in
        // one synchronous batch.
        const servicesDefaults = JSON.parse(JSON.stringify(Defaults.services));
        const dashboardDefaults = JSON.parse(JSON.stringify(Defaults.dashboard));
        const nexusDefaults = JSON.parse(JSON.stringify(Defaults.nexus));
        const playerAliases = JSON.parse(JSON.stringify(Defaults.services.playerAliases));
        Config.batchUpdate(() => {
            Config.services.weather = servicesDefaults.weather;
            Config.services.battery = servicesDefaults.battery;
            Config.services.lyricsBackend = servicesDefaults.lyricsBackend;
            Config.services.defaultPlayer = servicesDefaults.defaultPlayer;
            Config.services.playerAliases = playerAliases;
            Config.services.audioIncrement = servicesDefaults.audioIncrement;
            Config.services.brightnessIncrement = servicesDefaults.brightnessIncrement;
            Config.services.maxVolume = servicesDefaults.maxVolume;
            Config.services.visualiserBars = servicesDefaults.visualiserBars;
            Config.dashboard.mediaUpdateInterval = dashboardDefaults.mediaUpdateInterval;
            Config.dashboard.resources.intervalMs = dashboardDefaults.resources.intervalMs;
            Config.nexus.networkRescanInterval = nexusDefaults.networkRescanInterval;
            Config.paths.lyricsDir = Defaults.paths.lyricsDir;
        });
    }

    Card {
        Layout.fillWidth: true
        title: "Optional services"
        subtitle: "Enable or hide optional shell services."

        SettingRow {
            Layout.fillWidth: true
            label: "Battery status"
            description: "Show the battery icon in the bar status capsule when a battery is present."

            M3Switch {
                checked: Config.services.battery
                onToggled: checked => Config.services.battery = checked
            }
        }

        SettingRow {
            Layout.fillWidth: true
            label: "Weather service"
            description: "Optional weather service preference. The live weather card is configured on the Dashboard page."

            M3Switch {
                checked: Config.services.weather
                onToggled: checked => Config.services.weather = checked
            }
        }
    }

    ServicesPollingCard {
        Layout.fillWidth: true
    }

    ServicesMediaCard {
        Layout.fillWidth: true
    }

    ServicesInputCard {
        Layout.fillWidth: true
    }

    ServicesTuningCard {
        Layout.fillWidth: true
    }

    Card {
        Layout.fillWidth: true
        title: "Live status"
        subtitle: "Current state reported by the running shell services."

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 8

            Repeater {
                model: root.statusItems

                delegate: SettingRow {
                    required property var modelData

                    Layout.fillWidth: true
                    label: modelData.label
                    icon: modelData.icon

                    Text {
                        text: modelData.value
                        color: Colors.on_surface_variant
                        font.family: screenTokens.fonts.ui
                        font.pixelSize: screenTokens.fonts.secondary
                        font.weight: screenTokens.fonts.weightMedium
                    }
                }
            }
        }
    }
}
