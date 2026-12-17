pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Services.SystemTray
import Quickshell.Widgets
import qs.components
import qs.config
import qs.services
import "../../../services/PopoutHelpers.js" as Helpers

// System tray capsule for StatusNotifierItem apps. Hidden while the tray is
// empty so it does not leave a gap in the bar. Supports optional background,
// icon recolouring, icon substitutions/hidden icons and a compact mode that
// expands on hover. Hover/right-click open the tray-menu popout.
StyledRect {
    id: root

    property var screen: null
    property Item anchorRoot: null
    property bool vertical: true
    property string edge: "top"
    property bool expanded: false

    signal trayPopoutHovered(var item, real x, real y, bool entered)
    signal trayPopoutRequested(var item, real x, real y)

    readonly property bool hasBackground: Config.bar.tray.background
    readonly property bool recolour: Config.bar.tray.recolour
    readonly property bool compactMode: Config.bar.tray.compact
    readonly property int cellSize: 32
    readonly property int padding: root.hasBackground ? 6 : 0
    readonly property int capsuleThickness: 44

    readonly property var entries: {
        const raw = SystemTray.items ? SystemTray.items.values : [];
        const mapped = [];
        for (const item of raw) {
            if (!item)
                continue;
            mapped.push({
                item: item,
                id: item.id,
                passive: item.status === Status.Passive,
                hasMenu: !!item.hasMenu
            });
        }
        return Helpers.filterTrayEntries(mapped, Config.bar.tray.hiddenIcons ?? []);
    }
    readonly property int count: root.entries.length
    readonly property bool hasItems: root.count > 0
    readonly property bool showItems: root.hasItems && (!root.compactMode || root.expanded)
    readonly property bool compactCollapsed: root.hasItems && root.compactMode && !root.expanded

    function resolveIcon(id, icon): string {
        const desc = Helpers.resolveTrayIcon(id, icon ?? "", Config.bar.tray.iconSubs ?? []);
        if (desc.source === "image")
            return Qt.resolvedUrl(desc.value);
        if (desc.source === "icon") {
            const themed = Quickshell.iconPath(desc.value, true);
            return themed ? themed : "";
        }
        if (desc.source === "themed") {
            const themed = Quickshell.iconPath(desc.themed, true);
            return themed ? themed : Qt.resolvedUrl("file://" + desc.fallback);
        }
        return "";
    }

    visible: root.hasItems
    implicitWidth: !root.hasItems
        ? 0
        : (root.vertical ? root.capsuleThickness : (root.compactCollapsed ? root.capsuleThickness : root.count * root.cellSize + root.padding * 2))
    implicitHeight: !root.hasItems
        ? 0
        : (root.vertical ? (root.compactCollapsed ? root.capsuleThickness : root.count * root.cellSize + root.padding * 2) : root.capsuleThickness)
    color: root.hasBackground ? Colors.surface_container_high : "transparent"
    radius: root.capsuleThickness / 2
    clip: root.compactMode

    Behavior on color {
        CAnim {}
    }
    Behavior on implicitWidth {
        Anim {
            type: Anim.DefaultSpatial
        }
    }
    Behavior on implicitHeight {
        Anim {
            type: Anim.DefaultSpatial
        }
    }

    onCompactModeChanged: root.expanded = root.compactMode && trayHover.hovered
    onHasItemsChanged: {
        if (!root.hasItems && Popouts.currentName === "traymenu")
            Popouts.close();
    }

    HoverHandler {
        id: trayHover
        onHoveredChanged: {
            if (!root.compactMode) {
                root.expanded = false;
                return;
            }
            root.expanded = hovered;
        }
    }

    Item {
        id: trayItems
        visible: root.showItems
        opacity: root.showItems ? 1 : 0
        x: root.padding
        y: root.padding
        width: root.vertical ? root.cellSize : root.count * root.cellSize
        height: root.vertical ? root.count * root.cellSize : root.cellSize

        Behavior on opacity {
            Anim {
                type: Anim.DefaultEffects
            }
        }

        Repeater {
            id: trayRepeater
            model: root.entries

            delegate: Item {
                id: trayCell

                required property var modelData
                required property int index

                readonly property var trayItem: modelData ? modelData.item : null
                readonly property string iconSource: trayCell.trayItem
                    ? root.resolveIcon(trayCell.modelData.id, trayCell.trayItem.icon)
                    : ""

                x: root.vertical ? 0 : index * root.cellSize
                y: root.vertical ? index * root.cellSize : 0
                width: root.cellSize
                height: root.cellSize

                IconImage {
                    id: iconImage
                    anchors.centerIn: parent
                    implicitSize: 20
                    mipmap: true
                    source: trayCell.iconSource
                    visible: status === Image.Ready && source !== ""
                    layer.enabled: root.recolour && visible
                    layer.effect: MultiEffect {
                        colorization: 1.0
                        colorizationColor: Colors.primary
                    }
                }

                MaterialIcon {
                    anchors.centerIn: parent
                    visible: !iconImage.visible
                    icon: "extension"
                    size: 18
                    color: root.recolour ? Colors.primary : Colors.on_surface_variant
                }

                StateLayer {
                    radius: root.cellSize / 2
                    hovered: trayMouse.containsMouse
                    pressed: trayMouse.pressed
                }

                MouseArea {
                    id: trayMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                    cursorShape: Qt.PointingHandCursor

                    onContainsMouseChanged: {
                        const item = trayCell.trayItem;
                        if (!item || !item.hasMenu || !Config.bar.popouts.tray)
                            return;
                        const p = trayCell.mapToItem(root.anchorRoot || root, trayCell.width / 2, trayCell.height / 2);
                        root.trayPopoutHovered(item, p.x, p.y, containsMouse);
                    }

                    onClicked: mouse => {
                        const item = trayCell.trayItem;
                        if (!item)
                            return;
                        const p = trayCell.mapToItem(root.anchorRoot || root, trayCell.width / 2, trayCell.height / 2);
                        const popoutEnabled = !!Config.bar.popouts.tray;
                        if (mouse.button === Qt.MiddleButton) {
                            item.secondaryActivate();
                            return;
                        }
                        if (mouse.button === Qt.RightButton) {
                            if (item.hasMenu && popoutEnabled)
                                root.trayPopoutRequested(item, p.x, p.y);
                            else
                                item.secondaryActivate();
                            return;
                        }
                        if (mouse.button === Qt.LeftButton) {
                            if (item.onlyMenu && item.hasMenu) {
                                if (popoutEnabled)
                                    root.trayPopoutRequested(item, p.x, p.y);
                                else
                                    item.activate();
                            } else {
                                item.activate();
                            }
                        }
                    }

                    onWheel: wheel => {
                        if (trayCell.trayItem)
                            trayCell.trayItem.scroll(wheel.angleDelta.y, false);
                        wheel.accepted = true;
                    }
                }
            }
        }
    }

    MaterialIcon {
        visible: root.compactCollapsed
        anchors.centerIn: parent
        icon: "expand_more"
        size: 20
        rotation: root.vertical ? 0 : -90
        color: Colors.on_surface_variant

        Behavior on rotation {
            Anim {}
        }
    }
}
