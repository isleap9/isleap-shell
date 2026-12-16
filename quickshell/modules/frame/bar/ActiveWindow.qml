import QtQuick
import Quickshell
import qs.components
import qs.config
import qs.services

// Active window app icon in a 36 px rounded square.
Item {
    id: root

    implicitWidth: 36
    implicitHeight: 36

    StyledRect {
        anchors.fill: parent
        color: Colors.secondary_container
        radius: Appearance.radii.small

        Image {
            id: appIcon
            anchors.centerIn: parent
            width: 20
            height: 20
            source: Hypr.activeIcon ? Quickshell.iconPath(Hypr.activeIcon, true) : ""
            sourceSize.width: 40
            sourceSize.height: 40
            fillMode: Image.PreserveAspectFit
            smooth: true
            visible: status === Image.Ready && source != ""
        }

        MaterialIcon {
            anchors.centerIn: parent
            visible: !appIcon.visible
            icon: "apps"
            size: 20
            color: Colors.on_secondary_container
        }
    }
}
