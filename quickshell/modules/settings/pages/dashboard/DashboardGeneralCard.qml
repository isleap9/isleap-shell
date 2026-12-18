import QtQuick
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services
import qs.modules.settings

// Dashboard opening behaviour, tabs and the global media polling interval.
// Per-monitor rows edit the active scope through SettingsScope.config;
// mediaUpdateInterval is global-only and binds Config directly.
Card {
    id: root
    readonly property var cfg: SettingsScope.config

    title: "Dashboard"
    subtitle: "Top-edge tabbed dashboard: Dashboard, Media, Performance and Weather. Opening behaviour and tabs follow this monitor; the media update interval is global."

    SettingRow {
        Layout.fillWidth: true
        scopePath: "dashboard.enabled"
        label: "Enabled"
        description: "Allow opening the dashboard drawer from the top edge or IPC on this monitor."

        M3Switch {
            checked: cfg.dashboard.enabled
            onToggled: checked => cfg.dashboard.enabled = checked
        }
    }

    SettingRow {
        Layout.fillWidth: true
        scopePath: "dashboard.openOnHover"
        label: "Open on hover"
        description: "Open the dashboard when hovering the top frame edge (when the bar is not on top)."

        M3Switch {
            checked: cfg.dashboard.openOnHover
            onToggled: checked => cfg.dashboard.openOnHover = checked
        }
    }

    SettingRow {
        Layout.fillWidth: true
        scopePath: "dashboard.showOnHover"
        label: "Show on hover"
        description: "Reveal the dashboard when hovering the top frame edge. Both Open on hover and Show on hover must be enabled."

        M3Switch {
            checked: cfg.dashboard.showOnHover
            onToggled: checked => cfg.dashboard.showOnHover = checked
        }
    }

    SettingRow {
        Layout.fillWidth: true
        scopePath: "dashboard.dragThreshold"
        label: "Drag threshold"
        description: "Pixels dragged from the top frame edge before the dashboard opens or closes."

        SettingsSlider {
            minimum: 0
            maximum: 200
            step: 5
            decimals: 0
            suffix: " px"
            value: cfg.dashboard.dragThreshold
            sliderWidth: 200
            onMoved: value => cfg.dashboard.dragThreshold = Math.round(value)
        }
    }

    SettingRow {
        Layout.fillWidth: true
        scopePath: "dashboard.showDashboard"
        label: "Dashboard tab"
        description: "Profile, small weather, folding clock, calendar, resource rings and media mini card."

        M3Switch {
            checked: cfg.dashboard.showDashboard
            onToggled: checked => cfg.dashboard.showDashboard = checked
        }
    }

    SettingRow {
        Layout.fillWidth: true
        scopePath: "dashboard.showMedia"
        label: "Media tab"
        description: "Cover visualiser, now playing details, seek/transport controls and synced lyrics."

        M3Switch {
            checked: cfg.dashboard.showMedia
            onToggled: checked => cfg.dashboard.showMedia = checked
        }
    }

    SettingRow {
        Layout.fillWidth: true
        scopePath: "dashboard.showPerformance"
        label: "Performance tab"
        description: "CPU/GPU cards, memory, storage, network graph and battery tank."

        M3Switch {
            checked: cfg.dashboard.showPerformance
            onToggled: checked => cfg.dashboard.showPerformance = checked
        }
    }

    SettingRow {
        Layout.fillWidth: true
        scopePath: "dashboard.showWeather"
        label: "Weather tab"
        description: "Current conditions, sunrise/sunset, humidity, feels like, wind and 7-day forecast."

        M3Switch {
            checked: cfg.dashboard.showWeather
            onToggled: checked => cfg.dashboard.showWeather = checked
        }
    }

    SettingRow {
        Layout.fillWidth: true
        scopePath: "dashboard.showClockSeconds"
        label: "Clock seconds"
        description: "Show seconds (with dots) on the main tab folding clock."

        M3Switch {
            checked: cfg.dashboard.showClockSeconds
            onToggled: checked => cfg.dashboard.showClockSeconds = checked
        }
    }

    SettingRow {
        Layout.fillWidth: true
        scopePath: "dashboard.mediaUpdateInterval"
        label: "Media update interval"
        description: "How often the Media tab refreshes playback position while a player is playing. Global across monitors."

        SettingsSlider {
            minimum: 100
            maximum: 2000
            step: 50
            decimals: 0
            suffix: " ms"
            value: Config.dashboard.mediaUpdateInterval
            sliderWidth: 200
            onMoved: value => Config.dashboard.mediaUpdateInterval = Math.round(value)
        }
    }
}
