pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.config
import qs.services
import qs.modules.drawers
import qs.modules.popouts
import qs.components
import "../../services/DrawerRules.js" as DrawerRules

// One full-screen frame window per screen. Draws the surface-colored frame
// around a rounded cutout (the visible desktop) using the odd-even fill rule.
// Full-height drawers shrink the cutout so the frame shape itself becomes the
// drawer surface; partial drawers are rendered by DrawerHost on top.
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
        left: true
        right: true
        bottom: true
    }

    readonly property bool drawerHere: Drawers.targetScreen === "" || Drawers.targetScreen === modelData.name

    WlrLayershell.namespace: "isleap-frame"
    WlrLayershell.keyboardFocus: ((Drawers.current !== "" && drawerHere)
        || (Popouts.needsKeyboard && Popouts.screenName === modelData.name))
        ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

    readonly property int frameThickness: screenCfg.appearance.frameThickness
    readonly property int barThickness: screenCfg.bar.thickness
    readonly property string barEdge: screenCfg.bar.edge
    readonly property bool barHiddenHere: (screenCfg.monitors.barHidden ?? []).includes(modelData.name)
    readonly property int barEdgeThickness: root.barHiddenHere ? frameThickness : barThickness
    onBarHiddenHereChanged: {
        if (root.barHiddenHere && Popouts.screenName === root.modelData.name)
            Popouts.close();
    }

    readonly property int edgeLeft: barEdge === "left" ? barEdgeThickness : frameThickness
    readonly property int edgeRight: barEdge === "right" ? barEdgeThickness : frameThickness
    readonly property int edgeTop: barEdge === "top" ? barEdgeThickness : frameThickness
    readonly property int edgeBottom: barEdge === "bottom" ? barEdgeThickness : frameThickness

    readonly property real controlCenterInset: drawerHere
        ? screenCfg.drawers.controlCenterWidth * Drawers.controlCenterProgress
        : 0
    readonly property real sidebarInset: drawerHere
        ? Drawers.sidebarWidth * Drawers.sidebarProgress
        : 0

    readonly property real cutoutX: edgeLeft
    readonly property real cutoutY: edgeTop
    readonly property real cutoutWidth: Math.max(0, width - edgeLeft - edgeRight - controlCenterInset - sidebarInset)
    readonly property real cutoutHeight: Math.max(0, height - edgeTop - edgeBottom)
    readonly property real cutoutRadius: Math.max(
        0,
        Math.min(screenCfg.appearance.frameRadius, Math.min(cutoutWidth, cutoutHeight) / 2)
    )

    // Frame ring + open partial drawers accept pointer input; the cutout lets
    // clicks reach windows/desktop underneath. The full-height drawer band is
    // already part of the frame ring because the cutout shrinks.
    mask: Region {
        x: 0
        y: 0
        width: root.width
        height: root.height

        Region {
            x: Math.round(root.cutoutX)
            y: Math.round(root.cutoutY)
            width: Math.round(root.cutoutWidth)
            height: Math.round(root.cutoutHeight)
            radius: Math.round(root.cutoutRadius)
            intersection: Intersection.Subtract
        }

        Region {
            x: Math.round(drawerHost.launcherX)
            y: Math.round(drawerHost.launcherTop)
            width: Math.round(drawerHost.launcherWidth)
            height: Math.round(drawerHost.launcherAreaHeight)
        }

        Region {
            x: Math.round(drawerHost.dashboardX)
            y: Math.round(drawerHost.dashboardTop)
            width: Math.round(drawerHost.dashboardWidth)
            height: Math.round(drawerHost.dashboardAreaHeight)
        }

        Region {
            x: Math.round(drawerHost.toastsMaskX)
            y: Math.round(drawerHost.toastsMaskY)
            width: Math.round(drawerHost.toastsMaskWidth)
            height: Math.round(drawerHost.toastsMaskHeight)
        }

        Region {
            x: Math.round(drawerHost.powerMaskX)
            y: Math.round(drawerHost.powerMaskY)
            width: Math.round(drawerHost.powerMaskWidth)
            height: Math.round(drawerHost.powerMaskHeight)
        }

        Region {
            x: Math.round(drawerHost.osdMaskX)
            y: Math.round(drawerHost.osdMaskY)
            width: Math.round(drawerHost.osdMaskWidth)
            height: Math.round(drawerHost.osdMaskHeight)
        }

        Region {
            x: Math.round(drawerHost.utilitiesMaskX)
            y: Math.round(drawerHost.utilitiesMaskY)
            width: Math.round(drawerHost.utilitiesMaskWidth)
            height: Math.round(drawerHost.utilitiesMaskHeight)
        }

        Region {
            x: Math.round(drawerHost.statusToastsMaskX)
            y: Math.round(drawerHost.statusToastsMaskY)
            width: Math.round(drawerHost.statusToastsMaskWidth)
            height: Math.round(drawerHost.statusToastsMaskHeight)
        }

        Region {
            x: Math.round(popoutHost.maskX)
            y: Math.round(popoutHost.maskY)
            width: Math.round(popoutHost.maskWidth)
            height: Math.round(popoutHost.maskHeight)
        }
    }

    Shape {
        id: frameShape
        anchors.fill: parent
        visible: root.cutoutWidth > 0 && root.cutoutHeight > 0

        ShapePath {
            fillColor: Colors.surface
            strokeColor: "transparent"
            strokeWidth: 0
            fillRule: ShapePath.OddEvenFill

            startX: 0
            startY: 0

            // Outer rectangle
            PathLine { x: root.width; y: 0 }
            PathLine { x: root.width; y: root.height }
            PathLine { x: 0; y: root.height }
            PathLine { x: 0; y: 0 }

            // Inner rounded rectangle (cutout), clockwise subpath
            PathMove { x: root.cutoutX + root.cutoutRadius; y: root.cutoutY }
            PathLine { x: root.cutoutX + root.cutoutWidth - root.cutoutRadius; y: root.cutoutY }
            PathArc {
                x: root.cutoutX + root.cutoutWidth
                y: root.cutoutY + root.cutoutRadius
                radiusX: root.cutoutRadius
                radiusY: root.cutoutRadius
                direction: PathArc.Clockwise
            }
            PathLine {
                x: root.cutoutX + root.cutoutWidth
                y: root.cutoutY + root.cutoutHeight - root.cutoutRadius
            }
            PathArc {
                x: root.cutoutX + root.cutoutWidth - root.cutoutRadius
                y: root.cutoutY + root.cutoutHeight
                radiusX: root.cutoutRadius
                radiusY: root.cutoutRadius
                direction: PathArc.Clockwise
            }
            PathLine { x: root.cutoutX + root.cutoutRadius; y: root.cutoutY + root.cutoutHeight }
            PathArc {
                x: root.cutoutX
                y: root.cutoutY + root.cutoutHeight - root.cutoutRadius
                radiusX: root.cutoutRadius
                radiusY: root.cutoutRadius
                direction: PathArc.Clockwise
            }
            PathLine { x: root.cutoutX; y: root.cutoutY + root.cutoutRadius }
            PathArc {
                x: root.cutoutX + root.cutoutRadius
                y: root.cutoutY
                radiusX: root.cutoutRadius
                radiusY: root.cutoutRadius
                direction: PathArc.Clockwise
            }

            Behavior on fillColor {
                CAnim {}
            }
        }
    }

    Bar {
        id: bar

        visible: !root.barHiddenHere
        screen: root.modelData
        edge: root.barEdge
        thickness: root.barThickness
        launcherOpen: Drawers.launcherOpen && root.drawerHere

        onLauncherRequested: Drawers.toggle("launcher")
        onPowerRequested: Drawers.toggle("power")
        onLauncherHovered: hovered => {
            if (hovered && screenCfg.drawers.openOnHover && Drawers.current === "")
                launcherHoverTimer.restart();
            else
                launcherHoverTimer.stop();
        }
    }

    Timer {
        id: launcherHoverTimer
        interval: Math.max(0, screenCfg.drawers.hoverDelayMs)
        repeat: false
        onTriggered: {
            if (screenCfg.drawers.openOnHover && Drawers.current === "")
                Drawers.openOn("launcher", root.modelData.name);
        }
    }

    DrawerHost {
        id: drawerHost
        screenName: root.modelData.name
        statusAnchor: bar.statusAnchor
        z: 10

        onSettingsRequested: {
            Drawers.close();
            Settings.show();
        }
    }

    PopoutHost {
        id: popoutHost
        screenName: root.modelData.name
    }

    // Dismiss on outside click (Hyprland focus grab) or Escape. Only the
    // target screen's window grabs; two simultaneous grabs cancel each other.
    HyprlandFocusGrab {
        id: focusGrab
        active: Drawers.current !== "" && root.drawerHere
        windows: [root]
        onCleared: {
            if (Drawers.current !== "" && root.drawerHere)
                Drawers.close();
        }
    }

    HyprlandFocusGrab {
        id: popoutFocusGrab
        active: Popouts.needsFocusGrab && Popouts.screenName === root.modelData.name && Drawers.current === ""
        windows: [root]
        onCleared: {
            if (Popouts.needsFocusGrab && Popouts.screenName === root.modelData.name && Drawers.current === "")
                Popouts.close();
        }
    }

    Item {
        id: keyCatcher
        anchors.fill: parent
        z: 20
        focus: DrawerRules.catcherHandlesDrawer(Drawers.current) && root.drawerHere

        Keys.onEscapePressed: event => {
            Drawers.close();
            event.accepted = true;
        }
    }

    Connections {
        target: Drawers
        function onCurrentChanged() {
            if (DrawerRules.catcherHandlesDrawer(Drawers.current) && root.drawerHere)
                keyCatcher.forceActiveFocus();
        }
    }
}
