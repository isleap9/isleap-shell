import QtQuick
import Quickshell
import qs.config
import qs.services

// Rounded rectangle with Material 3 default surface color and radius.
Rectangle {

    readonly property var screenTokens: Appearance.forScreen(QsWindow.window && QsWindow.window.screen ? QsWindow.window.screen.name : "")
    color: Colors.surface_container
    radius: screenTokens.radii.card
    antialiasing: true

    Behavior on color {
        CAnim {}
    }
}
