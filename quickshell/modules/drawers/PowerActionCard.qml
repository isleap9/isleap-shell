import QtQuick
import Quickshell
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services

// One action card inside the power/session drawer.
Item {
    id: root

    readonly property var screenTokens: Appearance.forScreen(QsWindow.window && QsWindow.window.screen ? QsWindow.window.screen.name : "")
    property var action: ({})
    property int actionIndex: 0
    property bool focused: false
    property bool confirming: false

    signal activated(int index)
    signal hovered(int index)

    Layout.fillWidth: true
    Layout.fillHeight: true
    implicitWidth: 100
    implicitHeight: 96

    readonly property color foreground: root.confirming
        ? Colors.on_error_container
        : (root.focused ? Colors.on_secondary_container : Colors.on_surface)

    StyledRect {
        id: background

        anchors.fill: parent
        radius: 24
        color: root.confirming
            ? Colors.error_container
            : mouse.containsMouse
                ? Colors.surface_container_high
                : root.focused
                    ? Colors.secondary_container
                    : Colors.surface_container
        scale: mouse.pressed ? 0.95 : 1.0

        Behavior on color {
            CAnim {}
        }
        Behavior on scale {
            Anim {
                type: Anim.FastSpatial
            }
        }
    }

    Column {
        anchors.centerIn: parent
        spacing: 6

        MaterialIcon {
            anchors.horizontalCenter: parent.horizontalCenter
            icon: root.confirming ? "check" : (root.action.icon || "help_outline")
            size: 28
            color: root.foreground

            Behavior on color {
                CAnim {}
            }
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.confirming ? "Confirm" : (root.action.label || "")
            color: root.foreground
            font.family: screenTokens.fonts.ui
            font.pixelSize: screenTokens.fonts.secondary
            font.weight: Font.Medium

            Behavior on color {
                CAnim {}
            }
        }
    }

    StateLayer {
        visible: !root.confirming
        radius: background.radius
        hovered: mouse.containsMouse
        pressed: mouse.pressed
    }

    MouseArea {
        id: mouse

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onEntered: root.hovered(root.actionIndex)
        onClicked: root.activated(root.actionIndex)
    }
}
