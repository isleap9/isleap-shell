pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.components
import qs.config
import qs.services

// Generic 64 px result row for apps, actions, emoji and legacy result kinds.
Item {
    id: root

    readonly property var screenTokens: Appearance.forScreen(QsWindow.window && QsWindow.window.screen ? QsWindow.window.screen.name : "")
    property var modelData: ({})
    property bool selected: false

    signal hovered()
    signal activated()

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

        Image {
            id: appIcon
            anchors.centerIn: parent
            width: 24
            height: 24
            source: root.modelData.iconImage || ""
            sourceSize.width: 48
            sourceSize.height: 48
            fillMode: Image.PreserveAspectFit
            smooth: true
            visible: status === Image.Ready && source != ""
        }

        MaterialIcon {
            anchors.centerIn: parent
            visible: !appIcon.visible && !root.modelData.emoji
            icon: root.modelData.icon || "apps"
            size: 24
            color: root.selected ? Colors.on_secondary_container : Colors.on_surface
        }

        Text {
            anchors.centerIn: parent
            visible: !!root.modelData.emoji
            text: root.modelData.emoji || ""
            font.pixelSize: 22
        }
    }

    Item {
        x: 68
        width: root.width - 68 - (root.modelData.favourite ? 126 : 100)
        height: nameText.implicitHeight + descriptionText.implicitHeight + 2
        anchors.verticalCenter: parent.verticalCenter

        Text {
            id: nameText
            width: parent.width
            text: root.modelData.name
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
            text: root.modelData.description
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
        anchors.right: parent.right
        anchors.rightMargin: 14
        anchors.verticalCenter: parent.verticalCenter
        implicitWidth: enterRow.implicitWidth + 20
        implicitHeight: 28
        radius: 14
        color: Colors.surface_container
        opacity: root.selected ? 1 : 0

        Behavior on opacity {
            Anim {
                type: Anim.DefaultEffects
            }
        }

        Row {
            id: enterRow
            anchors.centerIn: parent
            spacing: 4

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: "Enter"
                color: Colors.on_surface_variant
                font.family: screenTokens.fonts.ui
                font.pixelSize: 11
                font.weight: Font.Medium
            }

            MaterialIcon {
                anchors.verticalCenter: parent.verticalCenter
                icon: "keyboard_return"
                size: 16
                color: Colors.on_surface_variant
            }
        }
    }

    MaterialIcon {
        visible: !!root.modelData.favourite
        anchors.right: parent.right
        anchors.rightMargin: 96
        anchors.verticalCenter: parent.verticalCenter
        icon: "favorite"
        size: 18
        color: Colors.primary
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
