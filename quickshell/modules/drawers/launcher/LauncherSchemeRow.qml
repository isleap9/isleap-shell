pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.components
import qs.config
import qs.services

// Row for scheme and Material 3 variant results. Schemes get a two-tone
// circular swatch (surface + primary); variants show their Material icon.
// A trailing check marks the active scheme/variant.
Item {
    id: root

    readonly property var screenTokens: Appearance.forScreen(QsWindow.window && QsWindow.window.screen ? QsWindow.window.screen.name : "")
    property var rowData: ({})
    property bool selected: false
    property bool check: false

    signal hovered()
    signal activated()

    readonly property bool isVariant: rowData.kind === "variant"

    function colour(value, fallback: string): string {
        const s = String(value === undefined || value === null ? "" : value);
        if (s === "")
            return fallback;
        return s.startsWith("#") ? s : "#" + s;
    }

    StyledRect {
        anchors.fill: parent
        radius: screenTokens.radii.card
        color: Colors.secondary_container
        opacity: root.selected ? 1 : 0

        Behavior on opacity {
            Anim {
                type: Anim.DefaultEffects
            }
        }
    }

    StyledRect {
        id: swatch
        visible: !root.isVariant
        x: 10
        anchors.verticalCenter: parent.verticalCenter
        width: 44
        height: 44
        radius: 22
        color: root.colour(root.rowData.colours?.surface, "#000000")
        border.width: 1
        border.color: Qt.alpha(root.colour(root.rowData.colours?.outline, "#777777"), 0.5)
        clip: true

        Item {
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            anchors.right: parent.right
            width: parent.width / 2
            clip: true

            StyledRect {
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                anchors.right: parent.right
                width: swatch.width
                radius: 22
                color: root.colour(root.rowData.colours?.primary, "#888888")
            }
        }
    }

    StyledRect {
        visible: root.isVariant
        x: 10
        anchors.verticalCenter: parent.verticalCenter
        width: 44
        height: 44
        radius: 22
        color: root.selected ? Colors.surface_container_highest : Colors.surface_container_high

        MaterialIcon {
            anchors.centerIn: parent
            icon: root.rowData.icon || "palette"
            size: 24
            color: root.selected ? Colors.on_secondary_container : Colors.on_surface
        }
    }

    Item {
        x: 68
        width: root.width - 68 - (root.check ? 56 : 20)
        height: nameText.implicitHeight + descriptionText.implicitHeight + 2
        anchors.verticalCenter: parent.verticalCenter

        Text {
            id: nameText
            width: parent.width
            text: root.rowData.name
            color: root.selected ? Colors.on_secondary_container : Colors.on_surface
            font.family: screenTokens.fonts.ui
            font.pixelSize: 16
            font.weight: Font.Medium
            elide: Text.ElideRight

            Behavior on color {
                CAnim {}
            }
        }

        Text {
            id: descriptionText
            y: nameText.implicitHeight + 2
            width: parent.width
            text: root.rowData.description
            color: root.selected ? Colors.on_secondary_container : Colors.on_surface_variant
            opacity: root.selected ? 0.8 : 1
            font.family: screenTokens.fonts.ui
            font.pixelSize: 13
            elide: Text.ElideRight

            Behavior on color {
                CAnim {}
            }
        }
    }

    MaterialIcon {
        visible: root.check
        anchors.right: parent.right
        anchors.rightMargin: 20
        anchors.verticalCenter: parent.verticalCenter
        icon: "check"
        size: 24
        color: root.selected ? Colors.on_secondary_container : Colors.on_surface_variant
    }

    StateLayer {
        radius: screenTokens.radii.card
        hovered: rowMouse.containsMouse
        pressed: rowMouse.pressed
    }

    MouseArea {
        id: rowMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onEntered: root.hovered()
        onClicked: root.activated()
    }
}
