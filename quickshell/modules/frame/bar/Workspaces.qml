pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.components
import qs.config
import qs.services
import "workspaces"

// Workspace capsule in Caelestia style: shapes (random Material shape when
// active, square when occupied, circle when empty), dots or numbers, with
// monochrome Material category icons for open windows. The active capsule
// wraps the active workspace and uses asymmetric leading/trailing edge
// animation so it stretches/trails smoothly when switching (Caelestia's
// active trail). Click a workspace to focus; scroll to cycle workspaces.
StyledRect {
    id: root

    property var screen: null
    property bool vertical: true

    readonly property int count: Math.max(1, Config.bar.workspaceCount)
    readonly property string style: Config.bar.workspaceStyle
    readonly property bool shapesStyle: root.style === "shapes" || root.style === "pills"
    readonly property bool activeIndicator: Config.bar.workspaces.activeIndicator
    readonly property bool activeTrail: Config.bar.workspaces.activeTrail
    readonly property bool occupiedBg: Config.bar.workspaces.occupiedBg
    readonly property bool showUnoccupied: Config.bar.workspaces.showUnoccupied
    readonly property bool perMonitor: Config.bar.workspaces.perMonitor
    readonly property int maxWindowIcons: Math.max(0, Config.bar.workspaces.maxWindowIcons)
    readonly property bool showWindows: Config.bar.workspaces.showWindows && root.maxWindowIcons > 0

    readonly property var monitor: Hypr.monitorFor(root.screen)
    readonly property int activeId: {
        const mon = root.monitor;
        return mon?.activeWorkspace?.id ?? Hypr.focusedWorkspace?.id ?? 1;
    }

    readonly property var workspaceIds: {
        // Touch the toplevel list so occupancy changes rebuild this model.
        const toplevelCount = Hyprland.toplevels?.values?.length ?? 0;
        const ids = [];
        if (root.showUnoccupied) {
            const offset = Math.floor((Math.max(1, root.activeId) - 1) / root.count) * root.count;
            for (let i = 0; i < root.count; i++)
                ids.push(offset + i + 1);
            return ids;
        }
        const limit = Math.max(root.count, root.activeId);
        for (let id = 1; id <= limit; id++) {
            if (id === root.activeId || root.isOccupied(id))
                ids.push(id);
        }
        if (ids.length <= root.count)
            return ids;
        const current = ids.indexOf(root.activeId);
        const start = Math.max(0, Math.min(ids.length - root.count, current - Math.floor(root.count / 2)));
        return ids.slice(start, start + root.count);
    }
    readonly property int activeIndex: root.workspaceIds.indexOf(root.activeId)

    readonly property var focusedShapes: [
        "Slanted", "Oval", "Pill", "Triangle", "Arrow", "Diamond", "Pentagon",
        "Gem", "VerySunny", "Sunny", "Cookie4Sided", "Cookie6Sided",
        "Cookie7Sided", "Cookie9Sided", "Cookie12Sided", "Clover4Leaf",
        "SoftBurst", "Ghostish"
    ]

    readonly property int slot: 32
    readonly property int padding: 6
    readonly property int spacing: 4
    readonly property int capsuleThickness: 44
    readonly property int windowIconSize: 22
    readonly property int windowIconStep: 22
    readonly property int windowIconGap: 2

    property real highlightStart: 0
    property real highlightEnd: root.slot
    property int highlightIndex: -1
    property bool highlightReady: false
    property bool highlightVertical: true

    function workspaceWindows(id: int): var {
        const toplevels = Hypr.toplevelsForWorkspace(id);
        if (!root.perMonitor)
            return toplevels;
        const workspace = Hypr.workspaceById(id);
        if (!workspace)
            return [];
        if (root.monitor && workspace.monitor !== root.monitor)
            return [];
        return toplevels;
    }

    function isOccupied(id: int): bool {
        return root.workspaceWindows(id).length > 0;
    }

    function isOnOtherMonitor(id: int): bool {
        if (root.perMonitor)
            return false;
        const workspace = Hypr.workspaceById(id);
        return !!(workspace && root.monitor && workspace.monitor !== root.monitor);
    }

    function animateHighlight(newStart: real, newEnd: real): void {
        const leading = Appearance.anim.defaultSpatial;
        const trailing = root.activeTrail ? Math.round(leading * 1.5) : leading;
        const goingUp = newStart < root.highlightStart;
        startAnim.stop();
        endAnim.stop();
        startAnim.duration = goingUp ? leading : trailing;
        endAnim.duration = goingUp ? trailing : leading;
        startAnim.to = newStart;
        endAnim.to = newEnd;
        startAnim.start();
        endAnim.start();
    }

    function syncActiveGeometry(): void {
        if (root.activeIndex < 0 || root.activeIndex >= slotRepeater.count) {
            root.highlightReady = false;
            return;
        }
        const item = slotRepeater.itemAt(root.activeIndex);
        if (!item)
            return;
        const point = item.mapToItem(root, 0, 0);
        const newStart = root.vertical ? point.y : point.x;
        const newEnd = newStart + (root.vertical ? item.height : item.width);
        const indexChanged = root.highlightIndex !== root.activeIndex;
        const axisChanged = root.highlightVertical !== root.vertical;
        root.highlightIndex = root.activeIndex;
        root.highlightVertical = root.vertical;

        if (!root.highlightReady || axisChanged || !root.activeIndicator || Appearance.anim.scale <= 0) {
            root.highlightReady = true;
            startAnim.stop();
            endAnim.stop();
            root.highlightStart = newStart;
            root.highlightEnd = newEnd;
            return;
        }
        if (indexChanged) {
            root.animateHighlight(newStart, newEnd);
        } else if (!startAnim.running && !endAnim.running) {
            // Follow active-cell size changes directly (animated icon extent).
            root.highlightStart = newStart;
            root.highlightEnd = newEnd;
        }
    }

    onActiveIndexChanged: Qt.callLater(syncActiveGeometry)
    onActiveIndicatorChanged: {
        if (!root.activeIndicator) {
            startAnim.stop();
            endAnim.stop();
        }
        Qt.callLater(syncActiveGeometry);
    }
    onWorkspaceIdsChanged: Qt.callLater(syncActiveGeometry)
    onWidthChanged: Qt.callLater(syncActiveGeometry)
    onHeightChanged: Qt.callLater(syncActiveGeometry)
    onVerticalChanged: {
        root.highlightVertical = root.vertical;
        Qt.callLater(syncActiveGeometry);
    }
    Component.onCompleted: Qt.callLater(syncActiveGeometry)

    NumberAnimation {
        id: startAnim
        target: root
        property: "highlightStart"
        duration: Appearance.anim.defaultSpatial
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Appearance.anim.defaultSpatialCurve
        onFinished: Qt.callLater(root.syncActiveGeometry)
    }

    NumberAnimation {
        id: endAnim
        target: root
        property: "highlightEnd"
        duration: Appearance.anim.defaultSpatial
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Appearance.anim.defaultSpatialCurve
        onFinished: Qt.callLater(root.syncActiveGeometry)
    }

    implicitWidth: root.vertical ? root.capsuleThickness : slotGrid.implicitWidth + root.padding * 2
    implicitHeight: root.vertical ? slotGrid.implicitHeight + root.padding * 2 : root.capsuleThickness
    color: Colors.surface_container
    radius: root.capsuleThickness / 2
    clip: true

    // Primary capsule wrapping the active workspace (shape + window icons).
    // Its leading and trailing edges follow different durations when the
    // active workspace changes, producing Caelestia's trailing stretch.
    StyledRect {
        id: highlight
        visible: root.activeIndicator && root.highlightReady && root.activeIndex >= 0
        color: Colors.primary
        x: root.vertical ? root.padding : root.highlightStart
        y: root.vertical ? root.highlightStart : root.padding
        width: root.vertical ? root.slot : Math.max(0, root.highlightEnd - root.highlightStart)
        height: root.vertical ? Math.max(0, root.highlightEnd - root.highlightStart) : root.slot
        radius: Math.min(width, height) / 2
    }

    Grid {
        id: slotGrid
        x: root.padding
        y: root.padding
        columns: root.vertical ? 1 : Math.max(1, slotRepeater.count)
        rows: root.vertical ? Math.max(1, slotRepeater.count) : 1
        flow: Grid.LeftToRight
        spacing: root.spacing

        Repeater {
            id: slotRepeater
            model: root.workspaceIds

            delegate: WorkspaceCell {
                id: workspaceCell

                current: root.activeId === workspaceCell.wsId
                windows: root.workspaceWindows(workspaceCell.wsId)
                occupied: workspaceCell.windows.length > 0
                iconCount: root.showWindows
                    ? Math.min(workspaceCell.windows.length, root.maxWindowIcons)
                    : 0
                activePill: root.activeIndicator && workspaceCell.current
                vertical: root.vertical
                style: root.style
                shapesStyle: root.shapesStyle
                occupiedBg: root.occupiedBg
                maxWindowIcons: root.maxWindowIcons
                onOtherMonitor: root.isOnOtherMonitor(workspaceCell.wsId)
                slot: root.slot
                windowIconSize: root.windowIconSize
                windowIconStep: root.windowIconStep
                windowIconGap: root.windowIconGap
                focusedShapes: root.focusedShapes

                onXChanged: if (current) Qt.callLater(root.syncActiveGeometry)
                onYChanged: if (current) Qt.callLater(root.syncActiveGeometry)
                onWidthChanged: if (current) Qt.callLater(root.syncActiveGeometry)
                onHeightChanged: if (current) Qt.callLater(root.syncActiveGeometry)
                onClicked: Hypr.focusWorkspace(workspaceCell.wsId)
            }
        }
    }

    WheelHandler {
        enabled: Config.bar.scrollActions.workspaces
        onWheel: event => {
            if (event.angleDelta.y === 0)
                return;
            Hypr.cycleWorkspace(event.angleDelta.y < 0 ? 1 : -1, root.count, root.screen);
            event.accepted = true;
        }
    }
}
