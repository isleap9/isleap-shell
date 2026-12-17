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

    anchors.fill: parent

    property string screenName: ""
    property point statusAnchor: Qt.point(-1, -1)

    signal settingsRequested

    readonly property bool isTarget: Drawers.targetScreen === "" || Drawers.targetScreen === screenName
    readonly property bool screenFocused: {
        const monitor = Hypr.focusedMonitor;
        return !monitor || monitor.name === root.screenName;
    }

    readonly property int frameThickness: Config.appearance.frameThickness
    readonly property int barThickness: Config.bar.thickness
    readonly property string barEdge: Config.bar.edge
    readonly property bool barHiddenHere: (Config.monitors.barHidden ?? []).includes(screenName)
    readonly property int barEdgeThickness: root.barHiddenHere ? frameThickness : barThickness

    readonly property int edgeLeft: barEdge === "left" ? barEdgeThickness : frameThickness
    readonly property int edgeRight: barEdge === "right" ? barEdgeThickness : frameThickness
    readonly property int edgeTop: barEdge === "top" ? barEdgeThickness : frameThickness
    readonly property int edgeBottom: barEdge === "bottom" ? barEdgeThickness : frameThickness

    readonly property real controlCenterWidth: Config.drawers.controlCenterWidth
    readonly property real controlCenterProgress: root.isTarget ? Drawers.controlCenterProgress : 0
    readonly property real controlCenterInset: controlCenterWidth * controlCenterProgress

    readonly property real cutoutX: edgeLeft
    readonly property real cutoutY: edgeTop
    readonly property real cutoutRight: width - edgeRight - controlCenterInset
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
    readonly property real powerFullWidth: 640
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
    readonly property alias toastsMaskX: toasts.maskX
    readonly property alias toastsMaskY: toasts.maskY
    readonly property alias toastsMaskWidth: toasts.maskWidth
    readonly property alias toastsMaskHeight: toasts.maskHeight
    readonly property alias osdMaskX: osd.maskX
    readonly property alias osdMaskY: osd.maskY
    readonly property alias osdMaskWidth: osd.maskWidth
    readonly property alias osdMaskHeight: osd.maskHeight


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

    // Hovering the top frame edge opens the dashboard when the bar is not
    // already occupying that edge.
    Item {
        id: dashboardHoverSensor

        readonly property bool sensorEnabled: Config.dashboard.enabled
            && Config.dashboard.openOnHover
            && Config.bar.edge !== "top"

        visible: enabled
        enabled: sensorEnabled
        x: root.cutoutX
        y: 0
        width: root.cutoutWidth
        height: Math.max(1, root.edgeTop)

        HoverHandler {
            id: dashboardHover
            onHoveredChanged: {
                if (hovered && dashboardHoverSensor.enabled && Drawers.current === "")
                    dashboardHoverTimer.restart();
                else if (!hovered)
                    dashboardHoverTimer.stop();
            }
        }
    }

    Timer {
        id: dashboardHoverTimer
        interval: Math.max(0, Config.drawers.hoverDelayMs)
        repeat: false
        onTriggered: {
            if (dashboardHoverSensor.enabled && Config.dashboard.enabled && Config.dashboard.openOnHover && Drawers.current === "")
                Drawers.openOn("dashboard", root.screenName);
        }
    }

    // Bottom frame edge opens the launcher on hover (when enabled) or via a
    // drag up/down gesture (when hover is off). Disabled when the bar occupies
    // the bottom edge, and limited to the frame strip so it never covers the
    // search field, result rows or bar buttons.
    Item {
        id: launcherHoverSensor

        readonly property bool sensorEnabled: Config.launcher.enabled
            && Config.bar.edge !== "bottom"

        visible: enabled
        enabled: sensorEnabled
        x: root.cutoutX
        y: root.cutoutBottom
        width: root.cutoutWidth
        height: Math.max(1, root.edgeBottom)

        HoverHandler {
            id: launcherEdgeHover
            enabled: Config.launcher.enabled && Config.launcher.showOnHover
                && Config.bar.edge !== "bottom"
            onHoveredChanged: {
                if (hovered && launcherHoverSensor.enabled && Config.launcher.showOnHover && Drawers.current === "")
                    launcherEdgeHoverTimer.restart();
                else if (!hovered)
                    launcherEdgeHoverTimer.stop();
            }
        }

        MouseArea {
            id: launcherEdgeDrag
            anchors.fill: parent
            enabled: Config.launcher.enabled && !Config.launcher.showOnHover
                && Config.bar.edge !== "bottom"
            acceptedButtons: Qt.LeftButton
            preventStealing: true
            property real pressY: 0

            onPressed: mouse => {
                pressY = mouse.y;
            }
            onPositionChanged: mouse => {
                if (!pressed)
                    return;
                const threshold = Math.max(1, Config.launcher.dragThreshold || 50);
                const delta = pressY - mouse.y;
                if (delta >= threshold && Drawers.current === "")
                    Drawers.openOn("launcher", root.screenName);
                else if (-delta >= threshold && Drawers.current === "launcher" && root.isTarget)
                    Drawers.close();
            }
        }
    }

    Timer {
        id: launcherEdgeHoverTimer
        interval: Math.max(0, Config.drawers.hoverDelayMs)
        repeat: false
        onTriggered: {
            if (launcherHoverSensor.enabled && Config.launcher.enabled && Config.launcher.showOnHover
                && Config.bar.edge !== "bottom" && Drawers.current === "")
                Drawers.openOn("launcher", root.screenName);
        }
    }

    // Control center content: a fixed-size card anchored to the right side,
    // revealed as the clipped drawer area expands leftward.
    Item {
        id: controlCenterClip
        visible: root.controlCenterProgress > 0.0001
        opacity: Math.min(1, Math.max(0, root.controlCenterProgress))
        x: root.controlCenterLeft + root.contentPadding
        y: root.cutoutY + root.contentPadding
        width: Math.max(0, root.controlCenterAreaWidth - root.contentPadding * 2)
        height: Math.max(0, root.cutoutHeight - root.contentPadding * 2)
        clip: true

        StyledRect {
            id: controlCenterContent
            x: parent.width - width
            y: 0
            width: Math.max(0, root.controlCenterWidth - root.contentPadding * 2)
            height: root.cutoutHeight - root.contentPadding * 2
            radius: Appearance.radii.card
            color: Colors.surface_container

            ControlCenter {
                id: controlCenter
                anchors.fill: parent
                anchors.margins: 12
                active: root.isTarget && Drawers.current === "controlcenter"
                onSettingsRequested: root.settingsRequested()
                onPowerRequested: Drawers.toggle("power")
            }
        }
    }

    // Notification toasts (attached to the configured frame corner).
    Toasts {
        id: toasts
        cutoutLeft: root.cutoutX
        cutoutTop: root.cutoutY
        cutoutRight: root.cutoutRight
        cutoutBottom: root.cutoutBottom
        screenFocused: root.screenFocused
    }

    // Volume / brightness OSD (edge opposite the bar).
    Osd {
        id: osd
        cutoutX: root.cutoutX
        cutoutY: root.cutoutY
        cutoutRight: root.cutoutRight
        cutoutBottom: root.cutoutBottom
        screenFocused: root.screenFocused
    }

}
