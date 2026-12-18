import QtQuick
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services
import qs.modules.settings

// Launcher opening behaviour for this monitor plus global-only advanced
// options. Per-monitor rows edit the active scope through SettingsScope.config;
// special prefix, dangerous actions and vim keybinds bind global Config and
// carry scope paths so monitor scope locks them as global-only.
Card {
    id: root
    readonly property var cfg: SettingsScope.config

    title: "Opening and behaviour"
    subtitle: "Control how the launcher opens on this monitor. Special prefix, dangerous actions and vim keybinds are global."

    SettingRow {
        Layout.fillWidth: true
        scopePath: "launcher.enabled"
        label: "Enable launcher"
        description: "Allow the launcher drawer to open from the bar or IPC on this monitor."

        M3Switch {
            checked: cfg.launcher.enabled
            onToggled: checked => cfg.launcher.enabled = checked
        }
    }

    SettingRow {
        Layout.fillWidth: true
        scopePath: "launcher.showOnHover"
        label: "Show on hover"
        description: "Open the launcher when hovering its edge of the frame."

        M3Switch {
            checked: cfg.launcher.showOnHover
            onToggled: checked => cfg.launcher.showOnHover = checked
        }
    }

    SettingRow {
        Layout.fillWidth: true
        scopePath: "launcher.dragThreshold"
        label: "Drag threshold"
        description: "Pixels dragged from the screen edge before the launcher starts opening."

        SettingsSlider {
            minimum: 0
            maximum: 200
            step: 5
            decimals: 0
            suffix: " px"
            value: cfg.launcher.dragThreshold
            sliderWidth: 200
            onMoved: value => cfg.launcher.dragThreshold = Math.round(value)
        }
    }

    SettingRow {
        Layout.fillWidth: true
        scopePath: "launcher.specialPrefix"
        label: "Special prefix"
        description: "Prefix character that switches the launcher into advanced app search fields such as @i or @e."

        SettingTextField {
            implicitWidth: 72
            maximumLength: 8
            placeholderText: "@"
            text: Config.launcher.specialPrefix
            onEdited: value => Config.launcher.specialPrefix = value
        }
    }

    SettingRow {
        Layout.fillWidth: true
        scopePath: "launcher.enableDangerousActions"
        label: "Dangerous actions"
        description: "Allow launcher actions that can shut down, reboot or otherwise change the system. Keep this off unless you trust your shell actions."

        M3Switch {
            checked: Config.launcher.enableDangerousActions
            onToggled: checked => Config.launcher.enableDangerousActions = checked
        }
    }

    SettingRow {
        Layout.fillWidth: true
        scopePath: "launcher.vimKeybinds"
        label: "Vim keybinds"
        description: "Use Ctrl+J/K or Ctrl+N/P to move focus through launcher results."

        M3Switch {
            checked: Config.launcher.vimKeybinds
            onToggled: checked => Config.launcher.vimKeybinds = checked
        }
    }
}
