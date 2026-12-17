pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.components
import qs.config
import qs.services

// Workspace capsule: pills, dots or numbers, with optional active indicator,
// occupied background, window app icons and per-monitor filtering.
// Click a workspace to focus it; scroll to move to the next/previous one.
StyledRect {
    id: root

    property var screen: null
    property bool vertical: true

    readonly property int count: Math.max(1, Config.bar.workspaceCount)
    readonly property string style: Config.bar.workspaceStyle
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

    readonly property int slot: 32
    readonly property int padding: 6
    readonly property int capsuleThickness: 44
    readonly property int iconSize: 12
    readonly property int iconStep: 14

    property real activeCellX: 0
    property real activeCellY: 0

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

    function syncActiveGeometry(): void {
        if (root.activeIndex < 0 || root.activeIndex >= slotRepeater.count)
            return;
        const item = slotRepeater.itemAt(root.activeIndex);
        if (!item)
            return;
        const point = item.mapToItem(root, 0, 0);
        root.activeCellX = point.x;
        root.activeCellY = point.y;
    }

    onActiveIndexChanged: Qt.callLater(syncActiveGeometry)
    onWorkspaceIdsChanged: Qt.callLater(syncActiveGeometry)
    onWidthChanged: Qt.callLater(syncActiveGeometry)
    onHeightChanged: Qt.callLater(syncActiveGeometry)
    onVerticalChanged: Qt.callLater(syncActiveGeometry)
    Component.onCompleted: Qt.callLater(syncActiveGeometry)

    implicitWidth: root.vertical ? root.capsuleThickness : slotGrid.implicitWidth + root.padding * 2
    implicitHeight: root.vertical ? slotGrid.implicitHeight + root.padding * 2 : root.capsuleThickness
    color: Colors.surface_container
    radius: root.capsuleThickness / 2

    // Trailing ghost highlight (active trail) sits behind the main highlight.
    StyledRect {
        visible: root.activeIndicator && root.activeTrail && root.activeIndex >= 0
        opacity: visible ? 0.28 : 0
        color: root.style === "numbers" ? Colors.primary : Colors.primary

        width: root.style === "pills"
            ? (root.vertical ? 8 : 32)
            : root.style === "dots" ? 10 : 26
        height: root.style === "pills"
            ? (root.vertical ? 32 : 8)
            : root.style === "dots" ? 10 : 26
        radius: root.style === "pills" ? 4 : root.style === "dots" ? 5 : 13

        x: root.activeCellX + (root.slot - width) / 2
        y: root.activeCellY + (root.slot - height) / 2

        Behavior on x {
            NumberAnimation {
                duration: Appearance.anim.emphasized
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.anim.emphasizedCurve
            }
        }
        Behavior on y {
            NumberAnimation {
                duration: Appearance.anim.emphasized
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.anim.emphasizedCurve
            }
        }
        Behavior on opacity {
            NumberAnimation {
                duration: Appearance.anim.standard
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.anim.standardCurve
            }
        }
    }

    // Moving highlight shared by all three styles.
    StyledRect {
        id: highlight
        visible: root.activeIndicator && root.activeIndex >= 0
        color: root.style === "numbers" ? Colors.surface_container_highest : Colors.primary

        width: root.style === "pills"
            ? (root.vertical ? 8 : 32)
            : root.style === "dots" ? 10 : 26
        height: root.style === "pills"
            ? (root.vertical ? 32 : 8)
            : root.style === "dots" ? 10 : 26
        radius: root.style === "pills" ? 4 : root.style === "dots" ? 5 : 13

        x: root.activeCellX + (root.slot - width) / 2
        y: root.activeCellY + (root.slot - height) / 2

        Behavior on x {
            NumberAnimation {
                duration: Appearance.anim.standard
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.anim.standardCurve
            }
        }
        Behavior on y {
            NumberAnimation {
                duration: Appearance.anim.standard
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.anim.standardCurve
            }
        }
        Behavior on width {
            NumberAnimation {
                duration: Appearance.anim.standard
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.anim.standardCurve
            }
        }
        Behavior on height {
            NumberAnimation {
                duration: Appearance.anim.standard
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.anim.standardCurve
            }
        }
        Behavior on radius {
            NumberAnimation {
                duration: Appearance.anim.standard
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.anim.standardCurve
            }
        }
        Behavior on color {
            ColorAnimation {
                duration: Appearance.anim.standard
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.anim.standardCurve
            }
        }
    }

    Grid {
        id: slotGrid
        x: root.padding
        y: root.padding
        columns: root.vertical ? 1 : Math.max(1, slotRepeater.count)
        rows: root.vertical ? Math.max(1, slotRepeater.count) : 1
        flow: Grid.LeftToRight
        spacing: 0

        Repeater {
            id: slotRepeater
            model: root.workspaceIds

            delegate: Item {
                id: workspaceSlot

                required property int index
                required property var modelData

                readonly property int wsId: workspaceSlot.modelData
                readonly property bool current: root.activeId === workspaceSlot.wsId
                readonly property var windows: root.workspaceWindows(workspaceSlot.wsId)
                readonly property bool occupied: workspaceSlot.windows.length > 0
                readonly property int iconCount: root.showWindows
                    ? Math.min(workspaceSlot.windows.length, root.maxWindowIcons)
                    : 0
                readonly property bool hasIcons: workspaceSlot.iconCount > 0
                readonly property real iconExtent: workspaceSlot.hasIcons
                    ? 4 + workspaceSlot.iconCount * root.iconSize + (workspaceSlot.iconCount - 1) * 2
                    : 0

                width: root.vertical ? root.slot : root.slot + workspaceSlot.iconExtent
                height: root.vertical ? root.slot + workspaceSlot.iconExtent : root.slot

                onXChanged: if (workspaceSlot.current) Qt.callLater(root.syncActiveGeometry)
                onYChanged: if (workspaceSlot.current) Qt.callLater(root.syncActiveGeometry)
                Component.onCompleted: if (workspaceSlot.current) Qt.callLater(root.syncActiveGeometry)

                // Occupied workspace background. The active slot shows the
                // moving highlight instead so the two backgrounds never stack.
                StyledRect {
                    visible: root.occupiedBg && workspaceSlot.occupied
                        && !(workspaceSlot.current && root.activeIndicator)
                    opacity: visible ? 1 : 0
                    x: (root.slot - width) / 2
                    y: (root.slot - height) / 2
                    width: root.style === "numbers" ? 26 : 28
                    height: width
                    radius: root.style === "numbers" ? 13 : 14
                    color: Colors.surface_container_highest

                    Behavior on opacity {
                        NumberAnimation {
                            duration: Appearance.anim.standard
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: Appearance.anim.standardCurve
                        }
                    }
                    Behavior on color {
                        ColorAnimation {
                            duration: Appearance.anim.standard
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: Appearance.anim.standardCurve
                        }
                    }
                }

                Rectangle {
                    visible: root.style !== "numbers" && (!workspaceSlot.current || !root.activeIndicator)
                    x: (root.slot - width) / 2
                    y: (root.slot - height) / 2
                    width: workspaceSlot.current ? 10 : 8
                    height: width
                    radius: width / 2
                    color: workspaceSlot.current
                        ? Colors.primary
                        : workspaceSlot.occupied ? Colors.on_surface_variant : Colors.outline

                    Behavior on color {
                        ColorAnimation {
                            duration: Appearance.anim.hover
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: Appearance.anim.standardCurve
                        }
                    }
                    Behavior on width {
                        NumberAnimation {
                            duration: Appearance.anim.standard
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: Appearance.anim.standardCurve
                        }
                    }
                    Behavior on x {
                        NumberAnimation {
                            duration: Appearance.anim.standard
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: Appearance.anim.standardCurve
                        }
                    }
                    Behavior on y {
                        NumberAnimation {
                            duration: Appearance.anim.standard
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: Appearance.anim.standardCurve
                        }
                    }
                }

                Text {
                    visible: root.style === "numbers"
                    x: 0
                    y: 0
                    width: root.slot
                    height: root.slot
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    text: String(workspaceSlot.wsId)
                    color: workspaceSlot.current ? Colors.primary : Colors.on_surface_variant
                    font.family: Appearance.fonts.ui
                    font.pixelSize: 14
                    font.weight: workspaceSlot.current ? Font.Medium : Font.Normal

                    Behavior on color {
                        ColorAnimation {
                            duration: Appearance.anim.hover
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: Appearance.anim.standardCurve
                        }
                    }
                }

                // Window app icons for this workspace, stacked along the bar.
                Repeater {
                    model: workspaceSlot.iconCount

                    delegate: Item {
                        id: windowIcon

                        required property int index

                        readonly property var toplevel: workspaceSlot.windows[windowIcon.index] ?? null
                        readonly property string appId: Hypr.toplevelAppId(windowIcon.toplevel)
                        readonly property string iconName: Hypr.appIconForId(windowIcon.appId)

                        x: root.vertical
                            ? (root.slot - root.iconSize) / 2
                            : root.slot + 4 + windowIcon.index * root.iconStep
                        y: root.vertical
                            ? root.slot + 4 + windowIcon.index * root.iconStep
                            : (root.slot - root.iconSize) / 2
                        width: root.iconSize
                        height: root.iconSize

                        Image {
                            id: winImage
                            anchors.fill: parent
                            source: windowIcon.iconName ? Quickshell.iconPath(windowIcon.iconName, true) : ""
                            sourceSize.width: 24
                            sourceSize.height: 24
                            fillMode: Image.PreserveAspectFit
                            smooth: true
                            visible: status === Image.Ready && source != ""
                        }

                        MaterialIcon {
                            anchors.centerIn: parent
                            visible: !winImage.visible
                            icon: "web_asset"
                            size: root.iconSize
                            color: Colors.on_surface_variant
                        }
                    }
                }

                StateLayer {
                    radius: root.slot / 2
                    hovered: slotMouse.containsMouse
                    pressed: slotMouse.pressed
                }

                MouseArea {
                    id: slotMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Hypr.focusWorkspace(workspaceSlot.wsId)
                }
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
