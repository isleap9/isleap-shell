pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.config
import "../../services/BackgroundLayout.js" as BackgroundLayout

// Per-screen bottom layer window hosting the desktop clock and audio
// visualiser. It is fully click-through and gated by the background config.
PanelWindow {
    id: root

    required property ShellScreen modelData

    screen: modelData
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.namespace: "isleap-background"
    mask: Region {}

    visible: Config.background.enabled
        && (Config.background.desktopClock.enabled || Config.background.visualiser.enabled)

    readonly property var cutout: BackgroundLayout.cutoutGeometry({
        width: root.width,
        height: root.height,
        frameThickness: Config.appearance.frameThickness,
        barEdge: Config.bar.edge,
        barThickness: Config.bar.thickness,
        barHidden: (Config.monitors.barHidden ?? []).includes(root.modelData.name)
    })

    DesktopClock {
        visible: Config.background.desktopClock.enabled
        cutout: root.cutout
    }

    Visualiser {
        anchors.fill: parent
        visible: Config.background.visualiser.enabled
        screen: root.modelData
        cutout: root.cutout
    }
}
