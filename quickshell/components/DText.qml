import QtQuick
import Quickshell
import qs.config
import qs.services

// Dashboard text with the reference point sizes/weights and a short fade
// when `animate` is enabled and the text changes.
Text {
    id: root


    readonly property var screenTokens: Appearance.forScreen(QsWindow.window && QsWindow.window.screen ? QsWindow.window.screen.name : "")
    property real size: 12
    property int weight: Font.Normal
    property bool italic: false
    property bool animate: false

    color: Colors.on_surface
    textFormat: Text.PlainText
    renderType: Text.NativeRendering
    font.family: screenTokens.fonts.ui
    font.pointSize: root.size
    font.weight: root.weight
    font.italic: root.italic

    Behavior on color {
        CAnim {}
    }

    Behavior on text {
        enabled: root.animate
        SequentialAnimation {
            Anim {
                target: root
                property: "opacity"
                to: 0
                type: Anim.FastEffects
            }
            PropertyAction {}
            Anim {
                target: root
                property: "opacity"
                to: 1
                type: Anim.DefaultEffects
            }
        }
    }
}
