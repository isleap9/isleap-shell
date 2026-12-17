import QtQuick
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services

// Stacked volume, microphone and brightness sliders shown inside the OSD
// drawer. Rows collapse when their feature is disabled or unavailable.
ColumnLayout {
    id: root

    spacing: 10

    M3Slider {
        Layout.fillWidth: true
        Layout.preferredHeight: 52
        icon: Audio.icon
        showValue: true
        interactive: Audio.available
        stepSize: Math.max(0.01, Config.services.audioIncrement / Math.max(0.01, Config.services.maxVolume || 1))
        value: Math.max(0, Math.min(1, OsdState.volume / Math.max(0.01, Config.services.maxVolume || 1)))
        onMoved: value => Audio.setVolume(value * (Config.services.maxVolume || 1))
    }

    M3Slider {
        Layout.fillWidth: true
        Layout.preferredHeight: 52
        visible: OsdState.showSource
        icon: Audio.micIcon
        showValue: true
        interactive: Audio.sourceAvailable
        stepSize: Math.max(0.01, Config.services.audioIncrement)
        value: Math.max(0, Math.min(1, OsdState.sourceVolume))
        onMoved: value => Audio.setSourceVolume(value)
    }

    M3Slider {
        Layout.fillWidth: true
        Layout.preferredHeight: 52
        visible: OsdState.showBrightness
        icon: "brightness_" + Math.max(1, Math.min(7, Math.round(OsdState.brightness * 6) + 1))
        showValue: true
        interactive: Brightness.available
        stepSize: Math.max(0.01, Config.services.brightnessIncrement)
        value: Math.max(0, Math.min(1, OsdState.brightness))
        onMoved: value => Brightness.setPercent(Math.round(value * 100))
    }
}
