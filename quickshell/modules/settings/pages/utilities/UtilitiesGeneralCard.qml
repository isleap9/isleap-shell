import QtQuick
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services
import qs.modules.settings

// General utilities panel settings for the active scope (global or monitor).
Card {
    id: root
    readonly property var cfg: SettingsScope.config

    title: "General"
    subtitle: "Utilities panel behaviour and which feature cards appear on this monitor."

    SettingRow {
        Layout.fillWidth: true
        scopePath: "utilities.enabled"
        label: "Enable utilities panel"
        description: "Allow the utilities drawer to open on this monitor."

        M3Switch {
            checked: cfg.utilities.enabled
            onToggled: checked => cfg.utilities.enabled = checked
        }
    }

    SettingRow {
        Layout.fillWidth: true
        scopePath: "utilities.showOnHover"
        label: "Show on hover"
        description: "Open the utilities drawer when hovering its edge of the frame."

        M3Switch {
            checked: cfg.utilities.showOnHover
            onToggled: checked => cfg.utilities.showOnHover = checked
        }
    }

    SettingRow {
        Layout.fillWidth: true
        scopePath: "utilities.maxToasts"
        label: "Maximum status toasts"
        description: "Maximum number of status toasts kept visible at once."

        SettingsSlider {
            minimum: 1
            maximum: 10
            step: 1
            decimals: 0
            value: cfg.utilities.maxToasts
            sliderWidth: 200
            onMoved: value => cfg.utilities.maxToasts = Math.round(value)
        }
    }

    SettingRow {
        Layout.fillWidth: true
        scopePath: "utilities.cards.keepAwake"
        label: "Keep awake card"
        description: "Show the idle inhibition card in the utilities panel."

        M3Switch {
            checked: cfg.utilities.cards.keepAwake
            onToggled: checked => cfg.utilities.cards.keepAwake = checked
        }
    }

    SettingRow {
        Layout.fillWidth: true
        scopePath: "utilities.cards.recorder"
        label: "Recorder card"
        description: "Show the screen recorder card in the utilities panel."

        M3Switch {
            checked: cfg.utilities.cards.recorder
            onToggled: checked => cfg.utilities.cards.recorder = checked
        }
    }

    SettingRow {
        Layout.fillWidth: true
        scopePath: "utilities.cards.quickToggles"
        label: "Quick toggles card"
        description: "Show the quick toggle grid in the utilities panel."

        M3Switch {
            checked: cfg.utilities.cards.quickToggles
            onToggled: checked => cfg.utilities.cards.quickToggles = checked
        }
    }
}
