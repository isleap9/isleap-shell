import QtQuick
import Quickshell
import qs.config
import qs.services
import qs.components

// 36 px pill chip used for launcher filters and settings choices.
Item {
    id: root


    readonly property var screenTokens: Appearance.forScreen(QsWindow.window && QsWindow.window.screen ? QsWindow.window.screen.name : "")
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
            font.family: screenTokens.fonts.ui
            font.pixelSize: screenTokens.fonts.body
            font.weight: root.selected ? Font.Medium : Font.Normal

            Behavior on color {
                CAnim {}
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
