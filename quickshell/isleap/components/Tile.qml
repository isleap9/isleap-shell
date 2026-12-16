import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services

// 64 px pill toggle tile used in the control center's 2x3 grid.
Item {
    id: root

    property bool checked: false
    property string icon: ""
    property string label: ""
    property string subtitle: ""
    property bool interactive: true

    signal toggled

    implicitWidth: 180
    implicitHeight: 64
    opacity: root.interactive && root.enabled ? 1 : 0.45

    Behavior on opacity {
        NumberAnimation {
            duration: Appearance.anim.hover
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Appearance.anim.standardCurve
        }
    }

    StyledRect {
        id: background
        anchors.fill: parent
        radius: height / 2
        color: root.checked ? Colors.primary_container : Colors.surface_container_highest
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
        anchors.fill: parent
        anchors.leftMargin: 10
        anchors.rightMargin: 12
        spacing: 9

        StyledRect {
            id: iconCircle
            Layout.preferredWidth: 36
            Layout.preferredHeight: 36
            Layout.alignment: Qt.AlignVCenter
            radius: 18
            color: root.checked ? Colors.primary : Colors.surface_container_high

            Behavior on color {
                ColorAnimation {
                    duration: Appearance.anim.standard
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Appearance.anim.standardCurve
                }
            }

            MaterialIcon {
                anchors.centerIn: parent
                icon: root.icon
                size: 22
                color: root.checked ? Colors.on_primary : Colors.on_surface_variant

                Behavior on color {
                    ColorAnimation {
                        duration: Appearance.anim.standard
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Appearance.anim.standardCurve
                    }
                }
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            spacing: 0

            Text {
                Layout.fillWidth: true
                text: root.label
                color: root.checked ? Colors.on_primary_container : Colors.on_surface
                font.family: Appearance.fonts.ui
                font.pixelSize: 13
                font.weight: Font.Medium
                elide: Text.ElideRight
                maximumLineCount: 1

                Behavior on color {
                    ColorAnimation {
                        duration: Appearance.anim.standard
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Appearance.anim.standardCurve
                    }
                }
            }

            Text {
                Layout.fillWidth: true
                visible: root.subtitle.length > 0
                text: root.subtitle
                color: root.checked ? Colors.on_primary_container : Colors.on_surface_variant
                font.family: Appearance.fonts.ui
                font.pixelSize: 11
                elide: Text.ElideRight
                maximumLineCount: 1
            }
        }
    }

    StateLayer {
        visible: root.interactive && root.enabled
        radius: root.height / 2
        hovered: mouse.containsMouse
        pressed: mouse.pressed
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        enabled: root.interactive && root.enabled
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.toggled()
    }
}
