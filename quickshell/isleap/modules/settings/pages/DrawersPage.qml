import QtQuick
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services
import qs.modules.settings
import "../SettingsDefaults.js" as Defaults

// Drawer settings: hover behavior, hover delay and drawer widths.
ColumnLayout {
    id: root

    spacing: 16

    function resetPage(): void {
        Config.drawers.openOnHover = Defaults.drawers.openOnHover;
        Config.drawers.hoverDelayMs = Defaults.drawers.hoverDelayMs;
        Config.drawers.launcherWidth = Defaults.drawers.launcherWidth;
        Config.drawers.controlCenterWidth = Defaults.drawers.controlCenterWidth;
    }

    Card {
        Layout.fillWidth: true
        title: "Hover behavior"
        subtitle: "When enabled, hovering the launcher button or a status icon opens its drawer after the delay."

        SettingRow {
            Layout.fillWidth: true
            label: "Open on hover"
            description: "Open drawers when hovering their bar controls."

            M3Switch {
                checked: Config.drawers.openOnHover
                onToggled: checked => Config.drawers.openOnHover = checked
            }
        }

        SettingRow {
            Layout.fillWidth: true
            enabled: Config.drawers.openOnHover
            label: "Hover delay"
            description: "Milliseconds to wait before a hover opens the drawer."

            SettingsSlider {
                minimum: 0
                maximum: 600
                step: 25
                decimals: 0
                suffix: " ms"
                value: Config.drawers.hoverDelayMs
                sliderWidth: 200
                onMoved: value => Config.drawers.hoverDelayMs = Math.round(value)
            }
        }
    }

    Card {
        Layout.fillWidth: true
        title: "Drawer sizes"
        subtitle: "Widths apply live; the launcher and control center animate from their frame edge."

        SettingRow {
            Layout.fillWidth: true
            label: "Launcher width"
            description: "Maximum width of the bottom launcher drawer."

            SettingsSlider {
                minimum: 520
                maximum: 1000
                step: 10
                decimals: 0
                suffix: " px"
                value: Config.drawers.launcherWidth
                sliderWidth: 200
                onMoved: value => Config.drawers.launcherWidth = Math.round(value)
            }
        }

        SettingRow {
            Layout.fillWidth: true
            label: "Control center width"
            description: "Width of the full-height right control center drawer."

            SettingsSlider {
                minimum: 320
                maximum: 560
                step: 8
                decimals: 0
                suffix: " px"
                value: Config.drawers.controlCenterWidth
                sliderWidth: 200
                onMoved: value => Config.drawers.controlCenterWidth = Math.round(value)
            }
        }
    }
}
