import QtQuick
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services
import qs.modules.settings

// System tray capsule basics for the active scope.
Card {
    id: root
    readonly property var cfg: SettingsScope.config

    title: "Tray"
    subtitle: "System tray icons from StatusNotifierItem applications."

    SettingRow {
        Layout.fillWidth: true
        scopePath: "bar.tray.background"
        label: "Background"
        description: "Draw a rounded capsule behind the tray icons."

        M3Switch {
            checked: cfg.bar.tray.background
            onToggled: checked => cfg.bar.tray.background = checked
        }
    }

    SettingRow {
        Layout.fillWidth: true
        scopePath: "bar.tray.recolour"
        label: "Recolour icons"
        description: "Tint tray icons with the theme primary colour."

        M3Switch {
            checked: cfg.bar.tray.recolour
            onToggled: checked => cfg.bar.tray.recolour = checked
        }
    }

    SettingRow {
        Layout.fillWidth: true
        scopePath: "bar.tray.compact"
        label: "Compact"
        description: "Collapse the tray into an expand button that opens the icons on hover."

        M3Switch {
            checked: cfg.bar.tray.compact
            onToggled: checked => cfg.bar.tray.compact = checked
        }
    }
}
