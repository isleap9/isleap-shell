pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Services.SystemTray
import Quickshell.Widgets
import qs.components
import qs.config
import qs.services

// System tray capsule for StatusNotifierItem apps. Hidden while the tray is
// empty so it does not leave a gap in the bar. Supports optional background,
// icon recolouring and a compact mode that expands on hover.
StyledRect {
    id: root

    property var screen: null
    property bool vertical: true
    property string edge: "top"
    property bool expanded: false

    readonly property bool hasBackground: Config.bar.tray.background
    readonly property bool recolour: Config.bar.tray.recolour
    readonly property bool compactMode: Config.bar.tray.compact
    readonly property int cellSize: 32
    readonly property int padding: root.hasBackground ? 6 : 0
    readonly property int capsuleThickness: 44
    readonly property int count: SystemTray.items ? SystemTray.items.values.length : 0
    readonly property bool hasItems: root.count > 0
    readonly property bool showItems: root.hasItems && (!root.compactMode || root.expanded)
    readonly property bool compactCollapsed: root.hasItems && root.compactMode && !root.expanded

    property var menuItem: null
    property rect menuAnchor: Qt.rect(0, 0, 0, 0)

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
        ColorAnimation {
            duration: Appearance.anim.standard
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Appearance.anim.standardCurve
        }
    }
    Behavior on implicitWidth {
        NumberAnimation {
            duration: Appearance.anim.standard
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Appearance.anim.standardCurve
        }
    }
    Behavior on implicitHeight {
        NumberAnimation {
            duration: Appearance.anim.standard
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Appearance.anim.standardCurve
        }
    }

    onCompactModeChanged: root.expanded = root.compactMode && trayHover.hovered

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

    function closeMenu(): void {
        root.menuItem = null;
    }

    function openMenu(cell, item): void {
        if (!item || !item.hasMenu)
            return;
        if (root.menuItem === item) {
            root.closeMenu();
            return;
        }
        const origin = cell.mapToItem(null, 0, 0);
        root.menuAnchor = Qt.rect(origin.x, origin.y, cell.width, cell.height);
        root.menuItem = item;
        Drawers.close();
    }

    function handleClick(cell, item, button): void {
        if (!item)
            return;
        if (button === Qt.MiddleButton) {
            item.secondaryActivate();
            return;
        }
        if (button === Qt.RightButton || item.onlyMenu) {
            if (item.hasMenu)
                root.openMenu(cell, item);
            else if (!item.onlyMenu)
                item.activate();
            return;
        }
        if (button === Qt.LeftButton)
            item.activate();
    }

    onCountChanged: {
        if (root.count === 0)
            root.closeMenu();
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
            NumberAnimation {
                duration: Appearance.anim.hover
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.anim.standardCurve
            }
        }

        Repeater {
            id: trayRepeater
            model: SystemTray.items

            delegate: Item {
                id: trayCell

                required property SystemTrayItem modelData
                required property int index

                x: root.vertical ? 0 : index * root.cellSize
                y: root.vertical ? index * root.cellSize : 0
                width: root.cellSize
                height: root.cellSize

                IconImage {
                    id: iconImage
                    anchors.centerIn: parent
                    implicitSize: 20
                    mipmap: true
                    source: trayCell.modelData.icon ?? ""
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
                    onClicked: mouse => root.handleClick(trayCell, trayCell.modelData, mouse.button)
                    onWheel: wheel => {
                        trayCell.modelData.scroll(wheel.angleDelta.y, false);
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
    }

    Loader {
        id: menuLoader
        active: root.menuItem !== null
        sourceComponent: TrayMenu {
            shellScreen: root.screen
            edge: root.edge
            item: root.menuItem
            anchorRect: root.menuAnchor
            onDismissed: root.closeMenu()
        }
    }
}
