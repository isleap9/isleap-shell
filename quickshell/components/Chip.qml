import QtQuick
import qs.config
import qs.services

// 36 px pill chip used for launcher filters and settings choices.
Item {
    id: root

    property string label: ""
    property bool selected: false
    property bool interactive: true

    signal clicked

    implicitWidth: background.implicitWidth
    implicitHeight: 36

    StyledRect {
        id: background
        anchors.fill: parent
        radius: 18
        color: root.selected ? Colors.secondary_container : Colors.surface_container_high
        implicitWidth: labelText.implicitWidth + 32
        implicitHeight: 36

        Text {
            id: labelText
            anchors.centerIn: parent
            text: root.label
            color: root.selected ? Colors.on_secondary_container : Colors.on_surface_variant
            font.family: Appearance.fonts.ui
            font.pixelSize: Appearance.fonts.body
            font.weight: root.selected ? Font.Medium : Font.Normal

            Behavior on color {
                ColorAnimation {
                    duration: Appearance.anim.hover
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Appearance.anim.standardCurve
                }
            }
        }

        StateLayer {
            visible: root.interactive
            radius: background.radius
            hovered: mouse.containsMouse
            pressed: mouse.pressed
        }

        MouseArea {
            id: mouse
            anchors.fill: parent
            enabled: root.interactive
            hoverEnabled: root.interactive
            cursorShape: Qt.PointingHandCursor
            onClicked: root.clicked()
        }
    }
}
