import QtQuick
import Quickshell
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services

Item {
    id: root

    readonly property var screenTokens: Appearance.forScreen(QsWindow.window && QsWindow.window.screen ? QsWindow.window.screen.name : "")
    property string label: ""
    property bool checked: false

    signal toggled(bool checked)

    implicitWidth: 280
    implicitHeight: 40
    opacity: enabled ? 1 : 0.45

    Behavior on opacity {
        Anim {
            type: Anim.DefaultEffects
        }
    }

    RowLayout {
        anchors.fill: parent
        spacing: 12

        Text {
            Layout.fillWidth: true
            text: root.label
            elide: Text.ElideRight
            color: Colors.on_surface
            font.family: screenTokens.fonts.ui
            font.pixelSize: screenTokens.fonts.body
        }

        M3Switch {
            checked: root.checked
            enabled: root.enabled
            onToggled: checked => root.toggled(checked)
        }
    }
}
