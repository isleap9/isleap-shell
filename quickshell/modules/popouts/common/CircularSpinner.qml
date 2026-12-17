import QtQuick
import qs.components
import qs.services

Item {
    id: root

    property bool running: false
    property int size: 20
    property color color: Colors.on_surface_variant

    implicitWidth: size
    implicitHeight: size

    MaterialIcon {
        anchors.centerIn: parent
        icon: "progress_activity"
        size: root.size
        color: root.color
        opacity: root.running ? 1 : 0

        RotationAnimator on rotation {
            from: 0
            to: 360
            duration: 900
            loops: Animation.Infinite
            running: root.running && root.visible
        }
    }
}
