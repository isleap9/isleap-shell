import QtQuick
import qs.components
import qs.config
import qs.services

// 40 px power button; circle morphs to a 14 px rounded square on hover.
Item {
    id: root

    signal clicked

    implicitWidth: 40
    implicitHeight: 40

    StyledRect {
        id: background
        anchors.fill: parent
        color: Colors.tertiary_container
        radius: mouse.containsMouse ? Appearance.radii.iconHover : 20
        scale: mouse.pressed ? 0.95 : 1.0

        Behavior on radius {
            NumberAnimation {
                duration: Appearance.anim.standard
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.anim.standardCurve
            }
        }
        Behavior on scale {
            NumberAnimation {
                duration: Appearance.anim.hover
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.anim.standardCurve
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
