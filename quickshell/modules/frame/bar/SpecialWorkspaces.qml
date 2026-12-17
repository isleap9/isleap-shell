pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.config
import qs.services
import "../../../services/WorkspaceFormat.js" as WorkspaceFormat
import "../../../services/IconRules.js" as IconRules
import "workspaces"

// Special-workspace view shown over the normal workspace list while a special
// workspace is active on this bar's monitor.
Item {
    id: root

    readonly property string windowScreenName: {
        const w = QsWindow.window;
        return w && w.screen && w.screen.name ? String(w.screen.name) : "";
    }
    readonly property var screenCfg: Config.forScreen(windowScreenName)
    property var monitor: null
    property bool vertical: true
    property int slot: 32
    property int padding: 6
    property int spacing: 4
    property int windowIconSize: 22
    property int windowIconStep: 22
    property int windowIconGap: 2
    property var focusedShapes: []

    readonly property var addresses: WorkspaceFormat.specialWorkspaces(
        Hypr.workspaces?.values ?? [], root.monitor, screenCfg.bar.workspaces.perMonitor)
    readonly property string activeAddress: Hypr.specialWorkspaceFor(root.monitor)?.address ?? ""
    readonly property string displayType: WorkspaceFormat.resolveDisplayType(
        screenCfg.bar.workspaces.specialDisplayType, "shapes")
    readonly property var ignoredTags: screenCfg.bar.workspaces.ignoredTags ?? []
    readonly property int maxWindowIcons: Math.max(0, screenCfg.bar.workspaces.maxWindowIcons)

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
            label: "",
            occupiedLabel: "",
            activeLabel: "",
            capitalisation: screenCfg.bar.workspaces.capitalisation ?? "preserve"
        });
    }

    function iconFor(address): string {
        const ws = root.workspaceFor(address);
        return IconRules.matchIconRuleList(Hypr.trimWsName(ws?.name ?? address),
            screenCfg.bar.workspaces.specialWorkspaceIcons ?? []);
    }

    MouseArea {
        anchors.fill: parent
        onClicked: Hypr.toggleSpecial("special")
    }

    Grid {
        id: grid

        x: root.padding
        y: root.padding
        columns: root.vertical ? 1 : Math.max(1, root.addresses.length)
        rows: root.vertical ? Math.max(1, root.addresses.length) : 1
        flow: Grid.LeftToRight
        spacing: root.spacing

        Repeater {
            model: root.addresses

            delegate: WorkspaceCell {
                id: specialCell

                required property var modelData

                readonly property var cellWindows: root.windowsFor(specialCell.address)

                address: String(modelData)
                current: specialCell.address === root.activeAddress
                windows: specialCell.cellWindows
                occupied: specialCell.cellWindows.length > 0
                iconCount: screenCfg.bar.workspaces.showWindowsOnSpecialWorkspaces
                    && screenCfg.bar.workspaces.showWindows
                    ? Math.min(specialCell.cellWindows.length, root.maxWindowIcons)
                    : 0
                activePill: screenCfg.bar.workspaces.activeIndicator && specialCell.current
                vertical: root.vertical
                displayType: root.displayType
                labelText: root.labelFor(specialCell.address)
                iconName: root.iconFor(specialCell.address)
                occupiedBg: screenCfg.bar.workspaces.occupiedBg
                maxWindowIcons: root.maxWindowIcons
                onOtherMonitor: false
                slot: root.slot
                windowIconSize: root.windowIconSize
                windowIconStep: root.windowIconStep
                windowIconGap: root.windowIconGap
                focusedShapes: root.focusedShapes
                showGapBefore: false

                onClicked: {
                    const match = Hypr.workspaceByAddress(specialCell.address);
                    Hypr.toggleSpecial(match ? match.name : specialCell.address);
                }
            }
        }
    }
}
