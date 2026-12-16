import QtQuick
import qs.config
import qs.services

// Interaction state overlay: 8% on_surface on hover, 12% when pressed.
Rectangle {
    id: root

    property bool hovered: false
    property bool pressed: false
    property color tint: Colors.on_surface

    anchors.fill: parent
    z: 100
    radius: 0
    color: root.tint
    opacity: root.pressed ? 0.12 : (root.hovered ? 0.08 : 0)

    Behavior on opacity {
        NumberAnimation {
            duration: Appearance.anim.hover
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Appearance.anim.standardCurve
        }
    }
}
