import QtQuick
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services
import qs.modules.settings

// Wheel scroll actions over the bar strip for the active scope.
Card {
    id: root
    readonly property var cfg: SettingsScope.config

    title: "Scroll actions"
    subtitle: "Wheel actions over the bar strip. The first half along the bar adjusts volume, the second half adjusts brightness."

    SettingRow {
        Layout.fillWidth: true
        scopePath: "bar.scrollActions.workspaces"
        label: "Workspaces"
        description: "Scroll over the workspace capsule to switch to the next or previous workspace."

        M3Switch {
            checked: cfg.bar.scrollActions.workspaces
            onToggled: checked => cfg.bar.scrollActions.workspaces = checked
        }
    }

    SettingRow {
        Layout.fillWidth: true
        scopePath: "bar.scrollActions.volume"
        label: "Volume"
        description: "Scroll on the first half of the bar to raise or lower the output volume."

        M3Switch {
            checked: cfg.bar.scrollActions.volume
            onToggled: checked => cfg.bar.scrollActions.volume = checked
        }
    }

    SettingRow {
        Layout.fillWidth: true
        scopePath: "bar.scrollActions.brightness"
        label: "Brightness"
        description: "Scroll on the second half of the bar to raise or lower screen brightness."

        M3Switch {
            checked: cfg.bar.scrollActions.brightness
            onToggled: checked => cfg.bar.scrollActions.brightness = checked
        }
    }
}
