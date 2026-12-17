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

    readonly property string windowScreenName: root.modelData ? root.modelData.name : ""
    readonly property var screenCfg: Config.forScreen(windowScreenName)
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

    visible: screenCfg.background.enabled
        && (screenCfg.background.desktopClock.enabled || screenCfg.background.visualiser.enabled)

    readonly property var cutout: BackgroundLayout.cutoutGeometry({
        width: root.width,
        height: root.height,
        frameThickness: screenCfg.appearance.frameThickness,
        barEdge: screenCfg.bar.edge,
        barThickness: screenCfg.bar.thickness,
        barHidden: (screenCfg.monitors.barHidden ?? []).includes(root.modelData.name)
    })

    DesktopClock {
        visible: screenCfg.background.desktopClock.enabled
        cutout: root.cutout
    }

    Visualiser {
        anchors.fill: parent
        visible: screenCfg.background.visualiser.enabled
        screen: root.modelData
        cutout: root.cutout
    }
}
