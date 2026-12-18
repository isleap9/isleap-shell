import QtQuick
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services
import qs.modules.settings

// Bar visibility behaviour for the active scope: persistent versus auto-hide,
// reveal on hover and drag-away threshold.
Card {
    id: root
    readonly property var cfg: SettingsScope.config

    title: "Behaviour"
    subtitle: "Persistent bars stay visible at all times. Auto-hidden bars reveal on hover, or on a drag away from the edge when show on hover is off. Per-monitor visibility lives in Monitors → Monitor bar visibility."

    SettingRow {
        Layout.fillWidth: true
        scopePath: "bar.autoHide"
        label: "Persistent"
        description: "Keep the bar visible at all times."

        M3Switch {
            checked: !cfg.bar.autoHide
            onToggled: checked => cfg.bar.autoHide = !checked
        }
    }

    SettingRow {
        Layout.fillWidth: true
        scopePath: "bar.showOnHover"
        enabled: cfg.bar.autoHide
        label: "Show on hover"
        description: "Reveal the auto-hidden bar when the pointer touches its edge."

        M3Switch {
            checked: cfg.bar.showOnHover
            onToggled: checked => cfg.bar.showOnHover = checked
        }
    }

    SettingRow {
        Layout.fillWidth: true
        scopePath: "bar.dragThreshold"
        enabled: cfg.bar.autoHide
        label: "Drag threshold"
        description: "Pixels dragged away from the edge before the bar reveals (when show on hover is off)."

        SettingsSlider {
            minimum: 0
            maximum: 100
            step: 5
            decimals: 0
            suffix: " px"
            value: cfg.bar.dragThreshold
            sliderWidth: 200
            onMoved: value => cfg.bar.dragThreshold = Math.round(value)
        }
    }
}
