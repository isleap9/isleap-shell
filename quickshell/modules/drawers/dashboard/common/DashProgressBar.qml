import QtQuick
import qs.config
import qs.services
import qs.components

// Thin Material progress bar matching the reference: foreground fill from the
// left, 4px gap, secondaryContainer remaining track and a small end dot.
Item {
    id: root

    property real value: 0
    property color fgColour: Colors.primary
    property color bgColour: Colors.secondary_container
    property real displayedValue: 0

    readonly property real clampedValue: Math.max(0, Math.min(1, isNaN(root.value) ? 0 : root.value))
    readonly property real filledWidth: root.width * root.displayedValue

    implicitWidth: 200
    implicitHeight: 8

    Behavior on fgColour {
        CAnim {}
    }
    Behavior on bgColour {
        CAnim {}
    }

    onClampedValueChanged: root.displayedValue = root.clampedValue
    Component.onCompleted: root.displayedValue = root.clampedValue

    Behavior on displayedValue {
        Anim {
            type: Anim.DefaultSpatial
        }
    }

    Rectangle {
        visible: root.filledWidth > 0.5
        x: 0
        anchors.verticalCenter: parent.verticalCenter
        width: root.filledWidth
        height: root.height
        radius: height / 2
        color: root.fgColour
        antialiasing: true

        Behavior on color {
            CAnim {}
        }
    }

    Rectangle {
        visible: width > 0.5
        x: root.filledWidth + 4
        anchors.verticalCenter: parent.verticalCenter
        width: Math.max(0, root.width - root.filledWidth - 4)
        height: root.height
        radius: height / 2
        color: root.bgColour
        antialiasing: true

        Behavior on color {
            CAnim {}
        }
    }

    Rectangle {
        readonly property real dotSize: root.width - root.filledWidth < root.height ? root.height : 4
        visible: root.clampedValue < 0.999
        x: root.width - dotSize - (root.height - dotSize) / 2
        anchors.verticalCenter: parent.verticalCenter
        width: dotSize
        height: dotSize
        radius: dotSize / 2
        color: root.fgColour
    }
}
