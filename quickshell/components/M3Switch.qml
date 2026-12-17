import QtQuick
import qs.config
import qs.services
import qs.components

// Material 3 switch: 52x32 track, thumb grows 16 -> 24 px when on.
Item {
    id: root

    property bool checked: false

    signal toggled(bool checked)

    implicitWidth: 52
    implicitHeight: 32
    opacity: enabled ? 1 : 0.4

    Behavior on opacity {
        Anim {
            type: Anim.DefaultEffects
        }
    }

    Rectangle {
        id: track
        anchors.fill: parent
        radius: height / 2
        color: root.checked ? Colors.primary : Colors.surface_container_highest
        border.width: root.checked ? 0 : 2
        border.color: Colors.outline
        antialiasing: true

        Behavior on color {
            CAnim {}
        }
        Behavior on border.width {
            Anim {
                type: Anim.DefaultEffects
            }
        }
    }

    Rectangle {
        id: thumb
        width: mouse.pressed ? (root.checked ? 28 : 20) : (root.checked ? 24 : 16)
        height: mouse.pressed ? 24 : (root.checked ? 24 : 16)
        radius: height / 2
        x: root.checked ? track.width - width - 4 : (mouse.pressed ? 6 : 8)
        anchors.verticalCenter: parent.verticalCenter
        color: root.checked ? Colors.on_primary : Colors.outline
        antialiasing: true

        Behavior on width {
            Anim {
                type: Anim.FastSpatial
            }
        }
        Behavior on height {
            Anim {
                type: Anim.FastSpatial
            }
        }
        Behavior on x {
            Anim {
                type: Anim.FastSpatial
            }
        }
        Behavior on color {
            CAnim {}
        }
    }

    StateLayer {
        radius: root.height / 2
        hovered: mouse.containsMouse
        pressed: mouse.pressed
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        enabled: root.enabled
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.toggled(!root.checked)
    }
}
