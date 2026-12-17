pragma ComponentBehavior: Bound

import QtQuick
import qs.components
import qs.config
import qs.services

// Status capsule: configurable Wi-Fi/network, Bluetooth, volume, microphone,
// battery, lock keys and keyboard layout icons in Config.bar.statusIcons
// order, minus Config.bar.statusDisabled. Each cell with a section opens the
// matching popup.
StyledRect {
    id: root

    property bool vertical: true

    signal sectionRequested(string section)
    signal sectionHovered(string section, bool hovered)

    readonly property var knownIcons: [
        "lockStatus", "network", "bluetooth", "audio", "microphone", "battery", "kbLayout"
    ]
    readonly property int cellSize: 28
    readonly property int padding: 8
    readonly property int capsuleThickness: 44

    readonly property var iconOrder: {
        const configured = Config.bar.statusIcons ?? [];
        const result = [];
        for (const name of configured) {
            if (root.knownIcons.includes(name) && !result.includes(name))
                result.push(name);
        }
        for (const name of root.knownIcons) {
            if (!result.includes(name))
                result.push(name);
        }
        return result;
    }

    readonly property var items: {
        const disabled = Config.bar.statusDisabled ?? [];
        const list = [];
        for (const name of root.iconOrder) {
            if (disabled.includes(name))
                continue;
            switch (name) {
            case "lockStatus":
                if (Keyboard.capsLock)
                    list.push({ id: "lockStatus", icon: "keyboard_capslock_badge", text: "", section: "", width: 24, muted: false, alert: false });
                if (Keyboard.numLock)
                    list.push({ id: "lockStatus", icon: "looks_one", text: "", section: "", width: 24, muted: false, alert: false });
                break;
            case "kbLayout":
                if (Keyboard.layout.length > 0)
                    list.push({ id: "kbLayout", icon: "", text: Keyboard.layout, section: "", width: Math.max(28, Keyboard.layout.length * 8 + 12), muted: false, alert: false });
                break;
            case "network":
                list.push({ id: "network", icon: Network.icon, text: "", section: "network", width: 28, muted: !Network.connected, alert: false });
                break;
            case "bluetooth":
                list.push({ id: "bluetooth", icon: Bluetooth.icon, text: "", section: "bluetooth", width: 28, muted: !Bluetooth.enabled, alert: false });
                break;
            case "audio":
                list.push({ id: "audio", icon: Audio.icon, text: "", section: "audio", width: 28, muted: Audio.muted || Audio.volume <= 0.001, alert: false });
                break;
            case "microphone":
                list.push({ id: "microphone", icon: Audio.micIcon, text: "", section: "audio", width: 28, muted: !Audio.sourceAvailable || Audio.sourceMuted || Audio.sourceVolume <= 0.001, alert: false });
                break;
            case "battery":
                if (Config.services.battery) {
                    list.push({
                        id: "battery",
                        icon: Battery.icon,
                        text: "",
                        section: "battery",
                        width: 28,
                        muted: !Battery.available,
                        alert: Battery.available && Battery.percent <= 15 && !Battery.charging
                    });
                }
                break;
            }
        }
        return list;
    }

    implicitWidth: root.vertical ? root.capsuleThickness : iconGrid.implicitWidth + root.padding * 2
    implicitHeight: root.vertical ? iconGrid.implicitHeight + root.padding * 2 : root.capsuleThickness
    color: Colors.surface_container_high
    radius: root.capsuleThickness / 2

    Grid {
        id: iconGrid
        x: root.padding
        y: root.padding
        columns: root.vertical ? 1 : Math.max(1, iconRepeater.count)
        rows: root.vertical ? Math.max(1, iconRepeater.count) : 1
        spacing: 0

        Repeater {
            id: iconRepeater
            model: root.items

            delegate: Item {
                id: statusCell

                required property var modelData
                required property int index

                readonly property bool interactive: statusCell.modelData.section.length > 0

                width: root.vertical ? root.cellSize : (statusCell.modelData.width ?? root.cellSize)
                height: root.cellSize

                MaterialIcon {
                    anchors.centerIn: parent
                    visible: statusCell.modelData.text.length === 0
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

                Text {
                    anchors.centerIn: parent
                    visible: statusCell.modelData.text.length > 0
                    text: statusCell.modelData.text
                    color: Colors.on_surface
                    font.family: Appearance.fonts.mono
                    font.pixelSize: 11
                    font.weight: Appearance.fonts.weightMedium
                }

                StateLayer {
                    radius: width / 2
                    visible: statusCell.interactive
                    hovered: statusCell.interactive && cellMouse.containsMouse
                    pressed: statusCell.interactive && cellMouse.pressed
                }

                MouseArea {
                    id: cellMouse
                    anchors.fill: parent
                    enabled: statusCell.interactive
                    hoverEnabled: true
                    cursorShape: statusCell.interactive ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onContainsMouseChanged: {
                        if (statusCell.interactive)
                            root.sectionHovered(statusCell.modelData.section, containsMouse);
                    }
                    onClicked: {
                        if (statusCell.interactive)
                            root.sectionRequested(statusCell.modelData.section);
                    }
                }
            }
        }
    }
}
