import QtQuick
import qs.config
import qs.services

// Dashboard text with the reference point sizes/weights and a short fade
// when `animate` is enabled and the text changes.
Text {
    id: root

    property real size: 12
    property int weight: Font.Normal
    property bool italic: false
    property bool animate: false

    color: Colors.on_surface
    textFormat: Text.PlainText
    renderType: Text.NativeRendering
    font.family: Appearance.fonts.ui
    font.pointSize: root.size
    font.weight: root.weight
    font.italic: root.italic

    Behavior on color {
        ColorAnimation {
            duration: Appearance.anim.standard
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Appearance.anim.standardCurve
        }
    }

    Behavior on text {
        enabled: root.animate
        SequentialAnimation {
            NumberAnimation {
                target: root
                property: "opacity"
                to: 0
                duration: Appearance.anim.hover
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.anim.standardCurve
            }
            PropertyAction {}
            NumberAnimation {
                target: root
                property: "opacity"
                to: 1
                duration: Appearance.anim.standard
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.anim.standardCurve
            }
        }
    }
}
