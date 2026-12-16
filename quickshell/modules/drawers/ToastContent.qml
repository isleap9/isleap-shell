pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.components
import qs.config
import qs.services

// Content card inside a toast: icon with auto-dismiss progress ring, app
// title/body, close button and notification actions.
StyledRect {
    id: root

    required property var notification
    property real dismissProgress: 0

    readonly property var actions: root.notification ? root.notification.actions : []
    readonly property color ringTrack: Colors.outline_variant
    readonly property color ringAccent: Colors.primary

    signal closeRequested(bool dismissNotification)

    radius: Appearance.radii.card
    color: Colors.surface_container

    Item {
        id: iconBox

        x: 10
        y: 10
        width: 48
        height: 48

        Canvas {
            id: ring
            anchors.fill: parent

            onPaint: {
                const ctx = getContext("2d");
                ctx.clearRect(0, 0, width, height);
                const cx = width / 2;
                const cy = height / 2;
                const r = 22;
                ctx.lineWidth = 2;
                ctx.strokeStyle = root.ringTrack;
                ctx.beginPath();
                ctx.arc(cx, cy, r, 0, Math.PI * 2);
                ctx.stroke();

                const remaining = Math.max(0, 1 - root.dismissProgress);
                if (remaining > 0.001) {
                    ctx.strokeStyle = root.ringAccent;
                    ctx.lineCap = "round";
                    ctx.beginPath();
                    ctx.arc(cx, cy, r, -Math.PI / 2, -Math.PI / 2 + Math.PI * 2 * remaining);
                    ctx.stroke();
                }
            }

            Connections {
                target: root
                function onDismissProgressChanged() {
                    ring.requestPaint();
                }
            }
        }

        StyledRect {
            anchors.centerIn: parent
            width: 40
            height: 40
            radius: 20
            color: Colors.surface_container_highest

            Image {
                id: notifIcon
                anchors.centerIn: parent
                width: 24
                height: 24
                source: root.notification && root.notification.appIcon
                    ? Quickshell.iconPath(root.notification.appIcon, true)
                    : ""
                sourceSize.width: 48
                sourceSize.height: 48
                fillMode: Image.PreserveAspectFit
                smooth: true
                visible: status === Image.Ready && source != ""
            }

            MaterialIcon {
                anchors.centerIn: parent
                visible: !notifIcon.visible
                icon: "notifications"
                size: 20
                color: Colors.on_surface_variant
            }
        }
    }

    Text {
        id: titleText
        x: 68
        y: 10
        width: root.width - 68 - 36
        text: root.notification
            ? (root.notification.summary || root.notification.appName || "Notification")
            : ""
        color: Colors.on_surface
        font.family: Appearance.fonts.ui
        font.pixelSize: 15
        font.weight: Font.Medium
        elide: Text.ElideRight
        textFormat: Text.PlainText
    }

    Text {
        id: bodyText
        x: 68
        y: titleText.y + titleText.implicitHeight + 2
        width: titleText.width
        visible: text.length > 0
        text: root.notification ? (root.notification.body || "") : ""
        color: Colors.on_surface_variant
        font.family: Appearance.fonts.ui
        font.pixelSize: 13
        wrapMode: Text.Wrap
        maximumLineCount: root.actions.length > 0 ? 1 : 2
        elide: Text.ElideRight
        textFormat: Text.PlainText
    }

    Item {
        id: closeButton

        x: root.width - 10 - 24
        y: 8
        width: 24
        height: 24

        StyledRect {
            anchors.fill: parent
            radius: 12
            color: Colors.surface_container_high
        }

        MaterialIcon {
            anchors.centerIn: parent
            icon: "close"
            size: 16
            color: Colors.on_surface_variant
        }

        StateLayer {
            radius: 12
            hovered: closeMouse.containsMouse
            pressed: closeMouse.pressed
        }

        MouseArea {
            id: closeMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.closeRequested(true)
        }
    }

    Row {
        x: 68
        y: root.height - 10 - 26
        spacing: 6
        visible: root.actions.length > 0

        Repeater {
            model: root.actions

            delegate: StyledRect {
                id: actionChip

                required property var modelData

                implicitWidth: actionLabel.implicitWidth + 20
                implicitHeight: 26
                radius: 13
                color: Colors.surface_container_high

                Text {
                    id: actionLabel
                    anchors.centerIn: parent
                    text: actionChip.modelData ? (actionChip.modelData.text || "") : ""
                    color: Colors.on_surface
                    font.family: Appearance.fonts.ui
                    font.pixelSize: 12
                    font.weight: Font.Medium
                }

                StateLayer {
                    radius: 13
                    hovered: actionMouse.containsMouse
                    pressed: actionMouse.pressed
                }

                MouseArea {
                    id: actionMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (actionChip.modelData)
                            actionChip.modelData.invoke();
                        root.closeRequested(false);
                    }
                }
            }
        }
    }
}
