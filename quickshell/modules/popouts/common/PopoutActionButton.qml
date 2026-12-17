import QtQuick
import Quickshell
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services

Item {
    id: root

    readonly property var screenTokens: Appearance.forScreen(QsWindow.window && QsWindow.window.screen ? QsWindow.window.screen.name : "")
    property string text: ""
    property string icon: ""

    signal clicked

    implicitWidth: content.implicitWidth + 32
    implicitHeight: 40
    opacity: enabled ? 1 : 0.45

    Behavior on opacity {
        Anim {
            type: Anim.DefaultEffects
        }
    }

    StyledRect {
        anchors.fill: parent
        radius: 20
        color: Colors.primary_container
    }

    RowLayout {
        id: content
        anchors.centerIn: parent
        spacing: 8

        MaterialIcon {
            visible: root.icon.length > 0
            icon: root.icon
            size: 18
            color: Colors.on_primary_container
        }

        Text {
            text: root.text
            color: Colors.on_primary_container
            font.family: screenTokens.fonts.ui
            font.pixelSize: screenTokens.fonts.secondary
            font.weight: screenTokens.fonts.weightMedium
        }
    }

    StateLayer {
        anchors.fill: parent
        radius: 20
        tint: Colors.on_primary_container
        hovered: mouse.containsMouse
        pressed: mouse.pressed
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        enabled: root.enabled
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
