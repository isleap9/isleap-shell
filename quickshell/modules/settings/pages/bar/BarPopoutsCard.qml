import QtQuick
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services
import qs.modules.settings

// Floating click popout switches for bar items on the active scope.
Card {
    id: root
    readonly property var cfg: SettingsScope.config

    title: "Popouts"
    subtitle: "Choose which bar items open floating click popouts on this monitor."

    SettingRow {
        Layout.fillWidth: true
        scopePath: "bar.popouts.activeWindow"
        label: "Active window popout"
        description: "Click the active window module to open a floating popout with the window title, class, preview and window info. Off makes the module non-clickable."

        M3Switch {
            checked: cfg.bar.popouts.activeWindow
            onToggled: checked => cfg.bar.popouts.activeWindow = checked
        }
    }

    SettingRow {
        Layout.fillWidth: true
        scopePath: "bar.popouts.tray"
        label: "Tray popout"
        description: "Right-click a tray icon, or click an icon that only exposes a menu, to open its menu popout. Off falls back to the app's native secondary or activate action."

        M3Switch {
            checked: cfg.bar.popouts.tray
            onToggled: checked => cfg.bar.popouts.tray = checked
        }
    }

    SettingRow {
        Layout.fillWidth: true
        scopePath: "bar.popouts.statusIcons"
        label: "Status icon popouts"
        description: "Click network, Bluetooth, audio or microphone, battery, lock key and keyboard layout icons in the status capsule to open their floating popout. Off leaves them informational."

        M3Switch {
            checked: cfg.bar.popouts.statusIcons
            onToggled: checked => cfg.bar.popouts.statusIcons = checked
        }
    }
}
