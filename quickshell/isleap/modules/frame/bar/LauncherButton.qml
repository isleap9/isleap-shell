import QtQuick
import qs.components
import qs.config
import qs.services

// 44 px launcher button; circle morphs to a 14 px rounded square on hover.
Item {
    id: root

    property bool active: false

    signal clicked
    signal hoveredChanged(bool hovered)

    implicitWidth: 44
    implicitHeight: 44

    StyledRect {
        id: background
        anchors.fill: parent
        color: root.active ? Colors.primary : Colors.primary_container
        radius: mouse.containsMouse ? Appearance.radii.iconHover : 22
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
        Behavior on color {
            ColorAnimation {
                duration: Appearance.anim.standard
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.anim.standardCurve
            }
        }

        MaterialIcon {
            anchors.centerIn: parent
            icon: "apps"
            size: 24
            color: root.active ? Colors.on_primary : Colors.on_primary_container

            Behavior on color {
                ColorAnimation {
                    duration: Appearance.anim.standard
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Appearance.anim.standardCurve
                }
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
