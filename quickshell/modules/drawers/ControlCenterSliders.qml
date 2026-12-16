import QtQuick
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services

// Volume and brightness sliders wired to PipeWire and brightnessctl/DDC.
ColumnLayout {
    id: root

    spacing: 10

    M3Slider {
        Layout.fillWidth: true
        Layout.preferredHeight: 52
        icon: Audio.icon
        showValue: true
        interactive: Audio.available
        value: Math.max(0, Math.min(1, Audio.volume))
        onMoved: value => Audio.setVolume(value)
    }

    M3Slider {
        Layout.fillWidth: true
        Layout.preferredHeight: 52
        icon: {
            if (!Brightness.available || Brightness.percent < 34)
                return "brightness_low";
            return Brightness.percent < 67 ? "brightness_medium" : "brightness_high";
        }
        showValue: true
        interactive: Brightness.available
        value: Brightness.percent / 100
        onMoved: value => Brightness.setPercent(Math.round(value * 100))
    }
}
