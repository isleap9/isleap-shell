import QtQuick
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services
import qs.modules.settings

// Global-only notification popup policy: expiry, fullscreen suppression and
// click action invocation. Rows bind global Config with scope paths so monitor
// scope locks them as global-only.
Card {
    id: root

    title: "Popup policy"
    subtitle: "Global rules for when notification toasts appear, expire and react to clicks."

    readonly property var fullscreenOptions: [
        { value: "on", label: "On" },
        { value: "off", label: "Off" }
    ]

    SettingRow {
        Layout.fillWidth: true
        scopePath: "notifications.expire"
        label: "Expire toasts"
        description: "Hide popup toasts automatically after their timeout. When off, popups stay until dismissed unless a fullscreen window is focused or the app sets its own timeout."

        M3Switch {
            checked: Config.notifications.expire
            onToggled: checked => Config.notifications.expire = checked
        }
    }

    SettingRow {
        Layout.fillWidth: true
        scopePath: "notifications.fullscreen"
        label: "Fullscreen notifications"
        description: "Allow popup toasts while a fullscreen window is focused. Off suppresses popups in fullscreen; notifications are still stored in the sidebar and control center."

        SettingDropdown {
            implicitWidth: 160
            options: root.fullscreenOptions
            current: Config.notifications.fullscreen
            onSelected: value => Config.notifications.fullscreen = value
        }
    }

    SettingRow {
        Layout.fillWidth: true
        scopePath: "notifications.fullscreenExpireTimeout"
        label: "Fullscreen expire timeout"
        description: "Milliseconds before a toast hides itself while a fullscreen window is focused, when the app has no timeout of its own."

        SettingsSlider {
            minimum: 500
            maximum: 10000
            step: 100
            decimals: 0
            suffix: " ms"
            value: Config.notifications.fullscreenExpireTimeout
            sliderWidth: 200
            onMoved: value => Config.notifications.fullscreenExpireTimeout = Math.round(value)
        }
    }

    SettingRow {
        Layout.fillWidth: true
        scopePath: "notifications.actionOnClick"
        label: "Action on click"
        description: "Left-clicking a toast invokes its action when it has exactly one non-default action."

        M3Switch {
            checked: Config.notifications.actionOnClick
            onToggled: checked => Config.notifications.actionOnClick = checked
        }
    }
}
