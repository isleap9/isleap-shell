import QtQuick
import Quickshell.Services.Notifications
import qs.config
import qs.services
import qs.components

// Circular notification image in the Caelestia style: tonal round tile,
// sender avatar when available, app icon badge at the bottom-right, or a
// centered app/fallback icon. Draws a primary progress arc when the
// notification carries a "value" hint.
Item {
    id: root

    property var notification: null
    property real diameter: 42
    property bool badgeEnabled: true
    property bool showProgress: true

    readonly property int urgency: root.notification
        ? root.notification.urgency
        : NotificationUrgency.Normal
    readonly property bool critical: root.urgency === NotificationUrgency.Critical
    readonly property bool low: root.urgency === NotificationUrgency.Low
    readonly property color tileColor: root.critical
        ? Colors.error
        : root.low
            ? Colors.surface_container_highest
            : Colors.secondary_container
    readonly property color contentColor: root.critical
        ? Colors.on_error
        : root.low
            ? Colors.on_surface
            : Colors.on_secondary_container
    readonly property string avatarSource: Notifs.imageSource(root.notification)
    readonly property string appIconSource: Notifs.appIconSource(root.notification)
    readonly property bool hasAvatar: avatarImage.status === Image.Ready
    readonly property bool hasAppIcon: appIconImage.status === Image.Ready
    readonly property real badgeSize: Math.round(root.diameter * (20 / 42))
    readonly property real progressValue: {
        const hints = root.notification ? root.notification.hints : null;
        if (!hints || hints["value"] === undefined || hints["value"] === null)
            return 0;
        const value = Number(hints["value"]);
        return Number.isFinite(value) ? Math.max(0, Math.min(100, value)) : 0;
    }

    implicitWidth: root.diameter
    implicitHeight: root.diameter

    StyledRect {
        anchors.fill: parent
        radius: width / 2
        color: root.tileColor

        Behavior on color {
            CAnim {}
        }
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
        width: Math.round(root.diameter * 0.6)
        height: width
        source: root.hasAvatar ? "" : root.appIconSource
        sourceSize.width: Math.round(root.diameter * 1.4)
        sourceSize.height: Math.round(root.diameter * 1.4)
        fillMode: Image.PreserveAspectFit
        smooth: true
        asynchronous: true
        visible: !root.hasAvatar && status === Image.Ready && source != ""
    }

    MaterialIcon {
        anchors.centerIn: parent
        visible: !root.hasAvatar && !root.hasAppIcon
        icon: {
            if (root.critical)
                return "release_alert";
            const summary = String(root.notification ? (root.notification.summary || "") : "").toLowerCase();
            if (/volume|sound|audio/.test(summary))
                return "volume_up";
            if (/battery|power/.test(summary))
                return "battery_full";
            if (/download/.test(summary))
                return "download";
            if (/screenshot|capture/.test(summary))
                return "screenshot";
            if (/mail|email/.test(summary))
                return "mail";
            return "chat";
        }
        size: Math.round(root.diameter * 0.57)
        color: root.contentColor
    }

    // Sender avatar badge with the app icon tucked into the bottom-right.
    Item {
        id: badge
        visible: root.badgeEnabled && root.hasAvatar && root.appIconSource !== ""
        x: root.diameter - width
        y: root.diameter - height
        width: root.badgeSize
        height: root.badgeSize

        StyledRect {
            anchors.fill: parent
            radius: width / 2
            color: root.tileColor
        }

        Image {
            id: badgeIcon
            anchors.centerIn: parent
            width: Math.round(parent.width * 0.6)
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
            size: Math.round(parent.width * 0.55)
            color: root.contentColor
        }
    }

    Canvas {
        id: progressRing
        anchors.fill: parent
        anchors.margins: -2
        visible: root.showProgress && root.progressValue > 0
        antialiasing: true

        onPaint: {
            const ctx = getContext("2d");
            ctx.reset();
            if (!visible)
                return;
            const cx = width / 2;
            const cy = height / 2;
            const r = Math.min(cx, cy) - 1;
            ctx.lineWidth = 2;
            ctx.lineCap = "round";
            ctx.strokeStyle = Colors.primary;
            ctx.beginPath();
            const start = -Math.PI / 2;
            const sweep = (root.progressValue / 100) * Math.PI * 2;
            ctx.arc(cx, cy, r, start, start + sweep);
            ctx.stroke();
        }

        Connections {
            target: root
            function onProgressValueChanged() {
                progressRing.requestPaint();
            }
            function onShowProgressChanged() {
                progressRing.requestPaint();
            }
        }
    }
}
