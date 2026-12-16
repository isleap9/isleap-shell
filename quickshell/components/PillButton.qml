import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services

// Small pill action button used in settings. Filled uses primary, tonal uses
// surface_container_highest.
Item {
    id: root

    property string text: ""
    property string icon: ""
    property bool filled: false
    property bool interactive: true

    signal clicked

    implicitWidth: content.implicitWidth + 32
    implicitHeight: 40
    opacity: interactive ? 1 : 0.45

    StyledRect {
        id: background
        anchors.fill: parent
        radius: height / 2
        color: root.filled ? Colors.primary : Colors.surface_container_highest
        scale: mouse.pressed ? 0.97 : 1.0

        Behavior on color {
            ColorAnimation {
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

    RowLayout {
        id: content
        anchors.centerIn: parent
        spacing: 8

        MaterialIcon {
            visible: root.icon.length > 0
            icon: root.icon
            size: 18
            color: root.filled ? Colors.on_primary : Colors.on_surface

            Behavior on color {
                ColorAnimation {
                    duration: Appearance.anim.standard
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Appearance.anim.standardCurve
                }
            }
        }

        Text {
            text: root.text
            color: root.filled ? Colors.on_primary : Colors.on_surface
            font.family: Appearance.fonts.ui
            font.pixelSize: Appearance.fonts.secondary
            font.weight: Appearance.fonts.weightMedium

            Behavior on color {
                ColorAnimation {
                    duration: Appearance.anim.standard
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Appearance.anim.standardCurve
                }
            }
        }
    }

    StateLayer {
        visible: root.interactive
        radius: background.radius
        hovered: mouse.containsMouse
        pressed: mouse.pressed
        tint: root.filled ? Colors.on_primary : Colors.on_surface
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
