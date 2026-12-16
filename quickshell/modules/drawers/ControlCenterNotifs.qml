import QtQuick
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services

// Notification section: title, Clear all and a scrollable list.
ColumnLayout {
    id: root

    spacing: 10

    RowLayout {
        Layout.fillWidth: true
        spacing: 8

        Text {
            text: "Notifications"
            color: Colors.on_surface
            font.family: Appearance.fonts.ui
            font.pixelSize: Appearance.fonts.sectionTitle
            font.weight: Font.Medium
        }

        Text {
            visible: Notifs.doNotDisturb
            text: "Do not disturb"
            color: Colors.on_surface_variant
            font.family: Appearance.fonts.ui
            font.pixelSize: Appearance.fonts.caption
            elide: Text.ElideRight
            Layout.fillWidth: true
        }

        Item {
            Layout.fillWidth: true
        }

        StyledRect {
            id: clearButton

            implicitWidth: clearLabel.implicitWidth + 24
            implicitHeight: 32
            radius: 16
            color: Colors.surface_container_high
            opacity: list.count > 0 ? 1 : 0.45

            Behavior on opacity {
                NumberAnimation {
                    duration: Appearance.anim.hover
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Appearance.anim.standardCurve
                }
            }

            Text {
                id: clearLabel
                anchors.centerIn: parent
                text: "Clear all"
                color: Colors.on_surface_variant
                font.family: Appearance.fonts.ui
                font.pixelSize: Appearance.fonts.caption
                font.weight: Font.Medium
            }

            StateLayer {
                radius: 16
                hovered: clearMouse.containsMouse
                pressed: clearMouse.pressed
            }

            MouseArea {
                id: clearMouse
                anchors.fill: parent
                enabled: list.count > 0
                hoverEnabled: enabled
                cursorShape: Qt.PointingHandCursor
                onClicked: Notifs.clearAll()
            }
        }
    }

    Item {
        Layout.fillWidth: true
        Layout.fillHeight: true

        ListView {
            id: list

            anchors.fill: parent
            clip: true
            spacing: 8
            boundsBehavior: Flickable.StopAtBounds
            interactive: contentHeight > height
            model: Notifs.items

            delegate: ControlCenterNotification {
                required property var modelData

                notification: modelData
                width: list.width - (list.contentHeight > list.height ? 10 : 0)
            }
        }

        Item {
            anchors.centerIn: parent
            visible: list.count === 0

            Column {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 8

                MaterialIcon {
                    anchors.horizontalCenter: parent.horizontalCenter
                    icon: "notifications_none"
                    size: 34
                    color: Colors.outline
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "No notifications"
                    color: Colors.on_surface_variant
                    font.family: Appearance.fonts.ui
                    font.pixelSize: Appearance.fonts.secondary
                }
            }
        }

        Rectangle {
            visible: list.contentHeight > list.height && list.height > 0
            x: parent.width - width - 1
            y: list.y + list.visibleArea.yPosition * list.height
            width: 4
            height: Math.max(24, list.visibleArea.heightRatio * list.height)
            radius: 2
            color: Colors.outline_variant
        }
    }
}
