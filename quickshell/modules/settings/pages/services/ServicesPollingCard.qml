import QtQuick
import Quickshell
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services
import qs.modules.settings

// Global polling intervals for media/lyrics UI, resource sampling and Nexus
// network rescans. All rows are global-only and bind Config directly.
Card {
    id: root
    readonly property var screenTokens: Appearance.forScreen(QsWindow.window && QsWindow.window.screen ? QsWindow.window.screen.name : "")

    title: "Polling intervals"
    subtitle: "Global timing for media updates, system resource sampling and Nexus network rescans."

    SettingRow {
        Layout.fillWidth: true
        label: "Media update interval"
        description: "How often media playback position refreshes while a player is playing, in milliseconds. Used by the media/lyrics views; global across monitors."

        SettingsSlider {
            minimum: 100
            maximum: 2000
            step: 50
            decimals: 0
            suffix: " ms"
            value: Config.dashboard.mediaUpdateInterval
            sliderWidth: 200
            onMoved: value => {
                const next = Math.round(Number(value));
                if (isFinite(next) && next >= 100 && next <= 2000)
                    Config.dashboard.mediaUpdateInterval = next;
            }
        }
    }

    SettingRow {
        Layout.fillWidth: true
        label: "Resource poll interval"
        description: "How often CPU, GPU, RAM, storage and network usage readings are sampled, in milliseconds. Global across monitors."

        SettingsSlider {
            minimum: 500
            maximum: 10000
            step: 100
            decimals: 0
            suffix: " ms"
            value: Config.dashboard.resources.intervalMs
            sliderWidth: 200
            onMoved: value => {
                const next = Math.round(Number(value));
                if (isFinite(next) && next >= 500 && next <= 10000)
                    Config.dashboard.resources.intervalMs = next;
            }
        }
    }

    SettingRow {
        Layout.fillWidth: true
        label: "Network rescan interval"
        description: "How often the Nexus network list rescans available Wi-Fi networks, in milliseconds. Global across monitors."

        SettingsSlider {
            minimum: 5000
            maximum: 120000
            step: 1000
            decimals: 0
            suffix: " ms"
            value: Config.nexus.networkRescanInterval
            sliderWidth: 200
            onMoved: value => {
                const next = Math.round(Number(value));
                if (isFinite(next) && next >= 5000 && next <= 120000)
                    Config.nexus.networkRescanInterval = next;
            }
        }
    }
}
