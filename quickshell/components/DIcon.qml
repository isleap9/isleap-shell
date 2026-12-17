import QtQuick
import qs.services

// Material Symbols Rounded icon using the same point sizes and variable-font
// axes (FILL, GRAD, wght, opsz) as the reference dashboard.
Text {
    id: root

    property string icon: ""
    property real size: 18
    property real fill: 0
    property real grade: -25
    property real weight: 400

    text: root.icon
    color: Colors.on_surface

    Behavior on color {
        CAnim {}
    }
    textFormat: Text.PlainText
    renderType: Text.NativeRendering
    horizontalAlignment: Text.AlignHCenter
    verticalAlignment: Text.AlignVCenter
    wrapMode: Text.NoWrap
    font.family: "Material Symbols Rounded"
    font.pointSize: root.size
    font.variableAxes: ({
        "FILL": root.fill,
        "GRAD": root.grade,
        "wght": root.weight,
        "opsz": root.size
    })
}
