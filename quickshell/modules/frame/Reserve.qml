pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.config

// Reserves tiled-window space on every edge for one screen using small,
// transparent layer-shell windows with an exclusive zone. The bar edge
// reserves bar thickness; the other edges reserve frame thickness.
Scope {
    id: root

    readonly property string windowScreenName: root.modelData ? root.modelData.name : ""
    readonly property var screenCfg: Config.forScreen(windowScreenName)
    required property ShellScreen modelData

    readonly property int frameThickness: screenCfg.appearance.frameThickness
    readonly property int barThickness: screenCfg.bar.thickness
    readonly property string barEdge: screenCfg.bar.edge

    readonly property bool barHiddenHere: (screenCfg.monitors.barHidden ?? []).includes(root.modelData.name)

    function thicknessFor(edge: string): int {
        return edge === barEdge && !root.barHiddenHere ? barThickness : frameThickness;
    }

    component EdgeReserve: PanelWindow {
        id: zone

        required property string edge
        required property int thickness

        screen: root.modelData
        color: "transparent"
        exclusionMode: ExclusionMode.Normal
        exclusiveZone: thickness
        WlrLayershell.namespace: "isleap-reserve-" + edge
        mask: Region {}

        anchors.top: edge !== "bottom"
        anchors.bottom: edge !== "top"
        anchors.left: edge !== "right"
        anchors.right: edge !== "left"

        implicitWidth: edge === "left" || edge === "right" ? 1 : 0
        implicitHeight: edge === "top" || edge === "bottom" ? 1 : 0
    }

    EdgeReserve {
        edge: "left"
        thickness: root.thicknessFor("left")
    }
    EdgeReserve {
        edge: "top"
        thickness: root.thicknessFor("top")
    }
    EdgeReserve {
        edge: "right"
        thickness: root.thicknessFor("right")
    }
    EdgeReserve {
        edge: "bottom"
        thickness: root.thicknessFor("bottom")
    }
}
