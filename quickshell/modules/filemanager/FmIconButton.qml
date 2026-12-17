import QtQuick
import Quickshell
import qs.components
import qs.config
import qs.services

// Compact toolbar icon button with an active state and a delayed tooltip
// drawn in the window overlay so it is never clipped by the toolbar.
Item {
    id: root
    readonly property var screenTokens: Appearance.forScreen(QsWindow.window && QsWindow.window.screen ? QsWindow.window.screen.name : "")

    property string icon: ""
    property string tooltip: ""
    property int diameter: 36
    property int iconSize: 20
    property bool active: false

    signal clicked

    implicitWidth: diameter
    implicitHeight: diameter
    opacity: enabled ? 1 : 0.35

    StyledRect {
        id: background
        anchors.fill: parent
        radius: mouse.containsMouse ? 12 : root.diameter / 2
        color: root.active
            ? Colors.secondary_container
            : mouse.containsMouse
                ? Colors.surface_container_highest
                : "transparent"
        scale: mouse.pressed ? 0.95 : 1.0

        Behavior on color {
            CAnim {}
        }
        Behavior on radius {
            Anim {
                type: Anim.DefaultEffects
            }
        }
        Behavior on scale {
            Anim {
                type: Anim.FastSpatial
            }
        }
    }

    MaterialIcon {
        anchors.centerIn: parent
        icon: root.icon
        size: root.iconSize
        color: root.active
            ? Colors.on_secondary_container
            : mouse.containsMouse ? Colors.on_surface : Colors.on_surface_variant

        Behavior on color {
            CAnim {}
        }
    }

    StateLayer {
        radius: background.radius
        hovered: mouse.containsMouse
        pressed: mouse.pressed
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        enabled: root.enabled
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
        onEntered: {
            if (root.tooltip.length > 0)
                tipTimer.restart();
        }
        onExited: {
            tipTimer.stop();
            tip.visible = false;
        }
        onPressed: tip.visible = false
    }

    Timer {
        id: tipTimer
        interval: 420
        repeat: false
        onTriggered: {
            if (!mouse.containsMouse)
                return;
            const parentItem = tip.parent;
            if (!parentItem)
                return;
            const point = root.mapToItem(parentItem, 0, 0);
            tip.x = Math.max(8, Math.min(point.x + root.width / 2 - tip.width / 2, parentItem.width - tip.width - 8));
            const below = point.y + root.height + 6;
            tip.y = below + tip.height > parentItem.height - 4 ? point.y - tip.height - 6 : below;
            tip.visible = true;
        }
    }

    Component.onDestruction: tip.destroy()

    StyledRect {
        id: tip

        parent: root.Window.contentItem
        visible: false
        z: 3000
        width: tipLabel.implicitWidth + 20
        height: 30
        radius: 8
        color: Colors.inverse_surface

        Text {
            id: tipLabel
            anchors.centerIn: parent
            text: root.tooltip
            color: Colors.inverse_on_surface
            font.family: screenTokens.fonts.ui
            font.pixelSize: 11
            font.weight: screenTokens.fonts.weightMedium
        }
    }
}
