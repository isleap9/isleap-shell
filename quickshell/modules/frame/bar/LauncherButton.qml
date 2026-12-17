import QtQuick
import Quickshell
import qs.components
import qs.config
import qs.services

// 44 px launcher button; circle morphs to a 14 px rounded square on hover.
Item {
    id: root

    readonly property var screenTokens: Appearance.forScreen(QsWindow.window && QsWindow.window.screen ? QsWindow.window.screen.name : "")
    property bool active: false

    signal clicked
    signal hoveredChanged(bool hovered)

    implicitWidth: 44
    implicitHeight: 44

    StyledRect {
        id: background
        anchors.fill: parent
        color: root.active ? Colors.primary : Colors.primary_container
        radius: mouse.containsMouse ? screenTokens.radii.iconHover : 22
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
        Behavior on color {
            CAnim {}
        }

        ArchIcon {
            anchors.centerIn: parent
            size: 24
            color: root.active ? Colors.on_primary : Colors.on_primary_container

            Behavior on color {
                CAnim {}
            }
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
            onContainsMouseChanged: root.hoveredChanged(containsMouse)
            onClicked: root.clicked()
        }
    }
}
