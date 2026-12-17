import QtQuick
import Quickshell
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services

// Stacked volume, microphone and brightness sliders shown inside the OSD
// drawer. Optional rows animate their height/opacity when toggled.
ColumnLayout {
    id: root

    readonly property string windowScreenName: {
        const w = QsWindow.window;
        return w && w.screen && w.screen.name ? String(w.screen.name) : "";
    }
    readonly property var screenCfg: Config.forScreen(windowScreenName)
    spacing: 10

    M3Slider {
        Layout.fillWidth: true
        Layout.preferredHeight: 52
        icon: Audio.icon
        showValue: true
        interactive: Audio.available
        stepSize: Math.max(0.01, screenCfg.services.audioIncrement / Math.max(0.01, screenCfg.services.maxVolume || 1))
        value: Math.max(0, Math.min(1, OsdState.volume / Math.max(0.01, screenCfg.services.maxVolume || 1)))
        onMoved: value => Audio.setVolume(value * (screenCfg.services.maxVolume || 1))
    }

    Item {
        id: sourceRow

        readonly property bool expanded: OsdState.showSource

        Layout.fillWidth: true
        implicitHeight: expanded ? 52 : 0
        visible: expanded || opacity > 0.001
        opacity: expanded ? 1 : 0
        clip: true

        Behavior on implicitHeight {
            Anim {
                type: Anim.DefaultSpatial
            }
        }
        Behavior on opacity {
            Anim {
                type: Anim.DefaultEffects
            }
        }

        M3Slider {
            anchors.left: parent.left
            anchors.right: parent.right
            height: 52
            icon: Audio.micIcon
            showValue: true
            interactive: Audio.sourceAvailable
            stepSize: Math.max(0.01, screenCfg.services.audioIncrement)
            value: Math.max(0, Math.min(1, OsdState.sourceVolume))
            onMoved: value => Audio.setSourceVolume(value)
        }
    }

    Item {
        id: brightnessRow

        readonly property bool expanded: OsdState.showBrightness

        Layout.fillWidth: true
        implicitHeight: expanded ? 52 : 0
        visible: expanded || opacity > 0.001
        opacity: expanded ? 1 : 0
        clip: true

        Behavior on implicitHeight {
            Anim {
                type: Anim.DefaultSpatial
            }
        }
        Behavior on opacity {
            Anim {
                type: Anim.DefaultEffects
            }
        }

        M3Slider {
            anchors.left: parent.left
            anchors.right: parent.right
            height: 52
            icon: "brightness_" + Math.max(1, Math.min(7, Math.round(OsdState.brightness * 6) + 1))
            showValue: true
            interactive: Brightness.available
            stepSize: Math.max(0.01, screenCfg.services.brightnessIncrement)
            value: Math.max(0, Math.min(1, OsdState.brightness))
            onMoved: value => Brightness.setPercent(Math.round(value * 100))
        }
    }
}
