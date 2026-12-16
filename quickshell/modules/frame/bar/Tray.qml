pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Services.SystemTray
import Quickshell.Widgets
import qs.components
import qs.config
import qs.services

// System tray capsule for StatusNotifierItem apps. Hidden while the tray is
// empty so it does not leave a gap in the bar.
StyledRect {
    id: root

    property var screen: null
    property bool vertical: true
    property string edge: "top"

    readonly property int cellSize: 32
    readonly property int padding: 6
    readonly property int capsuleThickness: 44
    readonly property int count: SystemTray.items ? SystemTray.items.values.length : 0
    readonly property bool hasItems: root.count > 0

    property var menuItem: null
    property rect menuAnchor: Qt.rect(0, 0, 0, 0)

    visible: root.hasItems
    implicitWidth: root.hasItems ? (root.vertical ? root.capsuleThickness : root.count * root.cellSize + root.padding * 2) : 0
    implicitHeight: root.hasItems ? (root.vertical ? root.count * root.cellSize + root.padding * 2 : root.capsuleThickness) : 0
    color: Colors.surface_container_high
    radius: root.capsuleThickness / 2

    Behavior on color {
        ColorAnimation {
            duration: Appearance.anim.standard
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Appearance.anim.standardCurve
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
        x: root.padding
        y: root.padding
        width: root.vertical ? root.cellSize : root.count * root.cellSize
        height: root.vertical ? root.count * root.cellSize : root.cellSize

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
                }

                MaterialIcon {
                    anchors.centerIn: parent
                    visible: !iconImage.visible
                    icon: "extension"
                    size: 18
                    color: Colors.on_surface_variant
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
                    onWheel: wheel => trayCell.modelData.scroll(wheel.angleDelta.y, false)
                }
            }
        }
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
