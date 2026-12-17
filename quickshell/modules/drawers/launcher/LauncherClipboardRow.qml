pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.components
import qs.config
import qs.services

// Clipboard history row: click copies and closes, trailing button deletes
// the entry without closing the launcher.
Item {
    id: root

    readonly property var screenTokens: Appearance.forScreen(QsWindow.window && QsWindow.window.screen ? QsWindow.window.screen.name : "")
    property var rowData: ({})
    property bool selected: false

    signal hovered()
    signal activated()
    signal removeRequested()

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
        x: 10
        anchors.verticalCenter: parent.verticalCenter
        width: 44
        height: 44
        radius: 22
        color: root.selected ? Colors.surface_container_highest : Colors.surface_container_high

        MaterialIcon {
            anchors.centerIn: parent
            icon: "content_paste"
            size: 24
            color: root.selected ? Colors.on_secondary_container : Colors.on_surface
        }
    }

    Item {
        x: 68
        width: root.width - 68 - 60
        height: nameText.implicitHeight + descriptionText.implicitHeight + 2
        anchors.verticalCenter: parent.verticalCenter

        Text {
            id: nameText
            width: parent.width
            text: root.rowData.name || ""
            color: root.selected ? Colors.on_secondary_container : Colors.on_surface
            font.family: screenTokens.fonts.ui
            font.pixelSize: 16
            font.weight: Font.Medium
            elide: Text.ElideRight
            maximumLineCount: 1

            Behavior on color {
                CAnim {}
            }
        }

        Text {
            id: descriptionText
            y: nameText.implicitHeight + 2
            width: parent.width
            text: root.rowData.description || "Clipboard"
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

    StyledRect {
        id: deleteButton
        z: 120
        anchors.right: parent.right
        anchors.rightMargin: 14
        anchors.verticalCenter: parent.verticalCenter
        width: 36
        height: 36
        radius: 18
        color: Colors.surface_container

        MaterialIcon {
            anchors.centerIn: parent
            icon: "delete"
            size: 20
            color: Colors.on_surface_variant
        }

        DashState {
            anchors.fill: parent
            radius: 18
            color: Colors.on_surface_variant
            onClicked: root.removeRequested()
            onEntered: root.hovered()
        }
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
