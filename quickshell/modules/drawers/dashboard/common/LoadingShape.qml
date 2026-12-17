import QtQuick
import qs.config
import qs.services
import qs.components

// Morphing/rotating Material shape loader used for the lyrics loading state.
Item {
    id: root

    property bool containsIcon: false
    property bool animated: true
    property real implicitSize: 38
    property color color: Colors.primary

    readonly property var iconShapes: ["SoftBurst", "Cookie9Sided", "Pill", "Sunny", "Cookie4Sided", "Oval"]
    readonly property var plainShapes: ["SoftBurst", "Cookie9Sided", "Pentagon", "Pill", "Sunny", "Cookie4Sided", "Oval"]

    property int shapeIndex: 0
    property real spin: 0

    implicitWidth: implicitSize
    implicitHeight: implicitSize

    NumberAnimation on spin {
        running: root.animated
        from: 0
        to: 360
        duration: 4666
        loops: Animation.Infinite
        easing.type: Easing.Linear
    }

    Timer {
        interval: 650
        repeat: true
        running: root.animated
        onTriggered: root.shapeIndex = (root.shapeIndex + 1) % (root.containsIcon ? root.iconShapes.length : root.plainShapes.length)
    }

    M3Shape {
        id: shape

        anchors.centerIn: parent
        implicitSize: root.implicitSize
        shape: root.containsIcon
            ? root.iconShapes[root.shapeIndex % root.iconShapes.length]
            : root.plainShapes[root.shapeIndex % root.plainShapes.length]
        color: root.color
        rotation: root.spin
        scale: root.animated ? 0.94 + 0.06 * Math.cos(root.spin * Math.PI / 180 * 2) : 1
        Behavior on shape {
            enabled: false
        }
    }
}
