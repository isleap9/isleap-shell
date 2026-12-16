import QtQuick
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services

// Compact 52 px list row used inside section popups (audio outputs, Wi-Fi
// networks, Bluetooth devices).
Item {
    id: root

    property string icon: ""
    property string title: ""
    property string subtitle: ""
    property string trailingIcon: ""
    property bool selected: false
    property bool interactive: true

    signal clicked

    implicitWidth: 312
    implicitHeight: 52
    opacity: root.interactive ? 1 : 0.5

    Behavior on opacity {
        NumberAnimation {
            duration: Appearance.anim.hover
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Appearance.anim.standardCurve
        }
    }

    StyledRect {
        anchors.fill: parent
        radius: Appearance.radii.medium
        color: root.selected ? Colors.primary_container : Colors.surface_container_high

        Behavior on color {
            ColorAnimation {
                duration: Appearance.anim.standard
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.anim.standardCurve
            }
        }
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 10
        anchors.rightMargin: 12
        spacing: 10

        StyledRect {
            Layout.preferredWidth: 32
            Layout.preferredHeight: 32
            Layout.alignment: Qt.AlignVCenter
            radius: 16
            color: root.selected ? Colors.primary : Colors.surface_container_highest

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
                size: 18
                color: root.selected ? Colors.on_primary : Colors.on_surface_variant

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
                text: root.title
                color: root.selected ? Colors.on_primary_container : Colors.on_surface
                font.family: Appearance.fonts.ui
                font.pixelSize: Appearance.fonts.body
                font.weight: Font.Medium
                elide: Text.ElideRight
                maximumLineCount: 1
            }

            Text {
                Layout.fillWidth: true
                visible: text.length > 0
                text: root.subtitle
                color: root.selected ? Colors.on_primary_container : Colors.on_surface_variant
                opacity: root.selected ? 0.8 : 1
                font.family: Appearance.fonts.ui
                font.pixelSize: Appearance.fonts.caption
                elide: Text.ElideRight
                maximumLineCount: 1
            }
        }

        MaterialIcon {
            Layout.alignment: Qt.AlignVCenter
            visible: root.trailingIcon.length > 0
            icon: root.trailingIcon
            size: 20
            color: root.selected ? Colors.on_primary_container : Colors.on_surface_variant
        }
    }

    StateLayer {
        visible: root.interactive
        radius: Appearance.radii.medium
        hovered: mouse.containsMouse
        pressed: mouse.pressed
        tint: root.selected ? Colors.on_primary_container : Colors.on_surface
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
