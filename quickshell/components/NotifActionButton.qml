import QtQuick
import Quickshell
import qs.config
import qs.services

// Pill-shaped action button used in the expanded notification card.
StyledRect {
    id: root


    readonly property var screenTokens: Appearance.forScreen(QsWindow.window && QsWindow.window.screen ? QsWindow.window.screen.name : "")
    property string icon: ""
    property string label: ""

    signal clicked

    radius: height / 2
    color: Colors.surface_container_highest
    antialiasing: true

    MaterialIcon {
        anchors.centerIn: parent
        visible: root.icon !== ""
        icon: root.icon
        size: 18
        color: Colors.on_surface_variant
    }

    Text {
        anchors.centerIn: parent
        visible: root.label !== ""
        width: Math.max(0, parent.width - 20)
        text: root.label
        color: Colors.on_surface_variant
        font.family: screenTokens.fonts.ui
        font.pixelSize: screenTokens.fonts.caption
        font.weight: Font.Medium
        elide: Text.ElideRight
        horizontalAlignment: Text.AlignHCenter
        textFormat: Text.PlainText
    }

    StateLayer {
        radius: root.radius
        hovered: buttonMouse.containsMouse
        pressed: buttonMouse.pressed
    }

    MouseArea {
        id: buttonMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
