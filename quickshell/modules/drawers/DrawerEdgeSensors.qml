import QtQuick
import qs.config
import qs.services
import "../../services/DrawerRules.js" as DrawerRules

// Frame-edge hover and drag sensors for the dashboard (top edge), launcher
// (bottom edge) and OSD hover band shared-edge precedence. Only the outer
// frame strips are covered, never drawer content or bar buttons.
Item {
    id: root

    property string screenName: ""
    property bool isTarget: false
    property real cutoutX: 0
    property real cutoutY: 0
    property real cutoutRight: 0
    property real cutoutBottom: 0
    property real edgeTop: 0
    property real edgeBottom: 0
    property real edgeLeft: 0
    property real edgeRight: 0
    property real dashboardX: 0
    property real dashboardTop: 0
    property real dashboardWidth: 0
    property real dashboardHeight: 0
    property string osdEdge: ""
    property real osdBandSize: 0

    property bool dashboardEdgeHovered: false
    property bool dashboardAreaHovered: false

    readonly property bool dashboardHoverEnabled: DrawerRules.dashboardHoverEnabled(
        Config.dashboard.enabled, Config.dashboard.openOnHover, Config.dashboard.showOnHover
    ) && Config.bar.edge !== "top"
    readonly property real cutoutWidth: Math.max(0, root.cutoutRight - root.cutoutX)
    readonly property real cutoutHeight: Math.max(0, root.cutoutBottom - root.cutoutY)
    readonly property bool osdSensorEnabled: Config.osd.enabled && Config.osd.showOnHover
        && Drawers.current === "" && root.osdBandSize > 0
    readonly property bool osdVertical: root.osdEdge === "left" || root.osdEdge === "right"
    readonly property real osdBandThickness: {
        switch (root.osdEdge) {
        case "top": return root.edgeTop;
        case "bottom": return root.edgeBottom;
        case "left": return root.edgeLeft;
        case "right": return root.edgeRight;
        default: return 0;
        }
    }

    function hoverBlockedByOsd(edge: string, localX: real): bool {
        const sharedEdge = Drawers.current === "" && root.osdEdge === edge;
        return DrawerRules.drawerHoverBlockedByOsdBand(
            Config.osd.enabled, Config.osd.showOnHover, sharedEdge,
            localX, root.cutoutWidth / 2, root.osdBandSize
        );
    }

    function updateDashboardHover(): void {
        const hovered = dashboardHover.hovered;
        const blocked = hovered && root.hoverBlockedByOsd("top", dashboardHover.point.position.x);
        root.dashboardEdgeHovered = hovered && !blocked;
        if (hovered && !blocked && root.dashboardHoverEnabled && Drawers.current === "")
            dashboardHoverTimer.restart();
        else
            dashboardHoverTimer.stop();
        root.updateDashboardLeave();
    }

    function updateDashboardLeave(): void {
        if (!Drawers.dashboardHoverActive || Drawers.current !== "dashboard" || !root.isTarget) {
            dashboardLeaveTimer.stop();
            return;
        }
        if (root.dashboardEdgeHovered || root.dashboardAreaHovered)
            dashboardLeaveTimer.stop();
        else
            dashboardLeaveTimer.restart();
    }

    function updateLauncherHover(): void {
        const hovered = launcherEdgeHover.hovered;
        const blocked = hovered && root.hoverBlockedByOsd("bottom", launcherEdgeHover.point.position.x);
        if (hovered && !blocked && Config.launcher.enabled && Config.launcher.showOnHover
            && Config.bar.edge !== "bottom" && Drawers.current === "")
            launcherEdgeHoverTimer.restart();
        else
            launcherEdgeHoverTimer.stop();
    }

    Connections {
        target: Drawers
        function onCurrentChanged(): void {
            root.updateDashboardHover();
            root.updateLauncherHover();
            if (Drawers.current !== "")
                OsdState.setHovered(false);
            root.updateDashboardLeave();
        }
        function onDashboardHoverActiveChanged(): void { root.updateDashboardLeave(); }
    }

    Connections {
        target: Config.osd
        function onEnabledChanged(): void {
            root.updateDashboardHover();
            root.updateLauncherHover();
        }
        function onShowOnHoverChanged(): void {
            root.updateDashboardHover();
            root.updateLauncherHover();
        }
    }

    // ---- Dashboard: top edge hover + drag + pointer-leave auto-close ------
    Item {
        id: dashboardHoverSensor

        visible: enabled
        enabled: Config.dashboard.enabled && Config.bar.edge !== "top"
        x: root.cutoutX
        y: 0
        width: root.cutoutWidth
        height: Math.max(1, root.edgeTop)

        HoverHandler {
            id: dashboardHover
            enabled: root.dashboardHoverEnabled
            onHoveredChanged: root.updateDashboardHover()
            onPointChanged: root.updateDashboardHover()
        }

        MouseArea {
            id: dashboardEdgeDrag
            anchors.fill: parent
            enabled: Config.dashboard.enabled && Config.bar.edge !== "top"
            acceptedButtons: Qt.LeftButton
            preventStealing: true
            property real pressY: 0

            onPressed: mouse => {
                pressY = mouse.y;
            }
            onPositionChanged: mouse => {
                if (!pressed)
                    return;
                const action = DrawerRules.dashboardDrag(
                    mouse.y - pressY,
                    Math.max(1, Config.dashboard.dragThreshold || 50),
                    Drawers.current === "dashboard"
                );
                if (action === "open" && Drawers.current === "")
                    Drawers.openOn("dashboard", root.screenName);
                else if (action === "close" && Drawers.current === "dashboard" && root.isTarget)
                    Drawers.close();
            }
        }
    }

    Timer {
        id: dashboardHoverTimer
        interval: Math.max(0, Config.drawers.hoverDelayMs)
        repeat: false
        onTriggered: {
            if (root.dashboardHoverEnabled && Drawers.current === "")
                Drawers.openHover("dashboard", root.screenName);
        }
    }

    Item {
        id: dashboardAreaHover

        visible: Drawers.current === "dashboard" && root.isTarget && root.dashboardHeight > 0.01
        enabled: visible
        x: root.dashboardX
        y: root.dashboardTop
        width: root.dashboardWidth
        height: Math.max(0, root.dashboardHeight)

        HoverHandler {
            id: dashboardAreaHoverHandler
            onHoveredChanged: {
                root.dashboardAreaHovered = hovered;
                root.updateDashboardLeave();
            }
        }

        DragHandler {
            id: dashboardCloseDrag
            target: null
            xAxis.enabled: false
            property bool fired: false
            onActiveChanged: { if (active) fired = false; }
            onTranslationChanged: {
                if (!active || fired)
                    return;
                const threshold = Math.max(1, Config.dashboard.dragThreshold || 50);
                if (DrawerRules.dashboardDrag(translation.y, threshold, true) === "close") { fired = true; Drawers.close(); }
            }
        }

        onVisibleChanged: {
            if (!visible) {
                root.dashboardAreaHovered = false;
                root.updateDashboardLeave();
            }
        }
    }

    Timer {
        id: dashboardLeaveTimer
        interval: 200
        repeat: false
        onTriggered: {
            if (Drawers.dashboardHoverActive && Drawers.current === "dashboard"
                && root.isTarget && !root.dashboardEdgeHovered && !root.dashboardAreaHovered)
                Drawers.close();
        }
    }

    // ---- Launcher: bottom edge hover + drag --------------------------------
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
            onHoveredChanged: root.updateLauncherHover()
            onPointChanged: root.updateLauncherHover()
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

    // ---- OSD: centered hover band along the edge opposite the bar ---------
    Item {
        id: osdEdgeSensor

        visible: enabled
        enabled: root.osdSensorEnabled
        x: root.osdVertical
            ? (root.osdEdge === "left" ? 0 : root.cutoutRight)
            : root.cutoutX + Math.max(0, (root.cutoutWidth - root.osdBandSize) / 2)
        y: root.osdVertical
            ? root.cutoutY + Math.max(0, (root.cutoutHeight - root.osdBandSize) / 2)
            : (root.osdEdge === "top" ? 0 : root.cutoutBottom)
        width: root.osdVertical ? Math.max(1, root.osdBandThickness) : Math.max(1, root.osdBandSize)
        height: root.osdVertical ? Math.max(1, root.osdBandSize) : Math.max(1, root.osdBandThickness)

        HoverHandler {
            id: osdEdgeHover
            onHoveredChanged: OsdState.setHovered(hovered)
        }
    }
}
