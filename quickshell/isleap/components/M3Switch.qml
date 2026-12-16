import QtQuick
import qs.config
import qs.services

// Material 3 switch: 52x32 track, thumb grows 16 -> 24 px when on.
Item {
    id: root

    property bool checked: false

    signal toggled(bool checked)

    implicitWidth: 52
    implicitHeight: 32
    opacity: enabled ? 1 : 0.4

    Behavior on opacity {
        NumberAnimation {
            duration: Appearance.anim.hover
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Appearance.anim.standardCurve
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
            ColorAnimation {
                duration: Appearance.anim.standard
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.anim.standardCurve
            }
        }
        Behavior on border.width {
            NumberAnimation {
                duration: Appearance.anim.standard
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.anim.standardCurve
            }
        }
    }

    Rectangle {
        id: thumb
        width: root.checked ? 24 : 16
        height: width
        radius: width / 2
        x: root.checked ? track.width - width - 4 : 8
        anchors.verticalCenter: parent.verticalCenter
        color: root.checked ? Colors.on_primary : Colors.outline
        antialiasing: true

        Behavior on width {
            NumberAnimation {
                duration: Appearance.anim.switchThumb
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.anim.standardCurve
            }
        }
        Behavior on height {
            NumberAnimation {
                duration: Appearance.anim.switchThumb
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.anim.standardCurve
            }
        }
        Behavior on x {
            NumberAnimation {
                duration: Appearance.anim.switchThumb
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
