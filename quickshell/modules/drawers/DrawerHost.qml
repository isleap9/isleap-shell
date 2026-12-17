pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Shapes
import qs.components
import qs.config
import qs.services
import qs.modules.drawers
// Per-screen drawer renderer. Partial drawers draw their surface-colored
// background plus Flare fillets inside the cutout; the full-height right
// drawer is drawn by Frame's cutout shrinking (the frame shape itself becomes
// the drawer surface), so there is no seam at any point of the animation.
Item {
    id: root
    readonly property string windowScreenName: root.screenName
    readonly property var screenCfg: Config.forScreen(windowScreenName)
    anchors.fill: parent
    property string screenName: ""
    property point statusAnchor: Qt.point(-1, -1)
    signal settingsRequested
    readonly property bool isTarget: Drawers.targetScreen === "" || Drawers.targetScreen === screenName
    readonly property bool screenFocused: {
        const monitor = Hypr.focusedMonitor;
        return !monitor || monitor.name === root.screenName;
    }
    readonly property int frameThickness: screenCfg.appearance.frameThickness
    readonly property int barThickness: screenCfg.bar.thickness
    readonly property string barEdge: screenCfg.bar.edge
    readonly property bool barHiddenHere: (screenCfg.monitors.barHidden ?? []).includes(screenName)
    readonly property int barEdgeThickness: root.barHiddenHere ? frameThickness : barThickness
    readonly property int edgeLeft: barEdge === "left" ? barEdgeThickness : frameThickness
    readonly property int edgeRight: barEdge === "right" ? barEdgeThickness : frameThickness
    readonly property int edgeTop: barEdge === "top" ? barEdgeThickness : frameThickness
    readonly property int edgeBottom: barEdge === "bottom" ? barEdgeThickness : frameThickness
    readonly property string osdEdge: {
        switch (barEdge) {
        case "left": return "right";
        case "right": return "left";
        case "top": return "bottom";
        default: return "top";
        }
    }
    readonly property real osdBandSize: (root.osdEdge === "top" || root.osdEdge === "bottom")
        ? overlays.osdWidth : overlays.osdHeight
    readonly property real controlCenterWidth: screenCfg.drawers.controlCenterWidth
    readonly property real controlCenterProgress: root.isTarget ? Drawers.controlCenterProgress : 0
    readonly property real controlCenterInset: controlCenterWidth * controlCenterProgress
    readonly property real sidebarProgress: root.isTarget ? Drawers.sidebarProgress : 0
    readonly property real sidebarInset: Drawers.sidebarWidth * root.sidebarProgress
    readonly property real utilitiesProgress: root.isTarget ? Drawers.utilitiesProgress : 0
    readonly property real cutoutX: edgeLeft
    readonly property real cutoutY: edgeTop
    readonly property real cutoutRight: width - edgeRight - controlCenterInset - sidebarInset
    readonly property real cutoutBottom: height - edgeBottom
    readonly property real cutoutWidth: Math.max(0, cutoutRight - cutoutX)
    readonly property real cutoutHeight: Math.max(0, cutoutBottom - cutoutY)
    // ---- Launcher: bottom edge, centered, partial width --------------------
    // Width follows the launcher content so switching to the wallpaper grid
    // grows the drawer from launcherWidth to 1040 px with the emphasized curve.
    property real launcherFullWidth: launcherContent.implicitWidth + root.contentPadding * 2
    property real launcherFullHeight: launcherContent.implicitHeight + root.contentPadding * 2
    readonly property real launcherProgress: root.isTarget ? Drawers.launcherProgress : 0
    readonly property real launcherWidth: Math.min(launcherFullWidth, Math.max(0, cutoutWidth))
    readonly property real launcherX: cutoutX + (cutoutWidth - launcherWidth) / 2
    readonly property real launcherAreaHeight: launcherFullHeight * launcherProgress
    readonly property real launcherTop: cutoutBottom - launcherAreaHeight
    Behavior on launcherFullWidth {
        Anim {
            type: Anim.DefaultSpatial
        }
    }
    Behavior on launcherFullHeight {
        Anim {
            type: Anim.DefaultSpatial
        }
    }
    // ---- Power menu: bottom edge, centered, partial width ------------------
    readonly property real powerFullWidth: Math.min(760, Math.max(640, powerContent.implicitWidth + root.contentPadding * 2))
    property real powerFullHeight: powerContent.implicitHeight + root.contentPadding * 2
    readonly property real powerProgress: root.isTarget ? Drawers.powerProgress : 0
    readonly property real powerX: cutoutX + (cutoutWidth - powerFullWidth) / 2
    readonly property real powerWidth: Math.min(powerFullWidth, Math.max(0, cutoutWidth))
    readonly property real powerAreaHeight: powerFullHeight * powerProgress
    readonly property real powerTop: cutoutBottom - powerAreaHeight
    Behavior on powerFullHeight {
        Anim {
            type: Anim.DefaultSpatial
        }
    }
    // ---- Dashboard: top edge, centered, width/height from active tab ------
    readonly property real dashboardFullWidth: dashboardContent.implicitWidth
    readonly property real dashboardFullHeight: dashboardContent.implicitHeight
    readonly property real dashboardProgress: root.isTarget ? Drawers.dashboardProgress : 0
    readonly property real dashboardWidth: Math.min(dashboardFullWidth, Math.max(0, cutoutWidth))
    readonly property real dashboardX: cutoutX + (cutoutWidth - dashboardWidth) / 2
    readonly property real dashboardAreaHeight: dashboardFullHeight * dashboardProgress
    readonly property real dashboardTop: cutoutY
    // ---- Control center: right edge, full height ---------------------------
    readonly property real controlCenterLeft: cutoutRight
    readonly property real controlCenterAreaWidth: Math.max(0, controlCenterWidth * controlCenterProgress)
    readonly property int contentPadding: 12
    // Input mask regions exposed to Frame.
    readonly property alias powerMaskX: powerClip.x
    readonly property alias powerMaskY: powerClip.y
    readonly property alias powerMaskWidth: powerClip.width
    readonly property alias powerMaskHeight: powerClip.height
    readonly property alias toastsMaskX: overlays.toastsMaskX
    readonly property alias toastsMaskY: overlays.toastsMaskY
    readonly property alias toastsMaskWidth: overlays.toastsMaskWidth
    readonly property alias toastsMaskHeight: overlays.toastsMaskHeight
    readonly property alias osdMaskX: overlays.osdMaskX
    readonly property alias osdMaskY: overlays.osdMaskY
    readonly property alias osdMaskWidth: overlays.osdMaskWidth
    readonly property alias osdMaskHeight: overlays.osdMaskHeight
    readonly property alias utilitiesMaskX: overlays.utilitiesMaskX
    readonly property alias utilitiesMaskY: overlays.utilitiesMaskY
    readonly property alias utilitiesMaskWidth: overlays.utilitiesMaskWidth
    readonly property alias utilitiesMaskHeight: overlays.utilitiesMaskHeight
    readonly property alias statusToastsMaskX: overlays.statusToastsMaskX
    readonly property alias statusToastsMaskY: overlays.statusToastsMaskY
    readonly property alias statusToastsMaskWidth: overlays.statusToastsMaskWidth
    readonly property alias statusToastsMaskHeight: overlays.statusToastsMaskHeight
    // Launcher background (surface color, free top corners, extends into the
    // bottom frame so there is no seam along the junction).
    BottomDrawerBackground {
        drawerX: root.launcherX
        drawerWidth: root.launcherWidth
        drawerTop: root.launcherTop
        drawerHeight: root.launcherAreaHeight
        bottomY: root.height
        visible: root.launcherProgress > 0.0001 && root.launcherAreaHeight > 0.01
    }
    Flare {
        visible: root.launcherProgress > 0.0001
        fillCorner: "bottomRight"
        x: root.launcherX - radius + 1
        y: root.cutoutBottom - radius + 1
        scale: root.launcherProgress
    }
    Flare {
        visible: root.launcherProgress > 0.0001
        fillCorner: "bottomLeft"
        x: root.launcherX + root.launcherWidth - 1
        y: root.cutoutBottom - radius + 1
        scale: root.launcherProgress
    }
    // Launcher content clipped to the growing drawer area, anchored to the
    // bottom so it is revealed upward as the drawer opens.
    Item {
        id: launcherClip
        visible: root.launcherProgress > 0.0001
        opacity: Math.min(1, Math.max(0, root.launcherProgress))
        x: root.launcherX
        y: root.launcherTop
        width: root.launcherWidth
        height: root.launcherAreaHeight
        clip: true
        Launcher {
            id: launcherContent
            active: root.isTarget && Drawers.current === "launcher"
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: root.contentPadding
            width: Math.min(implicitWidth, parent.width - root.contentPadding * 2)
            height: implicitHeight
        }
    }
    // Power menu drawer: same bottom-edge geometry as the launcher, compact.
    BottomDrawerBackground {
        drawerX: root.powerX
        drawerWidth: root.powerWidth
        drawerTop: root.powerTop
        drawerHeight: root.powerAreaHeight
        bottomY: root.height
        visible: root.powerProgress > 0.0001 && root.powerAreaHeight > 0.01
    }
    Flare {
        visible: root.powerProgress > 0.0001
        fillCorner: "bottomRight"
        x: root.powerX - radius + 1
        y: root.cutoutBottom - radius + 1
        scale: root.powerProgress
    }
    Flare {
        visible: root.powerProgress > 0.0001
        fillCorner: "bottomLeft"
        x: root.powerX + root.powerWidth - 1
        y: root.cutoutBottom - radius + 1
        scale: root.powerProgress
    }
    Item {
        id: powerClip
        visible: root.powerProgress > 0.0001
        opacity: Math.min(1, Math.max(0, root.powerProgress))
        x: root.powerX
        y: root.powerTop
        width: root.powerWidth
        height: root.powerAreaHeight
        clip: true
        onVisibleChanged: {
            if (visible && powerContent.active)
                Qt.callLater(() => { if (powerContent.active) powerContent.forceActiveFocus(); });
        }
        PowerMenu {
            id: powerContent
            active: root.isTarget && Drawers.current === "power"
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: root.contentPadding
            width: Math.min(implicitWidth, parent.width - root.contentPadding * 2)
            height: implicitHeight
        }
    }
    // Dashboard drawer: top edge, centered, free bottom corners + flares.
    TopDrawerBackground {
        drawerX: root.dashboardX
        drawerWidth: root.dashboardWidth
        drawerTop: root.dashboardTop
        drawerHeight: root.dashboardAreaHeight
        topY: 0
        visible: root.dashboardProgress > 0.0001 && root.dashboardAreaHeight > 0.01
    }
    Flare {
        visible: root.dashboardProgress > 0.0001
        fillCorner: "topRight"
        x: root.dashboardX - radius + 1
        y: root.cutoutY - 1
        scale: root.dashboardProgress
    }
    Flare {
        visible: root.dashboardProgress > 0.0001
        fillCorner: "topLeft"
        x: root.dashboardX + root.dashboardWidth - 1
        y: root.cutoutY - 1
        scale: root.dashboardProgress
    }
    Item {
        id: dashboardClip
        visible: root.dashboardProgress > 0.0001
        opacity: Math.min(1, Math.max(0, root.dashboardProgress))
        x: root.dashboardX
        y: root.dashboardTop
        width: root.dashboardWidth
        height: root.dashboardAreaHeight
        clip: true
        Dashboard {
            id: dashboardContent
            active: root.isTarget && Drawers.current === "dashboard"
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.top
        }
    }
    DrawerEdgeSensors {
        anchors.fill: parent
        screenName: root.screenName
        isTarget: root.isTarget
        cutoutX: root.cutoutX
        cutoutY: root.cutoutY
        cutoutRight: root.cutoutRight
        cutoutBottom: root.cutoutBottom
        edgeTop: root.edgeTop
        edgeBottom: root.edgeBottom
        edgeLeft: root.edgeLeft
        edgeRight: root.edgeRight
        dashboardX: root.dashboardX
        dashboardTop: root.dashboardTop
        dashboardWidth: root.dashboardWidth
        dashboardHeight: root.dashboardAreaHeight
        osdEdge: root.osdEdge
        osdBandSize: root.osdBandSize
    }
    ControlCenterDrawer {
        progress: root.controlCenterProgress
        cutoutY: root.cutoutY
        cutoutHeight: root.cutoutHeight
        controlCenterLeft: root.controlCenterLeft
        controlCenterAreaWidth: root.controlCenterAreaWidth
        controlCenterWidth: root.controlCenterWidth
        active: root.isTarget && Drawers.current === "controlcenter"
        onSettingsRequested: root.settingsRequested()
    }
    DrawerOverlays {
        id: overlays
        screenName: root.screenName
        isTarget: root.isTarget
        cutoutX: root.cutoutX
        cutoutY: root.cutoutY
        cutoutRight: root.cutoutRight
        cutoutBottom: root.cutoutBottom
        edgeBottom: root.edgeBottom
        edgeRight: root.edgeRight
        screenFocused: root.screenFocused
    }
}
