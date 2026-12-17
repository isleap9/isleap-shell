import QtQuick
import Quickshell
import qs.components
import qs.config
import qs.services

// Clipped control-center drawer surface anchored to the right edge; the frame
// cutout shrink is handled by Frame while this draws the inset content card.
Item {
    id: root

    readonly property var screenTokens: Appearance.forScreen(QsWindow.window && QsWindow.window.screen ? QsWindow.window.screen.name : "")
    anchors.fill: parent

    property real progress: 0
    property real cutoutY: 0
    property real cutoutHeight: 0
    property real controlCenterLeft: 0
    property real controlCenterAreaWidth: 0
    property real controlCenterWidth: 408
    property bool active: false

    signal settingsRequested

    Item {
        id: clip

        visible: root.progress > 0.0001
        opacity: Math.min(1, Math.max(0, root.progress))
        x: root.controlCenterLeft + 12
        y: root.cutoutY + 12
        width: Math.max(0, root.controlCenterAreaWidth - 24)
        height: Math.max(0, root.cutoutHeight - 24)
        clip: true

        StyledRect {
            x: parent.width - width
            y: 0
            width: Math.max(0, root.controlCenterWidth - 24)
            height: root.cutoutHeight - 24
            radius: screenTokens.radii.card
            color: Colors.surface_container

            ControlCenter {
                anchors.fill: parent
                anchors.margins: 12
                active: root.active
                onSettingsRequested: root.settingsRequested()
                onPowerRequested: Drawers.toggle("power")
            }
        }
    }
}
