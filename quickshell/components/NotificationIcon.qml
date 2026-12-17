import QtQuick
import qs.config
import qs.services

// Circular notification image. Prefers the notification's attached image
// (for example a chat sender's avatar), then the resolved app icon, then a
// Material bell. When an avatar is shown the app icon sits on it as a badge.
Item {
    id: root

    property var notification: null
    property real diameter: 40
    property bool badgeEnabled: true

    readonly property string avatarSource: Notifs.imageSource(root.notification)
    readonly property string appIconSource: Notifs.appIconSource(root.notification)
    readonly property bool hasAvatar: avatarImage.status === Image.Ready
    readonly property bool hasAppIcon: appIconImage.status === Image.Ready
    readonly property real badgeSize: Math.max(12, Math.round(root.diameter * 0.42))

    implicitWidth: root.diameter
    implicitHeight: root.diameter

    StyledRect {
        anchors.fill: parent
        radius: width / 2
        color: Colors.surface_container_highest
    }

    RoundedImage {
        id: avatarImage
        anchors.fill: parent
        radius: root.diameter / 2
        source: root.avatarSource
        sourceSize: Qt.size(Math.round(root.diameter * 2), Math.round(root.diameter * 2))
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        smooth: true
        visible: root.avatarSource !== "" && status === Image.Ready
    }

    Image {
        id: appIconImage
        anchors.centerIn: parent
        width: Math.round(root.diameter * 0.58)
        height: width
        source: root.hasAvatar ? "" : root.appIconSource
        sourceSize.width: Math.round(root.diameter * 1.2)
        sourceSize.height: Math.round(root.diameter * 1.2)
        fillMode: Image.PreserveAspectFit
        smooth: true
        asynchronous: true
        visible: !root.hasAvatar && status === Image.Ready && source != ""
    }

    MaterialIcon {
        anchors.centerIn: parent
        visible: !root.hasAvatar && !root.hasAppIcon
        icon: "notifications"
        size: Math.round(root.diameter * 0.5)
        color: Colors.on_surface_variant
    }

    Item {
        id: badge
        visible: root.badgeEnabled && root.hasAvatar && root.appIconSource !== ""
        x: root.diameter - width + 2
        y: root.diameter - height + 2
        width: root.badgeSize
        height: root.badgeSize

        StyledRect {
            anchors.fill: parent
            radius: width / 2
            color: Colors.surface_container_high
        }

        Image {
            id: badgeIcon
            anchors.centerIn: parent
            width: Math.round(parent.width * 0.64)
            height: width
            source: root.appIconSource
            sourceSize.width: Math.round(parent.width * 2)
            sourceSize.height: Math.round(parent.width * 2)
            fillMode: Image.PreserveAspectFit
            smooth: true
            asynchronous: true
            visible: status === Image.Ready && source != ""
        }

        MaterialIcon {
            anchors.centerIn: parent
            visible: !badgeIcon.visible
            icon: "apps"
            size: Math.round(parent.width * 0.58)
            color: Colors.on_surface_variant
        }
    }
}
