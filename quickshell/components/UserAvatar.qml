import QtQuick
import QtQuick.Effects
import qs.config
import qs.services

// Circular user avatar: shows the configured image or a person icon fallback.
Item {
    id: root

    property string source: Profile.avatarUrl
    property int diameter: 48
    property int iconSize: Math.round(diameter * 0.54)

    implicitWidth: diameter
    implicitHeight: diameter

    StyledRect {
        anchors.fill: parent
        radius: root.diameter / 2
        color: Colors.primary_container
        visible: avatarImage.status !== Image.Ready

        MaterialIcon {
            anchors.centerIn: parent
            icon: "person"
            size: root.iconSize
            color: Colors.on_primary_container
        }
    }

    Image {
        id: avatarImage
        anchors.fill: parent
        source: root.source
        sourceSize: Qt.size(root.diameter * 2, root.diameter * 2)
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        cache: false
        smooth: true
        visible: false
    }

    Rectangle {
        id: maskShape
        anchors.fill: parent
        radius: root.diameter / 2
        color: "white"
        antialiasing: true
        visible: false
        layer.enabled: true
    }

    MultiEffect {
        anchors.fill: parent
        visible: avatarImage.status === Image.Ready
        source: avatarImage
        maskEnabled: true
        maskSource: maskShape
    }
}
