import QtQuick
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services
import qs.modules.settings

// Toast position (per-monitor) plus global auto-dismiss timeout and DND.
Card {
    id: root
    readonly property var cfg: SettingsScope.config

    title: "Notification toasts"
    subtitle: "Toasts grow out of the chosen frame corner with flares. Position follows this monitor; timeout and do not disturb are global."

    readonly property var positions: [
        { value: "top-right", label: "Top right" },
        { value: "top-left", label: "Top left" },
        { value: "bottom-right", label: "Bottom right" },
        { value: "bottom-left", label: "Bottom left" }
    ]

    SettingRow {
        Layout.fillWidth: true
        scopePath: "notifications.position"
        label: "Toast position"
        description: "Corner of the frame where new notification toasts appear and stack on this monitor."

        SettingDropdown {
            implicitWidth: 200
            options: root.positions
            current: cfg.notifications.position
            onSelected: value => cfg.notifications.position = value
        }
    }

    SettingRow {
        Layout.fillWidth: true
        scopePath: "notifications.timeoutMs"
        label: "Auto-dismiss timeout"
        description: "Time before a toast hides itself. Apps can override this value."

        SettingsSlider {
            minimum: 1
            maximum: 15
            step: 1
            decimals: 0
            suffix: " s"
            value: Config.notifications.timeoutMs / 1000
            sliderWidth: 200
            onMoved: value => Config.notifications.timeoutMs = Math.round(value * 1000)
        }
    }

    SettingRow {
        Layout.fillWidth: true
        scopePath: "notifications.doNotDisturb"
        label: "Do not disturb"
        description: "Suppress toast popups. Notifications are still stored in the control center."

        M3Switch {
            checked: Config.notifications.doNotDisturb
            onToggled: checked => Config.notifications.doNotDisturb = checked
        }
    }
}
