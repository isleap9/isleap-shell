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
    property string trailingIcon: ""
    property bool selected: false

    signal clicked

    implicitWidth: 280
    implicitHeight: 36
    opacity: enabled ? 1 : 0.45

    Behavior on opacity {
        Anim {
            type: Anim.DefaultEffects
        }
    }

    DashState {
        anchors.fill: parent
        radius: 18
        disabled: !root.enabled
        color: root.selected ? Colors.primary : Colors.on_surface
        onClicked: root.clicked()
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 10
        anchors.rightMargin: 10
        spacing: 10

        MaterialIcon {
            visible: root.icon.length > 0
            icon: root.icon
            size: 20
            color: root.selected ? Colors.primary : Colors.on_surface_variant
        }

        Text {
            Layout.fillWidth: true
            text: root.text
            elide: Text.ElideRight
            color: root.selected ? Colors.primary : Colors.on_surface
            font.family: screenTokens.fonts.ui
            font.pixelSize: screenTokens.fonts.body
            font.weight: root.selected ? screenTokens.fonts.weightMedium : screenTokens.fonts.weightRegular
        }

        MaterialIcon {
            visible: root.trailingIcon.length > 0
            icon: root.trailingIcon
            size: 18
            color: root.selected ? Colors.primary : Colors.on_surface_variant
        }
    }
}
