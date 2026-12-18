import QtQuick
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services
import qs.modules.settings
import "../SettingsDefaults.js" as Defaults

// Drawer settings: hover behavior, hover delay and drawer widths. All rows
// edit the active monitor scope through SettingsScope.config and reset only
// restores global defaults.
ColumnLayout {
    id: root
    readonly property var cfg: SettingsScope.config

    spacing: 16

    function resetPage(): void {
        if (SettingsScope.isScreen)
            return;
        // JsonObject properties cannot be reassigned as plain JS objects, so
        // deep-clone defaults and apply every field through global Config in
        // one synchronous batch.
        const defaults = JSON.parse(JSON.stringify(Defaults.drawers));
        Config.batchUpdate(() => {
            Config.drawers.openOnHover = defaults.openOnHover;
            Config.drawers.hoverDelayMs = defaults.hoverDelayMs;
            Config.drawers.launcherWidth = defaults.launcherWidth;
            Config.drawers.controlCenterWidth = defaults.controlCenterWidth;
        });
    }

    Card {
        Layout.fillWidth: true
        title: "Hover behavior"
        subtitle: "When enabled, hovering the launcher button or a status icon opens its drawer after the delay."

        SettingRow {
            Layout.fillWidth: true
            scopePath: "drawers.openOnHover"
            label: "Open on hover"
            description: "Open drawers when hovering their bar controls."

            M3Switch {
                checked: cfg.drawers.openOnHover
                onToggled: checked => cfg.drawers.openOnHover = checked
            }
        }

        SettingRow {
            Layout.fillWidth: true
            scopePath: "drawers.hoverDelayMs"
            enabled: cfg.drawers.openOnHover
            label: "Hover delay"
            description: "Milliseconds to wait before a hover opens the drawer."

            SettingsSlider {
                minimum: 0
                maximum: 600
                step: 25
                decimals: 0
                suffix: " ms"
                value: cfg.drawers.hoverDelayMs
                sliderWidth: 200
                onMoved: value => cfg.drawers.hoverDelayMs = Math.round(value)
            }
        }
    }

    Card {
        Layout.fillWidth: true
        title: "Drawer sizes"
        subtitle: "Widths apply live on this monitor; the launcher and control center animate from their frame edge."

        SettingRow {
            Layout.fillWidth: true
            scopePath: "drawers.launcherWidth"
            label: "Launcher width"
            description: "Maximum width of the bottom launcher drawer."

            SettingsSlider {
                minimum: 520
                maximum: 1000
                step: 10
                decimals: 0
                suffix: " px"
                value: cfg.drawers.launcherWidth
                sliderWidth: 200
                onMoved: value => cfg.drawers.launcherWidth = Math.round(value)
            }
        }

        SettingRow {
            Layout.fillWidth: true
            scopePath: "drawers.controlCenterWidth"
            label: "Control center width"
            description: "Width of the full-height right control center drawer."

            SettingsSlider {
                minimum: 320
                maximum: 560
                step: 8
                decimals: 0
                suffix: " px"
                value: cfg.drawers.controlCenterWidth
                sliderWidth: 200
                onMoved: value => cfg.drawers.controlCenterWidth = Math.round(value)
            }
        }
    }
}
