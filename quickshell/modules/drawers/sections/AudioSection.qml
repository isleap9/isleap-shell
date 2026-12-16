import QtQuick
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services

// Audio section: volume slider, mute toggle and output device switcher.
ColumnLayout {
    id: root

    spacing: 12

    RowLayout {
        Layout.fillWidth: true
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

        IconButton {
            diameter: 52
            iconSize: 24
            icon: Audio.muted ? "volume_off" : "volume_up"
            background: Audio.muted ? Colors.primary_container : Colors.surface_container_high
            foreground: Audio.muted ? Colors.on_primary_container : Colors.on_surface
            enabled: Audio.available
            onClicked: Audio.toggleMute()
        }
    }

    Text {
        Layout.fillWidth: true
        Layout.topMargin: 2
        text: "Output device"
        color: Colors.on_surface_variant
        font.family: Appearance.fonts.ui
        font.pixelSize: Appearance.fonts.caption
        font.weight: Font.Medium
    }

    ColumnLayout {
        Layout.fillWidth: true
        spacing: 6

        Repeater {
            model: Audio.sinks

            delegate: PopupRow {
                id: outputRow

                required property var modelData

                Layout.fillWidth: true
                icon: root.iconFor(outputRow.modelData)
                title: root.labelFor(outputRow.modelData)
                subtitle: outputRow.modelData === Audio.sink ? "Current output" : ""
                selected: outputRow.modelData === Audio.sink
                trailingIcon: outputRow.modelData === Audio.sink ? "check" : ""
                onClicked: Audio.setSink(outputRow.modelData)
            }
        }

        Text {
            Layout.fillWidth: true
            visible: Audio.sinks.length === 0
            text: Audio.available ? "No output devices found" : "No audio output available"
            color: Colors.on_surface_variant
            font.family: Appearance.fonts.ui
            font.pixelSize: Appearance.fonts.secondary
            wrapMode: Text.WordWrap
        }
    }

    function labelFor(node): string {
        if (!node)
            return "Audio output";
        return node.description || node.nickname || node.name || "Audio output";
    }

    function iconFor(node): string {
        const name = String(node?.name ?? node?.description ?? "").toLowerCase();
        if (name.indexOf("hdmi") !== -1 || name.indexOf("displayport") !== -1)
            return "tv";
        if (name.indexOf("usb") !== -1 || name.indexOf("head") !== -1)
            return "headphones";
        return "speaker";
    }
}
