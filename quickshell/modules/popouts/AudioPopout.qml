import QtQuick
import Quickshell
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services
import "common"

ColumnLayout {
    id: root

    readonly property var screenTokens: Appearance.forScreen(QsWindow.window && QsWindow.window.screen ? QsWindow.window.screen.name : "")
    spacing: 8
    implicitWidth: 320

    PopoutHeading {
        Layout.fillWidth: true
        text: "Output device"
    }

    Repeater {
        model: Audio.sinks

        delegate: PopoutRow {
            id: sinkRow

            required property var modelData

            Layout.fillWidth: true
            text: Audio.deviceName(sinkRow.modelData)
            selected: Audio.sink?.id === sinkRow.modelData.id
            enabled: Audio.available
            onClicked: Audio.setAudioSink(sinkRow.modelData)
        }
    }

    Text {
        Layout.fillWidth: true
        visible: Audio.sinks.length === 0
        text: Audio.available ? "No output devices found" : "No audio output available"
        color: Colors.on_surface_variant
        font.family: screenTokens.fonts.ui
        font.pixelSize: screenTokens.fonts.secondary
    }

    PopoutHeading {
        Layout.fillWidth: true
        Layout.topMargin: 8
        text: "Input device"
    }

    Repeater {
        model: Audio.sources

        delegate: PopoutRow {
            id: sourceRow

            required property var modelData

            Layout.fillWidth: true
            text: Audio.deviceName(sourceRow.modelData)
            selected: Audio.source?.id === sourceRow.modelData.id
            enabled: Audio.available
            onClicked: Audio.setAudioSource(sourceRow.modelData)
        }
    }

    Text {
        Layout.fillWidth: true
        visible: Audio.sources.length === 0
        text: "No input devices found"
        color: Colors.on_surface_variant
        font.family: screenTokens.fonts.ui
        font.pixelSize: screenTokens.fonts.secondary
    }

    PopoutHeading {
        Layout.fillWidth: true
        Layout.topMargin: 8
        text: Audio.muted
            ? "Volume (muted)"
            : "Volume (" + Math.round(Math.max(0, Math.min(1, Audio.volume)) * 100) + "%)"
    }

    Item {
        Layout.fillWidth: true
        Layout.preferredHeight: 52

        M3Slider {
            anchors.fill: parent
            icon: Audio.icon
            showValue: true
            interactive: Audio.available
            value: Math.max(0, Math.min(1, Audio.volume))
            onMoved: value => Audio.setVolume(value)
        }

        WheelHandler {
            enabled: Audio.available
            onWheel: event => {
                if (event.angleDelta.y > 0)
                    Audio.increment();
                else if (event.angleDelta.y < 0)
                    Audio.decrement();
                event.accepted = true;
            }
        }
    }

    PopoutActionButton {
        Layout.fillWidth: true
        Layout.topMargin: 8
        text: "Open settings"
        icon: "settings"
        onClicked: {
            Popouts.close();
            Settings.page = "services";
            Settings.show();
        }
    }
}
