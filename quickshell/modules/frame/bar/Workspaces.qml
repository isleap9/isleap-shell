pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.components
import qs.config
import qs.services
import "../../../services/WorkspaceFormat.js" as WorkspaceFormat
import "../../../services/IconRules.js" as IconRules
import "workspaces"
// Workspace capsule in Caelestia style: shapes, dots, text or icon rule
// indicators with monochrome category icons for open windows, labels,
// special-workspace view and fluid active-trail motion.
StyledRect {
    id: root
    readonly property string windowScreenName: {
        const w = QsWindow.window;
        return w && w.screen && w.screen.name ? String(w.screen.name) : "";
    }
    readonly property var screenCfg: Config.forScreen(windowScreenName)
    property var screen: null
    property bool vertical: true
    readonly property int count: Math.max(1, screenCfg.bar.workspaceCount)
    readonly property bool activeIndicator: screenCfg.bar.workspaces.activeIndicator
    readonly property bool activeTrail: screenCfg.bar.workspaces.activeTrail
    readonly property bool occupiedBg: screenCfg.bar.workspaces.occupiedBg
    readonly property bool showUnoccupied: screenCfg.bar.workspaces.showUnoccupied
    readonly property bool perMonitor: screenCfg.bar.workspaces.perMonitor
    readonly property int maxWindowIcons: Math.max(0, screenCfg.bar.workspaces.maxWindowIcons)
    readonly property bool showWindows: screenCfg.bar.workspaces.showWindows && root.maxWindowIcons > 0
    readonly property var ignoredTags: screenCfg.bar.workspaces.ignoredTags ?? []
    readonly property string displayType: WorkspaceFormat.resolveDisplayType(
        screenCfg.bar.workspaces.displayType, screenCfg.bar.workspaceStyle)
    readonly property var monitor: Hypr.monitorFor(root.screen)
    readonly property var activeWorkspace: root.monitor?.activeWorkspace ?? null
    readonly property string activeAddress: root.activeWorkspace?.address ?? Hypr.focusedWorkspace?.address ?? ""
    readonly property bool onSpecial: !!Hypr.specialWorkspaceFor(root.monitor)
    readonly property var workspaceAddresses: {
        const toplevelCount = Hyprland.toplevels?.values?.length ?? 0;
        const workspaceCount = Hypr.workspaces?.values?.length ?? 0;
        if (root.showUnoccupied) {
            const offset = Math.floor((Math.max(1, Number(root.activeAddress) || 0) - 1) / root.count) * root.count;
            const list = [];
            for (let i = 0; i < root.count; i++)
                list.push(String(offset + i + 1));
            return list;
        }
        const all = Hypr.workspaces?.values ?? [];
        const list = all.filter(w => w && Number.isInteger(Number(w.address))
            && (!root.perMonitor || w.monitor === root.monitor)
            && (w.address === root.activeAddress || Hypr.toplevelsForWs(w.address, root.ignoredTags).length > 0));
        const current = list.findIndex(w => w.address === root.activeAddress);
        if (current < 0)
            return [];
        const minEnd = Math.min(root.count, list.length);
        const end = Math.max(minEnd, Math.min(list.length, current + 1));
        const start = Math.max(0, end - root.count);
        return list.slice(start, end).map(w => w.address);
    }
    readonly property int activeIndex: root.workspaceAddresses.indexOf(root.activeAddress)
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
    function workspaceFor(address): var {
        return Hypr.workspaceByAddress(address);
    }
    function windowsFor(address): var {
        return Hypr.toplevelsForWs(address, root.ignoredTags);
    }
    function labelFor(address): string {
        const ws = root.workspaceFor(address);
        return WorkspaceFormat.workspaceLabel({
            address: address,
            name: ws?.name ?? address,
            focused: address === root.activeAddress,
            occupied: root.windowsFor(address).length > 0,
            label: screenCfg.bar.workspaces.label ?? "",
            occupiedLabel: screenCfg.bar.workspaces.occupiedLabel ?? "",
            activeLabel: screenCfg.bar.workspaces.activeLabel ?? "",
            capitalisation: screenCfg.bar.workspaces.capitalisation ?? "preserve"
        });
    }
    function iconFor(address): string {
        const ws = root.workspaceFor(address);
        return IconRules.matchIconRuleList(Hypr.trimWsName(ws?.name ?? address),
            screenCfg.bar.workspaces.workspaceIcons ?? []);
    }
    function isOnOtherMonitor(address): bool {
        if (root.perMonitor)
            return false;
        const ws = root.workspaceFor(address);
        return !!(ws && root.monitor && ws.monitor !== root.monitor);
    }
    function gapBefore(index: int): bool {
        if (index <= 0)
            return false;
        const cur = root.workspaceAddresses[index];
        const prev = root.workspaceAddresses[index - 1];
        return Number.isInteger(Number(cur)) && Number.isInteger(Number(prev))
            && Number(cur) !== Number(prev) + 1;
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
        const point = item.mapToItem(normalContent, 0, 0);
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
    onWorkspaceAddressesChanged: Qt.callLater(syncActiveGeometry)
    onWidthChanged: Qt.callLater(syncActiveGeometry)
    onHeightChanged: Qt.callLater(syncActiveGeometry)
    onVerticalChanged: {
        root.highlightVertical = root.vertical;
        Qt.callLater(syncActiveGeometry);
    }
    Component.onCompleted: Qt.callLater(syncActiveGeometry)
    Anim {
        id: startAnim
        target: root
        property: "highlightStart"
        type: Anim.DefaultSpatial
        onFinished: Qt.callLater(root.syncActiveGeometry)
    }
    Anim {
        id: endAnim
        target: root
        property: "highlightEnd"
        type: Anim.DefaultSpatial
        onFinished: Qt.callLater(root.syncActiveGeometry)
    }
    implicitWidth: root.vertical ? root.capsuleThickness : slotGrid.implicitWidth + root.padding * 2
    implicitHeight: root.vertical ? slotGrid.implicitHeight + root.padding * 2 : root.capsuleThickness
    color: Colors.surface_container
    radius: root.capsuleThickness / 2
    clip: true
    Item {
        id: normalContent
        anchors.fill: parent
        opacity: root.onSpecial ? 0.5 : 1
        scale: root.onSpecial ? 0.8 : 1
        Behavior on opacity {
            Anim {
                type: Anim.DefaultEffects
            }
        }
        Behavior on scale {
            Anim {}
        }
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
                model: root.workspaceAddresses
                delegate: WorkspaceCell {
                    id: workspaceCell
                    required property int index
                    required property var modelData
                    address: String(modelData)
                    current: workspaceCell.address === root.activeAddress
                    windows: root.windowsFor(workspaceCell.address)
                    occupied: workspaceCell.windows.length > 0
                    iconCount: root.showWindows ? Math.min(workspaceCell.windows.length, root.maxWindowIcons) : 0
                    activePill: root.activeIndicator && workspaceCell.current
                    vertical: root.vertical
                    displayType: root.displayType
                    labelText: root.labelFor(workspaceCell.address)
                    iconName: root.iconFor(workspaceCell.address)
                    occupiedBg: root.occupiedBg
                    maxWindowIcons: root.maxWindowIcons
                    onOtherMonitor: root.isOnOtherMonitor(workspaceCell.address)
                    slot: root.slot
                    windowIconSize: root.windowIconSize
                    windowIconStep: root.windowIconStep
                    windowIconGap: root.windowIconGap
                    focusedShapes: root.focusedShapes
                    showGapBefore: root.gapBefore(workspaceCell.index)
                    gapSpacing: root.spacing
                    onXChanged: if (current) Qt.callLater(root.syncActiveGeometry)
                    onYChanged: if (current) Qt.callLater(root.syncActiveGeometry)
                    onWidthChanged: if (current) Qt.callLater(root.syncActiveGeometry)
                    onHeightChanged: if (current) Qt.callLater(root.syncActiveGeometry)
                    onClicked: {
                        if (workspaceCell.address !== root.activeAddress)
                            Hypr.focusWorkspace(workspaceCell.address);
                        else
                            Hypr.toggleSpecial("special");
                    }
                }
            }
        }
    }
    SpecialWorkspaces {
        anchors.fill: parent
        visible: root.onSpecial
        opacity: root.onSpecial ? 1 : 0
        scale: root.onSpecial ? 1 : 0.5
        monitor: root.monitor
        vertical: root.vertical
        slot: root.slot
        padding: root.padding
        spacing: root.spacing
        windowIconSize: root.windowIconSize
        windowIconStep: root.windowIconStep
        windowIconGap: root.windowIconGap
        focusedShapes: root.focusedShapes
        Behavior on opacity {
            Anim {
                type: Anim.DefaultEffects
            }
        }
        Behavior on scale {
            Anim {}
        }
    }
    WheelHandler {
        enabled: screenCfg.bar.scrollActions.workspaces
        onWheel: event => {
            if (event.angleDelta.y === 0)
                return;
            Hypr.cycleWorkspace(event.angleDelta.y < 0 ? 1 : -1, root.count, root.screen);
            event.accepted = true;
        }
    }
}
