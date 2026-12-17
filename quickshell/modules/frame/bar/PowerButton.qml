import QtQuick
import Quickshell
import qs.components
import qs.config
import qs.services

// 40 px power button; circle morphs to a 14 px rounded square on hover.
Item {
    id: root

    readonly property var screenTokens: Appearance.forScreen(QsWindow.window && QsWindow.window.screen ? QsWindow.window.screen.name : "")
    signal clicked

    implicitWidth: 40
    implicitHeight: 40

    StyledRect {
        id: background
        anchors.fill: parent
        color: Colors.tertiary_container
        radius: mouse.containsMouse ? screenTokens.radii.iconHover : 20
        scale: mouse.pressed ? 0.95 : 1.0

        Behavior on radius {
            Anim {
                type: Anim.DefaultEffects
            }
        }
        Behavior on scale {
            Anim {
                type: Anim.FastSpatial
            }
        }

        MaterialIcon {
            anchors.centerIn: parent
            icon: "power_settings_new"
            size: 24
            color: Colors.on_tertiary_container
        }

        StateLayer {
            radius: background.radius
            hovered: mouse.containsMouse
            pressed: mouse.pressed
        }

        MouseArea {
            id: mouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.clicked()
        }
    }
}
