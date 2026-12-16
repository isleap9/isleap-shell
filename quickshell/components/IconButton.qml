import QtQuick
import qs.config
import qs.services

// Circular icon button that morphs to a 14 px rounded square on hover.
Item {
    id: root

    property string icon: ""
    property int iconSize: 20
    property int diameter: 40
    property color background: Colors.surface_container_high
    property color foreground: Colors.on_surface

    signal clicked

    implicitWidth: diameter
    implicitHeight: diameter
    opacity: enabled ? 1 : 0.4

    StyledRect {
        id: background
        anchors.fill: parent
        color: root.background
        radius: mouse.containsMouse ? Appearance.radii.iconHover : root.diameter / 2
        scale: mouse.pressed ? 0.95 : 1.0

        Behavior on color {
            ColorAnimation {
                duration: Appearance.anim.standard
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.anim.standardCurve
            }
        }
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
    }

    MaterialIcon {
        anchors.centerIn: parent
        icon: root.icon
        size: root.iconSize
        color: root.foreground

        Behavior on color {
            ColorAnimation {
                duration: Appearance.anim.hover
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
        enabled: root.enabled
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
