import QtQuick
import Quickshell
import qs.config
import qs.services

Text {
    id: root

    readonly property var screenTokens: Appearance.forScreen(QsWindow.window && QsWindow.window.screen ? QsWindow.window.screen.name : "")
    color: Colors.on_surface
    font.family: screenTokens.fonts.ui
    font.pixelSize: screenTokens.fonts.body
    font.weight: screenTokens.fonts.weightMedium
    verticalAlignment: Text.AlignVCenter
    elide: Text.ElideRight
}
