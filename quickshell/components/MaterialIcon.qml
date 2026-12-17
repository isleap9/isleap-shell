import QtQuick
import qs.services

// Material Symbols Rounded icon rendered via font ligatures.
Text {
    id: root

    property string icon: ""
    property int size: 24

    text: root.icon
    color: Colors.on_surface

    Behavior on color {
        CAnim {}
    }
    font.family: "Material Symbols Rounded"
    font.pixelSize: root.size
    horizontalAlignment: Text.AlignHCenter
    verticalAlignment: Text.AlignVCenter
    wrapMode: Text.NoWrap
}
