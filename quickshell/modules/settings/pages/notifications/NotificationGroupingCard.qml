import QtQuick
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services
import qs.modules.settings

// Per-monitor sidebar grouping and swipe/drag gesture thresholds. Rows edit
// the active scope through SettingsScope.config.
Card {
    id: root
    readonly property var cfg: SettingsScope.config

    title: "Grouping and gestures"
    subtitle: "How notification groups preview entries and respond to swipe and drag gestures on this monitor."

    SettingRow {
        Layout.fillWidth: true
        scopePath: "notifications.clearThreshold"
        label: "Swipe clear threshold"
        description: "Fraction of the card width a horizontal swipe must cross to clear a toast or group."

        SettingsSlider {
            minimum: 0.05
            maximum: 1
            step: 0.05
            decimals: 2
            value: cfg.notifications.clearThreshold
            sliderWidth: 200
            onMoved: value => cfg.notifications.clearThreshold = value
        }
    }

    SettingRow {
        Layout.fillWidth: true
        scopePath: "notifications.expandThreshold"
        label: "Drag expand threshold"
        description: "Vertical drag distance that expands or collapses a notification group or toast."

        SettingsSlider {
            minimum: 1
            maximum: 200
            step: 1
            decimals: 0
            suffix: " px"
            value: cfg.notifications.expandThreshold
            sliderWidth: 200
            onMoved: value => cfg.notifications.expandThreshold = Math.round(value)
        }
    }

    SettingRow {
        Layout.fillWidth: true
        scopePath: "notifications.groupPreviewNum"
        label: "Group preview count"
        description: "Number of notifications previewed in a collapsed sidebar group."

        SettingsSlider {
            minimum: 1
            maximum: 10
            step: 1
            decimals: 0
            value: cfg.notifications.groupPreviewNum
            sliderWidth: 200
            onMoved: value => cfg.notifications.groupPreviewNum = Math.round(value)
        }
    }

    SettingRow {
        Layout.fillWidth: true
        scopePath: "notifications.openExpanded"
        label: "Open expanded"
        description: "Start notification cards expanded to show the app name, full body and actions."

        M3Switch {
            checked: cfg.notifications.openExpanded
            onToggled: checked => cfg.notifications.openExpanded = checked
        }
    }
}
