import QtQuick
import Quickshell
import QtQuick.Layouts
import qs.config
import qs.services

ColumnLayout {
    id: root

    readonly property var screenTokens: Appearance.forScreen(QsWindow.window && QsWindow.window.screen ? QsWindow.window.screen.name : "")
    spacing: 8
    implicitWidth: 220

    Text {
        Layout.fillWidth: true
        text: Keyboard.capsLock ? "Caps lock enabled" : "Caps lock disabled"
        color: Colors.on_surface
        font.family: screenTokens.fonts.ui
        font.pixelSize: screenTokens.fonts.body
    }

    Text {
        Layout.fillWidth: true
        text: Keyboard.numLock ? "Num lock enabled" : "Num lock disabled"
        color: Colors.on_surface
        font.family: screenTokens.fonts.ui
        font.pixelSize: screenTokens.fonts.body
    }
}
