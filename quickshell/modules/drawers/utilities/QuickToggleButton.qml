import QtQuick
import Quickshell
import qs.components
import qs.config
import qs.services

// Round tonal icon button for the utilities quick-toggle grid. It morphs to a
// rounded square on hover and scales down while pressed.
Item {
    id: root

    readonly property var screenTokens: Appearance.forScreen(QsWindow.window && QsWindow.window.screen ? QsWindow.window.screen.name : "")
    property string icon: ""
    property bool checked: false
    property bool interactive: true
    property bool isToggle: true

    signal clicked

    readonly property bool active: root.isToggle && root.checked

    implicitWidth: 44
    implicitHeight: 44
    opacity: root.interactive ? 1 : 0.4

    Behavior on opacity {
        Anim {
            type: Anim.DefaultEffects
        }
    }

    StyledRect {
        id: background

        anchors.fill: parent
        radius: toggleMouse.containsMouse ? screenTokens.radii.iconHover : root.width / 2
        color: root.active ? Colors.primary_container : Colors.surface_container_highest
        scale: toggleMouse.pressed ? 0.95 : 1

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
    }

    MaterialIcon {
        anchors.centerIn: parent
        icon: root.icon
        size: 22
        color: root.active ? Colors.on_primary_container : Colors.on_surface_variant
    }

    StateLayer {
        radius: background.radius
        hovered: toggleMouse.containsMouse
        pressed: toggleMouse.pressed
    }

    MouseArea {
        id: toggleMouse

        anchors.fill: parent
        enabled: root.interactive
        hoverEnabled: root.interactive
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
