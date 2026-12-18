import QtQuick
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services
import qs.modules.settings

// Active window module title behaviour for the active scope.
Card {
    id: root
    readonly property var cfg: SettingsScope.config

    title: "Active window"
    subtitle: "The focused app icon and its window title."

    SettingRow {
        Layout.fillWidth: true
        scopePath: "bar.activeWindow.showTitle"
        label: "Show title"
        description: "Show the focused window title beside (or rotated along) the app icon."

        M3Switch {
            checked: cfg.bar.activeWindow.showTitle
            onToggled: checked => cfg.bar.activeWindow.showTitle = checked
        }
    }

    SettingRow {
        Layout.fillWidth: true
        scopePath: "bar.activeWindow.showOnHover"
        enabled: cfg.bar.activeWindow.showTitle
        label: "Show on hover"
        description: "Only expand the title while the pointer is over the active window module."

        M3Switch {
            checked: cfg.bar.activeWindow.showOnHover
            onToggled: checked => cfg.bar.activeWindow.showOnHover = checked
        }
    }

    SettingRow {
        Layout.fillWidth: true
        scopePath: "bar.activeWindow.compact"
        enabled: cfg.bar.activeWindow.showTitle
        label: "Compact"
        description: "Shorten titles like “App — Document” to the part after the separator."

        M3Switch {
            checked: cfg.bar.activeWindow.compact
            onToggled: checked => cfg.bar.activeWindow.compact = checked
        }
    }

    SettingRow {
        Layout.fillWidth: true
        scopePath: "bar.activeWindow.inverted"
        enabled: cfg.bar.activeWindow.showTitle
        label: "Inverted"
        description: "Swap the title and icon order (horizontal) or rotate the title the other way (vertical)."

        M3Switch {
            checked: cfg.bar.activeWindow.inverted
            onToggled: checked => cfg.bar.activeWindow.inverted = checked
        }
    }
}
