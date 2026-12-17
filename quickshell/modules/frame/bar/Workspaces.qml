pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.components
import qs.config
import qs.services

// Workspace capsule in Caelestia style: shapes (random Material shape when
// active, square when occupied, circle when empty), dots or numbers. The
// active workspace is wrapped in a primary capsule with on_primary content,
// and open windows on each workspace show as monochrome Material category
// icons. Click a workspace to focus it; scroll to cycle workspaces.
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
        "Oval", "Pill", "Triangle", "Arrow", "Diamond", "Pentagon", "Gem",
        "VerySunny", "Sunny", "Cookie4Sided", "Cookie6Sided", "Cookie7Sided",
        "Cookie9Sided", "Cookie12Sided", "SoftBurst", "Fan", "Arch", "ClamShell"
    ]

    readonly property int slot: 32
    readonly property int padding: 6
    readonly property int capsuleThickness: 44
    readonly property int windowIconSize: 16
    readonly property int windowIconStep: 16
    readonly property int windowIconGap: 2

    property real activeCellX: 0
    property real activeCellY: 0
    property real activeCellWidth: root.slot
    property real activeCellHeight: root.slot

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
        root.activeCellWidth = item.width;
        root.activeCellHeight = item.height;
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

    // Trailing ghost highlight (active trail) sits behind the main capsule.
    StyledRect {
        visible: root.activeIndicator && root.activeTrail && root.activeIndex >= 0
        opacity: visible ? 0.28 : 0
        color: Colors.primary
        x: root.activeCellX
        y: root.activeCellY
        width: root.activeCellWidth
        height: root.activeCellHeight
        radius: Math.min(width, height) / 2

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
        Behavior on width {
            NumberAnimation {
                duration: Appearance.anim.emphasized
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.anim.emphasizedCurve
            }
        }
        Behavior on height {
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

    // Primary capsule wrapping the active workspace (shape + window icons).
    StyledRect {
        id: highlight
        visible: root.activeIndicator && root.activeIndex >= 0
        color: Colors.primary
        x: root.activeCellX
        y: root.activeCellY
        width: root.activeCellWidth
        height: root.activeCellHeight
        radius: Math.min(width, height) / 2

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
                    ? root.windowIconGap + workspaceSlot.iconCount * root.windowIconStep
                    : 0
                readonly property bool activePill: root.activeIndicator && workspaceSlot.current
                readonly property color fgColor: workspaceSlot.activePill
                    ? Colors.on_primary
                    : (workspaceSlot.current || workspaceSlot.occupied ? Colors.on_surface : Colors.outline)
                readonly property color iconColor: workspaceSlot.activePill
                    ? Colors.on_primary
                    : Colors.on_surface_variant

                property string focusedShape: root.focusedShapes[0]

                function pickShape(): void {
                    focusedShape = root.focusedShapes[Math.floor(Math.random() * root.focusedShapes.length)];
                }

                onCurrentChanged: {
                    if (current)
                        pickShape();
                }
                Component.onCompleted: {
                    if (current)
                        pickShape();
                    if (current)
                        Qt.callLater(root.syncActiveGeometry);
                }

                width: root.vertical ? root.slot : root.slot + workspaceSlot.iconExtent
                height: root.vertical ? root.slot + workspaceSlot.iconExtent : root.slot

                onXChanged: if (current) Qt.callLater(root.syncActiveGeometry)
                onYChanged: if (current) Qt.callLater(root.syncActiveGeometry)
                onWidthChanged: if (current) Qt.callLater(root.syncActiveGeometry)
                onHeightChanged: if (current) Qt.callLater(root.syncActiveGeometry)

                // Occupied workspace background (full cell, hidden under the active capsule).
                StyledRect {
                    visible: root.occupiedBg && workspaceSlot.occupied && !workspaceSlot.activePill
                    opacity: visible ? 1 : 0
                    x: 1
                    y: 1
                    width: workspaceSlot.width - 2
                    height: workspaceSlot.height - 2
                    radius: Math.min(width, height) / 2
                    color: Colors.surface_container_highest

                    Behavior on opacity {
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
                }

                // Workspace indicator area (always 32x32 at the cell origin).
                Item {
                    x: 0
                    y: 0
                    width: root.slot
                    height: root.slot

                    // Shapes style: random Material shape when active, square
                    // when occupied, small circle when empty.
                    M3Shape {
                        visible: root.shapesStyle && workspaceSlot.current
                        anchors.centerIn: parent
                        implicitSize: 22
                        shape: workspaceSlot.focusedShape
                        color: workspaceSlot.fgColor

                        Behavior on color {
                            ColorAnimation {
                                duration: Appearance.anim.hover
                                easing.type: Easing.BezierSpline
                                easing.bezierCurve: Appearance.anim.standardCurve
                            }
                        }
                    }

                    Rectangle {
                        visible: root.shapesStyle && !workspaceSlot.current && workspaceSlot.occupied
                        anchors.centerIn: parent
                        width: 11
                        height: 11
                        radius: 2
                        color: workspaceSlot.fgColor

                        Behavior on color {
                            ColorAnimation {
                                duration: Appearance.anim.hover
                                easing.type: Easing.BezierSpline
                                easing.bezierCurve: Appearance.anim.standardCurve
                            }
                        }
                    }

                    M3Shape {
                        visible: root.shapesStyle && !workspaceSlot.current && !workspaceSlot.occupied
                        anchors.centerIn: parent
                        implicitSize: 8
                        shape: "Circle"
                        color: workspaceSlot.fgColor

                        Behavior on color {
                            ColorAnimation {
                                duration: Appearance.anim.hover
                                easing.type: Easing.BezierSpline
                                easing.bezierCurve: Appearance.anim.standardCurve
                            }
                        }
                    }

                    // Dots style.
                    Rectangle {
                        visible: root.style === "dots"
                        anchors.centerIn: parent
                        width: workspaceSlot.current ? 10 : 8
                        height: width
                        radius: width / 2
                        color: workspaceSlot.fgColor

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
                    }

                    // Numbers style.
                    Text {
                        visible: root.style === "numbers"
                        anchors.fill: parent
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                        text: String(workspaceSlot.wsId)
                        color: workspaceSlot.fgColor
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
                }

                // Monochrome Material category icons for open windows, stacked
                // along the bar after the workspace indicator.
                Repeater {
                    model: workspaceSlot.iconCount

                    delegate: Item {
                        id: windowIcon

                        required property int index

                        readonly property var toplevel: workspaceSlot.windows[windowIcon.index] ?? null
                        readonly property string appId: Hypr.toplevelAppId(windowIcon.toplevel)
                        readonly property string symbol: Hypr.appCategoryIcon(windowIcon.appId)

                        x: root.vertical
                            ? (root.slot - root.windowIconSize) / 2
                            : root.slot + root.windowIconGap + windowIcon.index * root.windowIconStep
                        y: root.vertical
                            ? root.slot + root.windowIconGap + windowIcon.index * root.windowIconStep
                            : (root.slot - root.windowIconSize) / 2
                        width: root.windowIconSize
                        height: root.windowIconSize

                        MaterialIcon {
                            anchors.centerIn: parent
                            icon: windowIcon.symbol
                            size: 15
                            color: workspaceSlot.iconColor

                            Behavior on color {
                                ColorAnimation {
                                    duration: Appearance.anim.hover
                                    easing.type: Easing.BezierSpline
                                    easing.bezierCurve: Appearance.anim.standardCurve
                                }
                            }
                        }
                    }
                }

                StateLayer {
                    radius: Math.min(workspaceSlot.width, workspaceSlot.height) / 2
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
