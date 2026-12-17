import QtQuick
import Quickshell
import qs.components
import qs.config
import qs.services

// Bottom-centered transient feedback pill for file operation results.
StyledRect {
    id: root
    readonly property var screenTokens: Appearance.forScreen(QsWindow.window && QsWindow.window.screen ? QsWindow.window.screen.name : "")

    property string text: ""
    property bool isError: false
    property bool shown: false

    readonly property real maxWidth: root.parent ? root.parent.width - 48 : 420

    visible: opacity > 0.01
    width: Math.min(maxWidth, content.implicitWidth + 36)
    height: 44
    radius: 22
    color: root.isError ? Colors.error_container : Colors.inverse_surface
    opacity: root.shown && root.text.length > 0 ? 1 : 0
    x: root.parent ? (root.parent.width - width) / 2 : 0
    y: root.parent ? root.parent.height - height - 56 : 0
    z: 3500

    Behavior on opacity {
        Anim {
            type: Anim.DefaultEffects
        }
    }

    Row {
        id: content
        anchors.centerIn: parent
        spacing: 8

        MaterialIcon {
            anchors.verticalCenter: parent.verticalCenter
            icon: root.isError ? "error" : "info"
            size: 18
            color: root.isError ? Colors.on_error_container : Colors.inverse_on_surface
        }

        Text {
            id: label
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(implicitWidth, Math.max(80, root.maxWidth - 36 - 26 - 8))
            text: root.text
            elide: Text.ElideRight
            color: root.isError ? Colors.on_error_container : Colors.inverse_on_surface
            font.family: screenTokens.fonts.ui
            font.pixelSize: screenTokens.fonts.secondary
            font.weight: Font.Medium
        }
    }
}
