import QtQuick
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services
import qs.modules.settings

// Per-monitor launcher result count and filter chip visibility. Rows edit the
// active scope through SettingsScope.config.
Card {
    id: root
    readonly property var cfg: SettingsScope.config

    title: "Results"
    subtitle: "How many matches the launcher shows at once."

    SettingRow {
        Layout.fillWidth: true
        scopePath: "launcher.maxResults"
        label: "Maximum results"
        description: "Number of result rows shown above the search field."

        SettingsSlider {
            minimum: 1
            maximum: 8
            step: 1
            decimals: 0
            value: cfg.launcher.maxResults
            sliderWidth: 200
            onMoved: value => cfg.launcher.maxResults = Math.round(value)
        }
    }

    SettingRow {
        Layout.fillWidth: true
        scopePath: "launcher.showChips"
        label: "Filter chips"
        description: "Show the All, Apps, Actions, Clipboard and Wallpapers chips."

        M3Switch {
            checked: cfg.launcher.showChips
            onToggled: checked => cfg.launcher.showChips = checked
        }
    }
}
