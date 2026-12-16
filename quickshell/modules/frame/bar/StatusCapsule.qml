pragma ComponentBehavior: Bound

import QtQuick
import qs.components
import qs.config
import qs.services

// Status capsule: Wi-Fi/network, Bluetooth, volume and battery icons.
// Each cell requests the matching section in the control center.
StyledRect {
    id: root

    property bool vertical: true

    signal sectionRequested(string section)
    signal sectionHovered(string section, bool hovered)

    readonly property int cellSize: 28
    readonly property int padding: 8
    readonly property int capsuleThickness: 44

    readonly property var items: {
        const list = [
            {
                section: "network",
                icon: Network.icon,
                muted: !Network.connected,
                alert: false
            },
            {
                section: "bluetooth",
                icon: Bluetooth.icon,
                muted: !Bluetooth.enabled,
                alert: false
            },
            {
                section: "audio",
                icon: Audio.icon,
                muted: Audio.muted || Audio.volume <= 0.001,
                alert: false
            }
        ];
        if (Config.services.battery) {
            list.push({
                section: "battery",
                icon: Battery.icon,
                muted: !Battery.available,
                alert: Battery.available && Battery.percent <= 15 && !Battery.charging
            });
        }
        return list;
    }

    implicitWidth: vertical ? capsuleThickness : items.length * cellSize + padding * 2
    implicitHeight: vertical ? items.length * cellSize + padding * 2 : capsuleThickness
    color: Colors.surface_container_high
    radius: capsuleThickness / 2

    Item {
        x: root.padding
        y: root.padding
        width: root.vertical ? root.cellSize : root.items.length * root.cellSize
        height: root.vertical ? root.items.length * root.cellSize : root.cellSize

        Repeater {
            model: root.items

            delegate: Item {
                id: statusCell

                required property var modelData
                required property int index

                x: root.vertical ? 0 : index * root.cellSize
                y: root.vertical ? index * root.cellSize : 0
                width: root.cellSize
                height: root.cellSize

                MaterialIcon {
                    anchors.centerIn: parent
                    icon: statusCell.modelData.icon
                    size: 20
                    color: statusCell.modelData.alert
                        ? Colors.error
                        : statusCell.modelData.muted
                            ? Colors.on_surface_variant
                            : Colors.on_surface

                    Behavior on color {
                        ColorAnimation {
                            duration: Appearance.anim.hover
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: Appearance.anim.standardCurve
                        }
                    }
                }

                StateLayer {
                    radius: width / 2
                    hovered: cellMouse.containsMouse
                    pressed: cellMouse.pressed
                }

                MouseArea {
                    id: cellMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onContainsMouseChanged: root.sectionHovered(statusCell.modelData.section, containsMouse)
                    onClicked: root.sectionRequested(statusCell.modelData.section)
                }
            }
        }
    }
}
